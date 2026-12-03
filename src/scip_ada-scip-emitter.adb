with Ada.Containers.Indefinite_Hashed_Maps;
with Ada.Containers.Vectors;
with Ada.Streams.Stream_IO;
with Ada.Strings.Fixed;
with Ada.Strings.Hash;
with Ada.Strings.Unbounded;
with SCIP_Ada.SCIP.Protobuf;

package body SCIP_Ada.SCIP.Emitter is

   use Ada.Strings.Unbounded;
   use SCIP_Ada.LAL.Types;
   use SCIP_Ada.SCIP.Protobuf;

   package String_Maps is new Ada.Containers.Indefinite_Hashed_Maps
     (Key_Type        => String,
      Element_Type    => String,
      Hash            => Ada.Strings.Hash,
      Equivalent_Keys => "=");

   package Bool_Maps is new Ada.Containers.Indefinite_Hashed_Maps
     (Key_Type        => String,
      Element_Type    => Boolean,
      Hash            => Ada.Strings.Hash,
      Equivalent_Keys => "=");

   package Index_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Positive);

   package Occ_List_Maps is new Ada.Containers.Indefinite_Hashed_Maps
     (Key_Type        => String,
      Element_Type    => Index_Vectors.Vector,
      Hash            => Ada.Strings.Hash,
      Equivalent_Keys => "=",
      "="             => Index_Vectors."=");

   ---------------------------------------------------------------------------
   --  URI normalization for Metadata.project_root
   ---------------------------------------------------------------------------

   function To_Project_Root_URI (Root : String) return String is
      Hex : constant String := "0123456789ABCDEF";
      Encoded : Unbounded_String;
   begin
      if Root'Length = 0 then
         return "";
      end if;
      if Root'Length >= 7
        and then Root (Root'First .. Root'First + 6) = "file://"
      then
         return Root;
      end if;
      for C of Root loop
         if C in 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9'
           or else C in '-' | '_' | '.' | '~' | '/' | ':'
         then
            Append (Encoded, C);
         else
            Append (Encoded, '%');
            Append (Encoded, Hex (Character'Pos (C) / 16 + 1));
            Append (Encoded, Hex (Character'Pos (C) mod 16 + 1));
         end if;
      end loop;
      if Root (Root'First) = '/' then
         return "file://" & To_String (Encoded);
      end if;
      --  Windows drive path (e.g. C:/...)
      if Root'Length >= 3 and then Root (Root'First + 1) = ':' then
         return "file:///" & To_String (Encoded);
      end if;
      return Root;
   end To_Project_Root_URI;

   ---------------------------------------------------------------------------
   --  Low-level SCIP protobuf message encoders
   ---------------------------------------------------------------------------

   function Encode_Tool_Info return Byte_Buffer is
      TI : Byte_Buffer;
   begin
      Encode_String_Field (TI, Tool_Info_Name_Field, "scip-ada");
      Encode_String_Field (TI, Tool_Info_Version_Field, SCIP_Ada.Version);
      return TI;
   end Encode_Tool_Info;

   function Encode_Metadata
     (Root : String; Text_Encoding : Natural) return Byte_Buffer
   is
      Meta : Byte_Buffer;
      TI   : constant Byte_Buffer := Encode_Tool_Info;
   begin
      Encode_Submessage_Field (Meta, Metadata_Tool_Info_Field, TI);
      Encode_String_Field
        (Meta, Metadata_Project_Root_Field, To_Project_Root_URI (Root));
      if Text_Encoding /= 0 then
         Encode_Varint_Field
           (Meta, Metadata_Text_Encoding_Field, Text_Encoding);
      end if;
      return Meta;
   end Encode_Metadata;

   function Encode_Occurrence
     (Line_1   : Positive;
      Col_1    : Positive;
      Name_Len : Natural;
      Symbol   : String;
      Role     : Natural) return Byte_Buffer
   is
      Occ : Byte_Buffer;
      Rng : constant Integer_Array (1 .. 3) :=
        (Line_1 - 1, Col_1 - 1, Col_1 - 1 + Name_Len);
   begin
      Encode_Packed_Int32_Field (Occ, Occurrence_Range_Field, Rng);
      if Symbol'Length > 0 then
         Encode_String_Field (Occ, Occurrence_Symbol_Field, Symbol);
      end if;
      if Role > 0 then
         Encode_Varint_Field (Occ, Occurrence_Symbol_Roles_Field, Role);
      end if;
      return Occ;
   end Encode_Occurrence;

   function Encode_Signature_Documentation
     (Signature : String) return Byte_Buffer
   is
      Doc : Byte_Buffer;
   begin
      Encode_String_Field (Doc, Document_Language_Field, "ada");
      Encode_String_Field (Doc, Document_Text_Field, Signature);
      return Doc;
   end Encode_Signature_Documentation;

   type Encoded_Rel is record
      Target_Symbol      : Unbounded_String;
      Is_Implementation  : Boolean;
      Is_Type_Definition : Boolean;
   end record;

   package Encoded_Rel_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Encoded_Rel);

   function "<" (L, R : Encoded_Rel) return Boolean is
   begin
      if L.Target_Symbol /= R.Target_Symbol then
         return L.Target_Symbol < R.Target_Symbol;
      end if;
      if L.Is_Implementation /= R.Is_Implementation then
         return L.Is_Implementation < R.Is_Implementation;
      end if;
      return L.Is_Type_Definition < R.Is_Type_Definition;
   end "<";

   package Rel_Sort is new Encoded_Rel_Vectors.Generic_Sorting ("<");

   function Encode_Symbol_Info
     (Symbol_Str : String;
      Ent        : Entity_Info;
      Rels       : Encoded_Rel_Vectors.Vector) return Byte_Buffer
   is
      SI       : Byte_Buffer;
      Sig      : constant String := To_String (Ent.Signature);
      Doc_Text : constant String := To_String (Ent.Documentation);
      Disp     : constant String :=
        (if Length (Ent.Display_Name) > 0
         then To_String (Ent.Display_Name)
         else To_String (Ent.Name));
   begin
      Encode_String_Field (SI, Symbol_Info_Symbol_Field, Symbol_Str);

      if Sig'Length > 0 then
         declare
            Sig_Doc : constant Byte_Buffer :=
              Encode_Signature_Documentation (Sig);
         begin
            Encode_Submessage_Field
              (SI,
               Symbol_Info_Signature_Documentation_Field,
               Sig_Doc);
         end;
      end if;

      if Doc_Text'Length > 0 then
         Encode_String_Field
           (SI, Symbol_Info_Documentation_Field, Doc_Text);
      end if;

      for R of Rels loop
         declare
            RB : Byte_Buffer;
         begin
            Encode_String_Field
              (RB, Relationship_Symbol_Field, To_String (R.Target_Symbol));
            if R.Is_Implementation then
               Encode_Varint_Field
                 (RB, Relationship_Is_Implementation_Field, 1);
            end if;
            if R.Is_Type_Definition then
               Encode_Varint_Field
                 (RB, Relationship_Is_Type_Definition_Field, 1);
            end if;
            Encode_Submessage_Field
              (SI, Symbol_Info_Relationships_Field, RB);
         end;
      end loop;

      Encode_Varint_Field (SI, Symbol_Info_Kind_Field, Kind_Value (Ent.Kind));

      if Disp'Length > 0 then
         Encode_String_Field (SI, Symbol_Info_Display_Name_Field, Disp);
      end if;

      return SI;
   end Encode_Symbol_Info;

   ---------------------------------------------------------------------------
   --  Emit_Index — emit SCIP index from Semantic_Model
   ---------------------------------------------------------------------------

   procedure Emit_Index
     (Model       : SCIP_Ada.LAL.Types.Semantic_Model;
      Output_Path : String;
      Pkg_Context : SCIP_Ada.SCIP.Symbols.Symbol_Context)
   is
      Index_Buf     : Byte_Buffer;
      Meta          : constant Byte_Buffer :=
        Encode_Metadata
          (To_String (Model.Project_Root), Model.Text_Encoding);
      Symbol_By_Key : String_Maps.Map;
      Occs_By_Doc   : Occ_List_Maps.Map;

      --  Sortable entity key/location wrapper
      type Entity_Ref is record
         Key         : Unbounded_String;
         Source_Path : Unbounded_String;
         Line        : Positive;
         Column      : Positive;
      end record;

      package Entity_Ref_Vectors is new Ada.Containers.Vectors
        (Index_Type   => Positive,
         Element_Type => Entity_Ref);

      function "<" (L, R : Entity_Ref) return Boolean is
      begin
         if L.Source_Path /= R.Source_Path then
            return L.Source_Path < R.Source_Path;
         end if;
         if L.Line /= R.Line then
            return L.Line < R.Line;
         end if;
         if L.Column /= R.Column then
            return L.Column < R.Column;
         end if;
         return L.Key < R.Key;
      end "<";

      package Entity_Ref_Sort is new Entity_Ref_Vectors.Generic_Sorting ("<");

      --  Sortable document symbol wrapper
      type Sym_Emit_Entry is record
         Symbol_Str : Unbounded_String;
         Entity_Key : Unbounded_String;
      end record;

      package Sym_Emit_Vectors is new Ada.Containers.Vectors
        (Index_Type   => Positive,
         Element_Type => Sym_Emit_Entry);

      function "<" (L, R : Sym_Emit_Entry) return Boolean is
      begin
         if L.Symbol_Str /= R.Symbol_Str then
            return L.Symbol_Str < R.Symbol_Str;
         end if;
         return L.Entity_Key < R.Entity_Key;
      end "<";

      package Sym_Emit_Sort is new Sym_Emit_Vectors.Generic_Sorting ("<");

      --  Occurrence sorting inside a single document
      function Occ_Less (L_Idx, R_Idx : Positive) return Boolean is
         L : constant Occurrence_Info := Model.Occurrences (L_Idx);
         R : constant Occurrence_Info := Model.Occurrences (R_Idx);
      begin
         if L.Line /= R.Line then
            return L.Line < R.Line;
         end if;
         if L.Column /= R.Column then
            return L.Column < R.Column;
         end if;
         if L.Role /= R.Role then
            return L.Role < R.Role;
         end if;
         if L.Name_Length /= R.Name_Length then
            return L.Name_Length < R.Name_Length;
         end if;
         return L.Entity_Key < R.Entity_Key;
      end Occ_Less;

      package Occ_Idx_Sort is new Index_Vectors.Generic_Sorting (Occ_Less);

      --  Resolve relationships for an Entity_Info into sorted Encoded_Rel list
      function Resolve_Relationships
        (Ent : Entity_Info) return Encoded_Rel_Vectors.Vector
      is
         Result : Encoded_Rel_Vectors.Vector;
         Unique : Encoded_Rel_Vectors.Vector;
      begin
         for Rel of Ent.Relationships loop
            declare
               Target_Sym : Unbounded_String := Null_Unbounded_String;
            begin
               if Length (Rel.Target_Key) > 0
                 and then Rel.Target_Key /= Ent.Key
                 and then Symbol_By_Key.Contains (To_String (Rel.Target_Key))
               then
                  Target_Sym := To_Unbounded_String
                    (Symbol_By_Key.Element (To_String (Rel.Target_Key)));
               end if;

               if Length (Target_Sym) > 0 then
                  Result.Append
                    ((Target_Symbol      => Target_Sym,
                      Is_Implementation  => Rel.Is_Implementation,
                      Is_Type_Definition => Rel.Is_Type_Definition));
               end if;
            end;
         end loop;

         Rel_Sort.Sort (Result);
         for R of Result loop
            if Unique.Is_Empty or else Unique.Last_Element /= R then
               Unique.Append (R);
            end if;
         end loop;
         return Unique;
      end Resolve_Relationships;

      --  Build deterministic global and per-document local symbol strings
      procedure Assign_Symbols is
         All_Refs      : Entity_Ref_Vectors.Vector;
         Local_Counter : Natural := 0;
         Current_Doc   : Unbounded_String := Null_Unbounded_String;
      begin
         for C in Model.Entities.Iterate loop
            declare
               Key : constant String := Entity_Maps.Key (C);
               Ent : constant Entity_Info := Entity_Maps.Element (C);
            begin
               All_Refs.Append
                 ((Key         => To_Unbounded_String (Key),
                   Source_Path => Ent.Source_Path,
                   Line        => Ent.Line,
                   Column      => Ent.Column));
            end;
         end loop;

         Entity_Ref_Sort.Sort (All_Refs);

         for Ref of All_Refs loop
            declare
               Key : constant String := To_String (Ref.Key);
               Ent : constant Entity_Info := Model.Entities.Element (Key);
            begin
               if Ent.Is_Local and then not Ent.Is_External then
                  if Ent.Source_Path /= Current_Doc then
                     Current_Doc := Ent.Source_Path;
                     Local_Counter := 0;
                  end if;
                  Local_Counter := Local_Counter + 1;
                  Symbol_By_Key.Insert
                    (Key, Symbols.To_Local_Symbol (Local_Counter));
               else
                  declare
                     Ctx : constant Symbols.Symbol_Context :=
                       (if Ent.Is_External
                          and then Length (Ent.External_Manager) > 0
                        then Symbols.Make_Context
                          (To_String (Ent.External_Manager),
                           To_String (Ent.External_Package),
                           ".")
                        elsif Ent.Is_External then
                          Symbols.Make_Context (".", ".", ".")
                        else Pkg_Context);
                     Sym : constant String :=
                       Symbols.To_Symbol_String (Ent.Segments, Ctx);
                  begin
                     Symbol_By_Key.Insert (Key, Sym);
                  end;
               end if;
            end;
         end loop;
      end Assign_Symbols;

      --  Track which external entity keys are actually referenced
      Referenced_Keys : Bool_Maps.Map;

   begin
      Encode_Submessage_Field (Index_Buf, Index_Metadata_Field, Meta);

      --  Step 1: Assign SCIP symbol strings deterministically
      Assign_Symbols;

      --  Step 2: Group occurrences by project-relative document path
      for I in 1 .. Natural (Model.Occurrences.Length) loop
         declare
            Occ  : constant Occurrence_Info := Model.Occurrences (I);
            Path : constant String := To_String (Occ.Source_Path);
            Key  : constant String := To_String (Occ.Entity_Key);
         begin
            if not Model.Entities.Contains (Key) then
               raise Constraint_Error with
                 "occurrence references missing entity: " & Key;
            end if;
            if Model.Entities.Element (Key).Is_Local
              and then Model.Entities.Element (Key).Source_Path /=
                Occ.Source_Path
            then
               raise Constraint_Error with
                 "local occurrence crosses document boundary: " & Key;
            end if;
            if not Referenced_Keys.Contains (Key) then
               Referenced_Keys.Insert (Key, True);
            end if;
            if Occs_By_Doc.Contains (Path) then
               declare
                  Vec : Index_Vectors.Vector := Occs_By_Doc.Element (Path);
               begin
                  Vec.Append (I);
                  Occs_By_Doc.Replace (Path, Vec);
               end;
            else
               declare
                  Vec : Index_Vectors.Vector;
               begin
                  Vec.Append (I);
                  Occs_By_Doc.Insert (Path, Vec);
               end;
            end if;
         end;
      end loop;

      --  Also mark relationship target keys as referenced so external base
      --  types/subprograms appear in Index.external_symbols
      for C in Model.Entities.Iterate loop
         declare
            Ent : constant Entity_Info := Entity_Maps.Element (C);
         begin
            if not Ent.Is_External then
               for Rel of Ent.Relationships loop
                  if Length (Rel.Target_Key) > 0 then
                     declare
                        TK : constant String := To_String (Rel.Target_Key);
                     begin
                        if not Referenced_Keys.Contains (TK) then
                           Referenced_Keys.Insert (TK, True);
                        end if;
                     end;
                  end if;
               end loop;
            end if;
         end;
      end loop;

      --  Step 3: Collect sorted list of project document paths
      declare
         Doc_Paths : SCIP_Ada.LAL.Types.String_Vectors.Vector;
         Seen_Doc  : Bool_Maps.Map;
      begin
         for SF of Model.Source_Files loop
            declare
               P : constant String := To_String (SF);
            begin
               if not Seen_Doc.Contains (P) then
                  Seen_Doc.Insert (P, True);
                  Doc_Paths.Append (SF);
               end if;
            end;
         end loop;

         --  Also include any document paths from Occs_By_Doc not already in
         --  Model.Source_Files (defensive for unit tests building models
         --  manually).
         for C in Occs_By_Doc.Iterate loop
            declare
               P : constant String := Occ_List_Maps.Key (C);
            begin
               if not Seen_Doc.Contains (P) then
                  Seen_Doc.Insert (P, True);
                  Doc_Paths.Append (To_Unbounded_String (P));
               end if;
            end;
         end loop;

         declare
            package Doc_Sort is new
              SCIP_Ada.LAL.Types.String_Vectors.Generic_Sorting ("<");
         begin
            Doc_Sort.Sort (Doc_Paths);
         end;

         --  Step 4: Emit one Document per project-local file
         for DP of Doc_Paths loop
            declare
               Rel_Path    : constant String := To_String (DP);
               Doc         : Byte_Buffer;
               Has_Content : Boolean := False;
               Seen_Occ    : Bool_Maps.Map;
               Doc_Syms    : Sym_Emit_Vectors.Vector;
               Seen_Sym    : Bool_Maps.Map;
            begin
               Encode_String_Field
                 (Doc, Document_Relative_Path_Field, Rel_Path);
               Encode_String_Field
                 (Doc, Document_Language_Field, "ada");
               --  LAL columns count Unicode scalars, with Tab_Stop = 1.
               Encode_Varint_Field
                 (Doc, Document_Position_Encoding_Field, 3);

               --  Encode sorted occurrences in this document
               if Occs_By_Doc.Contains (Rel_Path) then
                  declare
                     Indices : Index_Vectors.Vector :=
                       Occs_By_Doc.Element (Rel_Path);
                  begin
                     Occ_Idx_Sort.Sort (Indices);

                     for Idx of Indices loop
                        declare
                           Occ : constant Occurrence_Info :=
                             Model.Occurrences (Idx);
                           Key : constant String :=
                             To_String (Occ.Entity_Key);
                        begin
                           if Symbol_By_Key.Contains (Key) then
                              declare
                                 Sym : constant String :=
                                   Symbol_By_Key.Element (Key);
                                 Occ_Key : constant String :=
                                   Ada.Strings.Fixed.Trim
                                     (Positive'Image (Occ.Line),
                                      Ada.Strings.Left)
                                   & ":" &
                                   Ada.Strings.Fixed.Trim
                                     (Positive'Image (Occ.Column),
                                      Ada.Strings.Left)
                                   & ":" & Sym;
                              begin
                                 if not Seen_Occ.Contains (Occ_Key) then
                                    Seen_Occ.Insert (Occ_Key, True);
                                    declare
                                       Buf : constant Byte_Buffer :=
                                         Encode_Occurrence
                                           (Occ.Line,
                                            Occ.Column,
                                            Occ.Name_Length,
                                            Sym,
                                            Occ.Role);
                                    begin
                                       Encode_Submessage_Field
                                         (Doc,
                                          Document_Occurrences_Field,
                                          Buf);
                                       Has_Content := True;
                                    end;
                                 end if;
                              end;
                           end if;
                        end;
                     end loop;
                  end;
               end if;

               --  Encode SymbolInformation for canonical entities defined in
               --  this document
               for C in Model.Entities.Iterate loop
                  declare
                     Key : constant String := Entity_Maps.Key (C);
                     Ent : constant Entity_Info := Entity_Maps.Element (C);
                  begin
                     if not Ent.Is_External
                       and then To_String (Ent.Source_Path) = Rel_Path
                       and then Symbol_By_Key.Contains (Key)
                     then
                        Doc_Syms.Append
                          ((Symbol_Str =>
                              To_Unbounded_String
                                (Symbol_By_Key.Element (Key)),
                            Entity_Key => To_Unbounded_String (Key)));
                     end if;
                  end;
               end loop;

               Sym_Emit_Sort.Sort (Doc_Syms);

               for SE of Doc_Syms loop
                  declare
                     Sym : constant String := To_String (SE.Symbol_Str);
                  begin
                     if not Seen_Sym.Contains (Sym) then
                        Seen_Sym.Insert (Sym, True);
                        declare
                           Ent  : constant Entity_Info :=
                             Model.Entities.Element
                               (To_String (SE.Entity_Key));
                           Rels : constant Encoded_Rel_Vectors.Vector :=
                             Resolve_Relationships (Ent);
                           SI   : constant Byte_Buffer :=
                             Encode_Symbol_Info (Sym, Ent, Rels);
                        begin
                           Encode_Submessage_Field
                             (Doc, Document_Symbols_Field, SI);
                           Has_Content := True;
                        end;
                     end if;
                  end;
               end loop;

               if Has_Content then
                  Encode_Submessage_Field
                    (Index_Buf, Index_Documents_Field, Doc);
               end if;
            end;
         end loop;
      end;

      --  Step 5: Emit sorted Index.external_symbols for referenced externals
      declare
         Ext_Syms : Sym_Emit_Vectors.Vector;
         Seen_Ext : Bool_Maps.Map;
      begin
         for C in Model.Entities.Iterate loop
            declare
               Key : constant String := Entity_Maps.Key (C);
               Ent : constant Entity_Info := Entity_Maps.Element (C);
            begin
               if Ent.Is_External
                 and then Referenced_Keys.Contains (Key)
                 and then Symbol_By_Key.Contains (Key)
               then
                  Ext_Syms.Append
                    ((Symbol_Str =>
                        To_Unbounded_String (Symbol_By_Key.Element (Key)),
                      Entity_Key => To_Unbounded_String (Key)));
               end if;
            end;
         end loop;

         Sym_Emit_Sort.Sort (Ext_Syms);

         for SE of Ext_Syms loop
            declare
               Sym : constant String := To_String (SE.Symbol_Str);
            begin
               if not Seen_Ext.Contains (Sym) then
                  Seen_Ext.Insert (Sym, True);
                  declare
                     Ent  : constant Entity_Info :=
                       Model.Entities.Element (To_String (SE.Entity_Key));
                     SI   : constant Byte_Buffer :=
                       Encode_Symbol_Info
                         (Sym, Ent, Encoded_Rel_Vectors.Empty_Vector);
                  begin
                     Encode_Submessage_Field
                       (Index_Buf, Index_External_Symbols_Field, SI);
                  end;
               end if;
            end;
         end loop;
      end;

      --  Step 6: Write protobuf binary to Output_Path
      declare
         use Ada.Streams.Stream_IO;
         F : File_Type;
      begin
         Create (F, Out_File, Output_Path);
         Write (F, Data (Index_Buf));
         Close (F);
      end;
   end Emit_Index;

end SCIP_Ada.SCIP.Emitter;
