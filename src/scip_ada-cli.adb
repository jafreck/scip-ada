with Ada.Text_IO;
with Ada.Command_Line;
with Ada.Strings.Unbounded;
with Ada.Strings.Fixed;
with Ada.Directories;
with Ada.Exceptions;
with SCIP_Ada.Project;
with SCIP_Ada.LAL.Analyzer;
with SCIP_Ada.LAL.Types;
with SCIP_Ada.SCIP.Emitter;
with SCIP_Ada.SCIP.Symbols;

package body SCIP_Ada.CLI is

   use Ada.Text_IO;
   use Ada.Command_Line;
   use Ada.Strings.Unbounded;
   use type Ada.Directories.File_Kind;

   Run_Success : Boolean := True;

   type Verbosity_Level is (Quiet, Normal, Verbose);

   package Exclude_Vectors renames SCIP_Ada.Project.String_Vectors;

   ---------------------------------------------------------------------------
   --  Logging helpers — write to Standard_Error
   ---------------------------------------------------------------------------

   procedure Log_Error (Msg : String) is
   begin
      Put_Line (Standard_Error, "error: " & Msg);
   end Log_Error;

   procedure Log_Info (Level : Verbosity_Level; Msg : String) is
   begin
      if Level >= Normal then
         Put_Line (Standard_Error, Msg);
      end if;
   end Log_Info;

   procedure Log_Verbose (Level : Verbosity_Level; Msg : String) is
   begin
      if Level = Verbose then
         Put_Line (Standard_Error, Msg);
      end if;
   end Log_Verbose;

   ---------------------------------------------------------------------------
   --  Usage text
   ---------------------------------------------------------------------------

   procedure Print_Usage is
   begin
      Put_Line ("Usage: scip_ada <command> [OPTIONS]");
      New_Line;
      Put_Line ("SCIP indexer for Ada/SPARK projects (v" &
                SCIP_Ada.Version & ")");
      New_Line;
      Put_Line ("Commands:");
      Put_Line ("  index    Index an Ada project and produce index.scip");
      Put_Line ("  version  Print version information");
      New_Line;
      Put_Line ("Run 'scip_ada <command> --help' for command-specific help.");
   end Print_Usage;

   procedure Print_Index_Usage is
   begin
      Put_Line ("Usage: scip_ada index [OPTIONS]");
      New_Line;
      Put_Line ("Index Ada source code directly and produce a SCIP index.");
      New_Line;
      Put_Line ("Options:");
      Put_Line ("  --project, -p <file.gpr>    " &
                "GPR project file to index");
      Put_Line ("  --source-dir, -s <path>     " &
                "Directory of Ada source files (.ads/.adb)");
      Put_Line ("  --output, -o <path>         " &
                "Output file (default: index.scip)");
      Put_Line ("  --verbose                   " &
                "Show detailed progress information");
      Put_Line ("  --quiet, -q                 " &
                "Suppress progress (not warnings/errors)");
      Put_Line ("  --exclude <pattern>         " &
                "Exclude files matching pattern (repeatable)");
      Put_Line ("  --package-manager <name>    " &
                "Package manager (e.g., alire, gpr)");
      Put_Line ("  --package-name <name>       " &
                "Package/crate name (default: alire.toml or GPR name)");
      Put_Line ("  --package-version <ver>     " &
                "Package version (default: alire.toml or '.')");
      Put_Line ("  --help, -h                  " &
                "Show this help message");
      New_Line;
      Put_Line ("Either --project or --source-dir must be specified.");
   end Print_Index_Usage;

   procedure Print_Version is
   begin
      Put_Line ("scip_ada " & SCIP_Ada.Version);
   end Print_Version;

   ---------------------------------------------------------------------------
   --  Exclude pattern matching
   ---------------------------------------------------------------------------

   function Is_Excluded
     (Path     : String;
      Excludes : Exclude_Vectors.Vector) return Boolean
   is
      use Ada.Strings.Fixed;
   begin
      for Pattern of Excludes loop
         if Index (Path, To_String (Pattern)) > 0 then
            return True;
         end if;
      end loop;
      return False;
   end Is_Excluded;

   ---------------------------------------------------------------------------
   --  Index subcommand
   ---------------------------------------------------------------------------

   procedure Run_Index is
      Project_Path : Unbounded_String := Null_Unbounded_String;
      Source_Dir   : Unbounded_String := Null_Unbounded_String;
      Output_Path  : Unbounded_String := To_Unbounded_String ("index.scip");
      Level        : Verbosity_Level := Normal;
      Excludes     : Exclude_Vectors.Vector;
      Pkg_Manager  : Unbounded_String := Null_Unbounded_String;
      Pkg_Name     : Unbounded_String := Null_Unbounded_String;
      Pkg_Version  : Unbounded_String := Null_Unbounded_String;

      I : Positive := 2;  --  skip "index" subcommand
   begin
      --  Parse arguments
      while I <= Argument_Count loop
         declare
            Arg : constant String := Argument (I);
         begin
            if Arg = "--help" or else Arg = "-h" then
               Print_Index_Usage;
               return;

            elsif Arg = "--project" or else Arg = "-p" then
               if I = Argument_Count then
                  Log_Error ("--project requires an argument");
                  Run_Success := False;
                  return;
               end if;
               I := I + 1;
               Project_Path := To_Unbounded_String (Argument (I));

            elsif Arg = "--source-dir" or else Arg = "-s" then
               if I = Argument_Count then
                  Log_Error ("--source-dir requires an argument");
                  Run_Success := False;
                  return;
               end if;
               I := I + 1;
               Source_Dir := To_Unbounded_String (Argument (I));

            elsif Arg = "--output" or else Arg = "-o" then
               if I = Argument_Count then
                  Log_Error ("--output requires an argument");
                  Run_Success := False;
                  return;
               end if;
               I := I + 1;
               Output_Path := To_Unbounded_String (Argument (I));

            elsif Arg = "--verbose" then
               Level := Verbose;

            elsif Arg = "--quiet" or else Arg = "-q" then
               Level := Quiet;

            elsif Arg = "--exclude" then
               if I = Argument_Count then
                  Log_Error ("--exclude requires an argument");
                  Run_Success := False;
                  return;
               end if;
               I := I + 1;
               Excludes.Append (To_Unbounded_String (Argument (I)));

            elsif Arg = "--package-manager" then
               if I = Argument_Count then
                  Log_Error ("--package-manager requires an argument");
                  Run_Success := False;
                  return;
               end if;
               I := I + 1;
               Pkg_Manager := To_Unbounded_String (Argument (I));

            elsif Arg = "--package-name" then
               if I = Argument_Count then
                  Log_Error ("--package-name requires an argument");
                  Run_Success := False;
                  return;
               end if;
               I := I + 1;
               Pkg_Name := To_Unbounded_String (Argument (I));

            elsif Arg = "--package-version" then
               if I = Argument_Count then
                  Log_Error ("--package-version requires an argument");
                  Run_Success := False;
                  return;
               end if;
               I := I + 1;
               Pkg_Version := To_Unbounded_String (Argument (I));

            else
               Log_Error ("unknown option: " & Arg);
               Run_Success := False;
               return;
            end if;
         end;
         I := I + 1;
      end loop;

      --  Validate: need exactly one of --project or --source-dir
      if Project_Path = Null_Unbounded_String
        and then Source_Dir = Null_Unbounded_String
      then
         Log_Error ("either --project or --source-dir must be specified");
         New_Line (Standard_Error);
         Print_Index_Usage;
         Run_Success := False;
         return;
      end if;

      if Project_Path /= Null_Unbounded_String
        and then Source_Dir /= Null_Unbounded_String
      then
         Log_Error ("--project and --source-dir are mutually exclusive");
         Run_Success := False;
         return;
      end if;

      if Output_Path = Null_Unbounded_String then
         Log_Error ("output path must not be empty");
         Run_Success := False;
         return;
      end if;

      --  Discover project sources
      declare
         Info : SCIP_Ada.Project.Project_Info;
      begin
         if Project_Path /= Null_Unbounded_String then
            declare
               GPR : constant String := To_String (Project_Path);
            begin
               if not Ada.Directories.Exists (GPR) then
                  Log_Error ("project file not found: " & GPR);
                  Run_Success := False;
                  return;
               end if;
               if Ada.Directories.Kind (GPR) /=
                 Ada.Directories.Ordinary_File
               then
                  Log_Error ("project path is not a file: " & GPR);
                  Run_Success := False;
                  return;
               end if;
               Log_Verbose (Level, "Discovering project from: " & GPR);
               Info := SCIP_Ada.Project.Discover_From_GPR (GPR);
            end;
         else
            declare
               Dir : constant String := To_String (Source_Dir);
            begin
               if not Ada.Directories.Exists (Dir) then
                  Log_Error ("directory not found: " & Dir);
                  Run_Success := False;
                  return;
               end if;
               if Ada.Directories.Kind (Dir) /= Ada.Directories.Directory then
                  Log_Error ("source path is not a directory: " & Dir);
                  Run_Success := False;
                  return;
               end if;
               Log_Verbose (Level, "Discovering Ada sources in: " & Dir);
               Info := SCIP_Ada.Project.Discover_From_Directory (Dir);
            end;
         end if;

         Log_Verbose (Level, "Project: " & To_String (Info.Project_Name));
         Log_Verbose (Level, "Found" &
                      Natural'Image (Natural (Info.Source_Files.Length)) &
                      " Ada source file(s)");

         if Info.Source_Files.Is_Empty then
            Log_Error ("no Ada source files (.ads/.adb) found");
            Run_Success := False;
            return;
         end if;

         --  Default package identity from project: prefer alire.toml metadata
         --  when available; fall back to GPR project name.
         if Info.Alire_Name /= Null_Unbounded_String then
            if Pkg_Name = Null_Unbounded_String then
               Pkg_Name := Info.Alire_Name;
            end if;
            if Pkg_Manager = Null_Unbounded_String then
               Pkg_Manager := To_Unbounded_String ("alire");
            end if;
            if Pkg_Version = Null_Unbounded_String
              and then Info.Alire_Version /= Null_Unbounded_String
            then
               Pkg_Version := Info.Alire_Version;
            end if;
         elsif Pkg_Name = Null_Unbounded_String
           and then Info.Project_Name /= Null_Unbounded_String
         then
            Pkg_Name := Info.Project_Name;
         end if;
         if Pkg_Manager = Null_Unbounded_String then
            Pkg_Manager := To_Unbounded_String (".");
         end if;
         if Pkg_Name = Null_Unbounded_String then
            Pkg_Name := To_Unbounded_String (".");
         end if;
         if Pkg_Version = Null_Unbounded_String then
            Pkg_Version := To_Unbounded_String (".");
         end if;

         --  Apply --exclude filters
         declare
            Filtered : SCIP_Ada.Project.String_Vectors.Vector;
         begin
            for Src_Path of Info.Source_Files loop
               if not Is_Excluded (To_String (Src_Path), Excludes) then
                  Filtered.Append (Src_Path);
               else
                  Log_Verbose (Level, "Excluding: " & To_String (Src_Path));
               end if;
            end loop;
            Info.Source_Files := Filtered;
         end;

         if Info.Source_Files.Is_Empty then
            Log_Error ("all Ada source files were excluded");
            Run_Success := False;
            return;
         end if;

         --  Analyze sources directly via Libadalang
         declare
            Abs_GPR : constant String :=
              (if Project_Path /= Null_Unbounded_String
                 and then Info.GPR_Loaded
               then Ada.Directories.Full_Name (To_String (Project_Path))
               else "");
            Model   : constant SCIP_Ada.LAL.Types.Semantic_Model :=
              SCIP_Ada.LAL.Analyzer.Analyze_Project
                (Project_Path => Abs_GPR,
                 Source_Files => Info.Source_Files,
                 Project_Root => To_String (Info.Project_Root),
                 Verbose      => Level = Verbose);
            Pkg_Ctx : constant SCIP_Ada.SCIP.Symbols.Symbol_Context :=
              SCIP_Ada.SCIP.Symbols.Make_Context
                (To_String (Pkg_Manager),
                 To_String (Pkg_Name),
                 To_String (Pkg_Version));
            Out_File : constant String := To_String (Output_Path);
         begin
            Log_Verbose
              (Level,
               "Extracted" &
               Natural'Image (Natural (Model.Entities.Length)) &
               " entity(ies) and" &
               Natural'Image (Natural (Model.Occurrences.Length)) &
               " occurrence(s)");
            Log_Verbose (Level, "Emitting SCIP index to: " & Out_File);

            SCIP_Ada.SCIP.Emitter.Emit_Index
              (Model       => Model,
               Output_Path => Out_File,
               Pkg_Context => Pkg_Ctx);

            Log_Info (Level, "Indexed" &
                      Natural'Image (Natural (Info.Source_Files.Length)) &
                      " file(s) -> " & Out_File);
         end;
      exception
         when E : others =>
            Log_Error
              ("indexing failed: " & Ada.Exceptions.Exception_Name (E) &
               ": " & Ada.Exceptions.Exception_Message (E));
            Run_Success := False;
      end;
   end Run_Index;

   ---------------------------------------------------------------------------
   --  Main entry point
   ---------------------------------------------------------------------------

   procedure Run is
   begin
      Run_Success := True;

      if Argument_Count = 0 then
         Log_Error ("no command specified");
         Print_Usage;
         Run_Success := False;
         return;
      end if;

      declare
         Cmd : constant String := Argument (1);
      begin
         if Cmd = "index" then
            Run_Index;
         elsif Cmd = "version" then
            Print_Version;
         elsif Cmd = "--help" or else Cmd = "-h" then
            Print_Usage;
         elsif Cmd = "--version" or else Cmd = "-v" then
            Print_Version;
         else
            Log_Error ("unknown command: " & Cmd);
            New_Line (Standard_Error);
            Print_Usage;
            Run_Success := False;
         end if;
      end;
   end Run;

   function Success return Boolean is
   begin
      return Run_Success;
   end Success;

end SCIP_Ada.CLI;
