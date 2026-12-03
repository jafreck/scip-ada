with Ada.Directories;
with Ada.Strings.Fixed;
with Ada.Text_IO;
with Ada.Characters.Handling;
with GNATCOLL.Projects;
with GNATCOLL.VFS;

package body SCIP_Ada.Project is

   use Ada.Strings.Fixed;
   use Ada.Directories;
   package Prj renames GNATCOLL.Projects;
   package VFS renames GNATCOLL.VFS;

   procedure On_Project_Error (Msg : String) is
   begin
      Ada.Text_IO.Put_Line (Ada.Text_IO.Standard_Error, "[gpr] " & Msg);
   end On_Project_Error;

   ---------------------------------------------------------------------------
   --  Internal helpers
   ---------------------------------------------------------------------------

   function Normalize_Path (Path : String) return String is
      Result : String := Path;
   begin
      for I in Result'Range loop
         if Result (I) = '\' then
            Result (I) := '/';
         end if;
      end loop;
      --  Strip trailing slash
      if Result'Length > 1
        and then Result (Result'Last) = '/'
      then
         return Result (Result'First .. Result'Last - 1);
      end if;
      return Result;
   end Normalize_Path;

   function Is_Absolute_Path (Path : String) return Boolean is
   begin
      if Path'Length = 0 then
         return False;
      end if;
      --  Unix absolute
      if Path (Path'First) = '/' then
         return True;
      end if;
      --  Windows drive letter (e.g. C:/ or C:\)
      if Path'Length >= 3
        and then Path (Path'First + 1) = ':'
        and then (Path (Path'First + 2) = '/'
                  or else Path (Path'First + 2) = '\')
      then
         return True;
      end if;
      return False;
   end Is_Absolute_Path;

   function Ensure_Trailing_Sep (Path : String) return String is
   begin
      if Path'Length = 0 then
         return "/";
      elsif Path (Path'Last) = '/' then
         return Path;
      else
         return Path & "/";
      end if;
   end Ensure_Trailing_Sep;

   function Make_Absolute (Base, Relative : String) return String is
      Norm : constant String := Normalize_Path (Relative);
   begin
      if Is_Absolute_Path (Norm) then
         return Norm;
      end if;
      return Normalize_Path (Ensure_Trailing_Sep (Base) & Norm);
   end Make_Absolute;

   function To_Full (Path : String) return String is
   begin
      return Ada.Directories.Full_Name (Path);
   end To_Full;

   function Is_Under_Root
     (Project_Root : String;
      Path         : String) return Boolean
   is
      Root : constant String :=
        Ensure_Trailing_Sep (Normalize_Path (To_Full (Project_Root)));
      Full : constant String := Normalize_Path (To_Full (Path));
   begin
      return Full'Length >= Root'Length
        and then Full (Full'First .. Full'First + Root'Length - 1) = Root;
   end Is_Under_Root;

   function To_Project_Relative
     (Project_Root : String;
      Path         : String) return String
   is
      Root : constant String :=
        Ensure_Trailing_Sep (Normalize_Path (To_Full (Project_Root)));
      Full : constant String := Normalize_Path (To_Full (Path));
   begin
      if Full'Length >= Root'Length
        and then Full (Full'First .. Full'First + Root'Length - 1) = Root
      then
         return Full (Full'First + Root'Length .. Full'Last);
      end if;
      return Full;
   end To_Project_Relative;

   ---------------------------------------------------------------------------
   --  GPR line parsing helpers
   ---------------------------------------------------------------------------

   function Strip (S : String) return String is
      First : Natural := S'First;
      Last  : Natural := S'Last;
   begin
      while First <= Last
        and then (S (First) = ' ' or else S (First) = ASCII.HT)
      loop
         First := First + 1;
      end loop;
      while Last >= First
        and then (S (Last) = ' ' or else S (Last) = ASCII.HT)
      loop
         Last := Last - 1;
      end loop;
      if First > Last then
         return "";
      end if;
      return S (First .. Last);
   end Strip;

   function To_Lower (S : String) return String is
   begin
      return Ada.Characters.Handling.To_Lower (S);
   end To_Lower;

   --  Strip inline "--" comments from a GPR line (outside quoted strings).
   function Strip_GPR_Comment (Line : String) return String is
      In_Quotes : Boolean := False;
   begin
      for I in Line'Range loop
         if Line (I) = '"' then
            In_Quotes := not In_Quotes;
         elsif not In_Quotes
           and then Line (I) = '-'
           and then I < Line'Last
           and then Line (I + 1) = '-'
         then
            return Strip (Line (Line'First .. I - 1));
         end if;
      end loop;
      return Strip (Line);
   end Strip_GPR_Comment;

   function Extract_Quoted (Line : String) return String is
      Q1 : Natural;
      Q2 : Natural;
   begin
      Q1 := Index (Line, """");
      if Q1 = 0 then
         return "";
      end if;
      Q2 := Index (Line (Q1 + 1 .. Line'Last), """");
      if Q2 = 0 then
         return "";
      end if;
      return Line (Q1 + 1 .. Q2 - 1);
   end Extract_Quoted;

   procedure Extract_String_List
     (Line   : String;
      Result : in out String_Vectors.Vector;
      Done   : out Boolean)
   is
      Pos    : Natural := Line'First;
      Q1, Q2 : Natural;
   begin
      Done := Index (Line, ";") > 0;
      loop
         exit when Pos > Line'Last;
         Q1 := Index (Line (Pos .. Line'Last), """");
         exit when Q1 = 0;
         exit when Q1 >= Line'Last;
         Q2 := Index (Line (Q1 + 1 .. Line'Last), """");
         exit when Q2 = 0;
         Result.Append (To_Unbounded_String (Line (Q1 + 1 .. Q2 - 1)));
         Pos := Q2 + 1;
      end loop;
   end Extract_String_List;

   ---------------------------------------------------------------------------
   --  Lightweight GPR parser
   ---------------------------------------------------------------------------

   procedure Parse_GPR
     (GPR_Path       : String;
      Source_Dirs    : out String_Vectors.Vector;
      Excluded_Files : out String_Vectors.Vector;
      Proj_Name      : out Unbounded_String)
   is
      use Ada.Text_IO;

      File             : File_Type;
      In_Source_Dirs   : Boolean := False;
      In_Excluded_List : Boolean := False;
      Done             : Boolean;
   begin
      Proj_Name := Null_Unbounded_String;

      Open (File, In_File, GPR_Path);
      while not End_Of_File (File) loop
         declare
            Raw  : constant String := Get_Line (File);
            Line : constant String := Strip_GPR_Comment (Raw);
            Low  : constant String := To_Lower (Line);
         begin
            if Line'Length = 0 then
               null;
            elsif In_Source_Dirs then
               Extract_String_List (Line, Source_Dirs, Done);
               In_Source_Dirs := not Done;
            elsif In_Excluded_List then
               Extract_String_List (Line, Excluded_Files, Done);
               In_Excluded_List := not Done;
            elsif Index (Low, "project ") > 0
              and then Proj_Name = Null_Unbounded_String
            then
               --  Handle "project Foo is", "library project Foo is",
               --  "standard project Foo is", etc.
               declare
                  P_Pos : constant Natural := Index (Low, "project ");
                  Rest  : constant String :=
                    Strip (Line (P_Pos + 8 .. Line'Last));
                  Sp    : constant Natural := Index (Rest, " ");
               begin
                  if Sp > 0 then
                     Proj_Name :=
                       To_Unbounded_String (Rest (Rest'First .. Sp - 1));
                  elsif Rest'Length > 0 then
                     Proj_Name := To_Unbounded_String (Rest);
                  end if;
               end;
            elsif Index (Low, "for source_dirs use") > 0 then
               Extract_String_List (Line, Source_Dirs, Done);
               In_Source_Dirs := not Done;
            elsif Index (Low, "for excluded_source_files use") > 0 then
               Extract_String_List (Line, Excluded_Files, Done);
               In_Excluded_List := not Done;
            end if;
         end;
      end loop;
      Close (File);

      if Source_Dirs.Is_Empty then
         Source_Dirs.Append (To_Unbounded_String ("."));
      end if;
   end Parse_GPR;

   ---------------------------------------------------------------------------
   --  Ada source file discovery helpers
   ---------------------------------------------------------------------------

   function Is_Ada_Source (File_Name : String) return Boolean is
      Low : constant String := To_Lower (File_Name);
   begin
      return Low'Length > 4
        and then (Low (Low'Last - 3 .. Low'Last) = ".ads"
                  or else Low (Low'Last - 3 .. Low'Last) = ".adb");
   end Is_Ada_Source;

   function Is_Excluded_Basename
     (File_Name : String;
      Excluded  : String_Vectors.Vector) return Boolean
   is
      Low : constant String := To_Lower (File_Name);
   begin
      for E of Excluded loop
         if To_Lower (To_String (E)) = Low then
            return True;
         end if;
      end loop;
      return False;
   end Is_Excluded_Basename;

   procedure Find_Sources_In_Dir
     (Dir      : String;
      Excluded : String_Vectors.Vector;
      Result   : in out String_Vectors.Vector)
   is
      Search    : Search_Type;
      Dir_Entry : Directory_Entry_Type;
   begin
      if not Exists (Dir) or else Kind (Dir) /= Ada.Directories.Directory then
         return;
      end if;
      Start_Search (Search, Dir, "", (Ordinary_File => True,
                                      others        => False));
      while More_Entries (Search) loop
         Get_Next_Entry (Search, Dir_Entry);
         declare
            Name : constant String := Simple_Name (Dir_Entry);
         begin
            if Is_Ada_Source (Name)
              and then not Is_Excluded_Basename (Name, Excluded)
            then
               Result.Append
                 (To_Unbounded_String
                    (Normalize_Path (Full_Name (Dir_Entry))));
            end if;
         end;
      end loop;
      End_Search (Search);
   end Find_Sources_In_Dir;

   procedure Find_Sources_Recursive
     (Dir      : String;
      Excluded : String_Vectors.Vector;
      Result   : in out String_Vectors.Vector)
   is
      Search    : Search_Type;
      Dir_Entry : Directory_Entry_Type;
   begin
      if not Exists (Dir) or else Kind (Dir) /= Ada.Directories.Directory then
         return;
      end if;

      Find_Sources_In_Dir (Dir, Excluded, Result);

      Start_Search (Search, Dir, "", (Ada.Directories.Directory => True,
                                      others                    => False));
      while More_Entries (Search) loop
         Get_Next_Entry (Search, Dir_Entry);
         declare
            Name : constant String := Simple_Name (Dir_Entry);
         begin
            if Name'Length > 0 and then Name (Name'First) /= '.' then
               Find_Sources_Recursive
                 (Full_Name (Dir_Entry), Excluded, Result);
            end if;
         end;
      end loop;
      End_Search (Search);
   end Find_Sources_Recursive;

   procedure Sort_And_Deduplicate (Vec : in out String_Vectors.Vector) is
      package Sort is new String_Vectors.Generic_Sorting ("<");
      Deduped : String_Vectors.Vector;
   begin
      Sort.Sort (Vec);
      for Item of Vec loop
         if Deduped.Is_Empty or else Deduped.Last_Element /= Item then
            Deduped.Append (Item);
         end if;
      end loop;
      Vec := Deduped;
   end Sort_And_Deduplicate;

   ---------------------------------------------------------------------------
   --  Parse_Alire_Toml — extract name and version from alire.toml
   ---------------------------------------------------------------------------

   procedure Parse_Alire_Toml
     (Dir           : String;
      Alire_Name    : out Unbounded_String;
      Alire_Version : out Unbounded_String)
   is
      use Ada.Text_IO;
      Path : constant String := Dir & "/alire.toml";
      File : File_Type;
   begin
      Alire_Name    := Null_Unbounded_String;
      Alire_Version := Null_Unbounded_String;

      if not Exists (Path) then
         return;
      end if;

      Open (File, In_File, Path);
      while not End_Of_File (File) loop
         declare
            Raw  : constant String := Get_Line (File);
            Line : constant String := Strip (Raw);
            Low  : constant String := To_Lower (Line);
         begin
            if Low'Length > 7
              and then Low (Low'First .. Low'First + 6) = "name = "
            then
               declare
                  Val : constant String := Extract_Quoted (Line);
               begin
                  if Val'Length > 0 then
                     Alire_Name := To_Unbounded_String (Val);
                  end if;
               end;
            elsif Low'Length > 10
              and then Low (Low'First .. Low'First + 9) = "version = "
            then
               declare
                  Val : constant String := Extract_Quoted (Line);
               begin
                  if Val'Length > 0 then
                     Alire_Version := To_Unbounded_String (Val);
                  end if;
               end;
            end if;
         end;
      end loop;
      Close (File);
   end Parse_Alire_Toml;

   ---------------------------------------------------------------------------
   --  Discover_From_GPR
   ---------------------------------------------------------------------------

   function Discover_From_GPR (GPR_Path : String) return Project_Info is
      Info           : Project_Info;
      Raw_Dirs       : String_Vectors.Vector;
      Excluded_Files : String_Vectors.Vector;
      Abs_GPR        : constant String := To_Full (GPR_Path);
      GPR_Dir        : constant String :=
        Normalize_Path (Containing_Directory (Abs_GPR));
      Env            : Prj.Project_Environment_Access;
      Tree           : Prj.Project_Tree;
      Files          : VFS.File_Array_Access;
      Seen_Names     : String_Vectors.Vector;
   begin
      Info.Project_Root := To_Unbounded_String (GPR_Dir);
      Prj.Initialize (Env);
      begin
         Tree.Load
           (Root_Project_Path   => VFS.Create (VFS."+" (Abs_GPR)),
            Env                 => Env,
            Errors              => On_Project_Error'Access,
            Report_Missing_Dirs => False);
         Info.Project_Name :=
           To_Unbounded_String (Tree.Root_Project.Name);
         Files := Tree.Root_Project.Extended_Projects_Source_Files;
         for File of Files.all loop
            declare
               Path : constant String :=
                 Normalize_Path (VFS."+" (File.Full_Name));
               Base : constant Unbounded_String :=
                 To_Unbounded_String (To_Lower (Simple_Name (Path)));
            begin
               --  Imports are resolution-only. Inherited sources are local
               --  only under this index root; the extending file wins.
               if To_Lower (Tree.Info (File).Language) = "ada"
                 and then not Seen_Names.Contains (Base)
               then
                  Seen_Names.Append (Base);
                  if Is_Under_Root (GPR_Dir, Path) then
                     Info.Source_Files.Append (To_Unbounded_String (Path));
                     Info.Source_Dirs.Append
                       (To_Unbounded_String (Containing_Directory (Path)));
                  end if;
               end if;
            end;
         end loop;
         VFS.Unchecked_Free (Files);
         Tree.Unload;
         Prj.Free (Env);
         Info.GPR_Loaded := True;
         Sort_And_Deduplicate (Info.Source_Files);
         Sort_And_Deduplicate (Info.Source_Dirs);
         Parse_Alire_Toml (GPR_Dir, Info.Alire_Name, Info.Alire_Version);
         return Info;
      exception
         when Prj.Invalid_Project =>
            Tree.Unload;
            Prj.Free (Env);
            Ada.Text_IO.Put_Line
              (Ada.Text_IO.Standard_Error,
               "warning: GPR project load failed; falling back to " &
               "explicit source-file provider with limited literal " &
               "Source_Dirs discovery " &
               "(no variables, cases, naming rules or imported projects)");
      end;

      Parse_GPR (Abs_GPR, Raw_Dirs, Excluded_Files, Info.Project_Name);

      for Raw of Raw_Dirs loop
         declare
            Rel       : constant String := Normalize_Path (To_String (Raw));
            Recursive : constant Boolean :=
              Rel'Length >= 2
              and then Rel (Rel'Last - 1 .. Rel'Last) = "**";
            Base_Rel  : constant String :=
              (if Recursive then
                 (if Rel = "**" then "."
                  else Normalize_Path (Rel (Rel'First .. Rel'Last - 2)))
               else Rel);
            Raw_Path  : constant String := Make_Absolute (GPR_Dir, Base_Rel);
            Full_Dir  : constant String := Normalize_Path (To_Full (Raw_Path));
         begin
            if Exists (Full_Dir)
              and then Kind (Full_Dir) = Ada.Directories.Directory
            then
               Info.Source_Dirs.Append (To_Unbounded_String (Full_Dir));
               if Recursive then
                  Find_Sources_Recursive
                    (Full_Dir, Excluded_Files, Info.Source_Files);
               else
                  Find_Sources_In_Dir
                    (Full_Dir, Excluded_Files, Info.Source_Files);
               end if;
            end if;
         end;
      end loop;

      Sort_And_Deduplicate (Info.Source_Files);

      Parse_Alire_Toml (GPR_Dir, Info.Alire_Name, Info.Alire_Version);

      return Info;
   end Discover_From_GPR;

   ---------------------------------------------------------------------------
   --  Discover_From_Directory
   ---------------------------------------------------------------------------

   function Discover_From_Directory (Dir_Path : String) return Project_Info is
      Info    : Project_Info;
      Abs_Dir : constant String := Normalize_Path (To_Full (Dir_Path));
      Empty   : String_Vectors.Vector;
   begin
      Info.Project_Name := To_Unbounded_String (Simple_Name (Abs_Dir));
      Info.Project_Root := To_Unbounded_String (Abs_Dir);
      Info.Source_Dirs.Append (To_Unbounded_String (Abs_Dir));

      Find_Sources_Recursive (Abs_Dir, Empty, Info.Source_Files);
      Sort_And_Deduplicate (Info.Source_Files);

      Parse_Alire_Toml (Abs_Dir, Info.Alire_Name, Info.Alire_Version);

      return Info;
   end Discover_From_Directory;

end SCIP_Ada.Project;
