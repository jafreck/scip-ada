--  SCIP_Ada.LAL.Types — Semantic model extracted by Libadalang
--
--  Defines the data structures shared between the LAL analyzer and the
--  SCIP emitter: symbol kinds, typed scope segments, entities, occurrences,
--  relationships, and the project-wide Semantic_Model.

with Ada.Containers.Indefinite_Hashed_Maps;
with Ada.Containers.Vectors;
with Ada.Strings.Hash;
with Ada.Strings.Unbounded;

package SCIP_Ada.LAL.Types is

   use Ada.Strings.Unbounded;

   ---------------------------------------------------------------------------
   --  SCIP SymbolInformation.Kind values used for Ada
   ---------------------------------------------------------------------------

   type SCIP_Symbol_Kind is
     (Unspecified,
      Class,
      Constant_Kind,
      Enum,
      EnumMember,
      Field,
      Function_Kind,
      Interface_Kind,
      Method,
      Namespace,
      Parameter_Kind,
      Struct,
      Type_Kind,
      TypeParameter,
      Variable);

   --  Return the SCIP protobuf integer enum value for Kind.
   function Kind_Value (Kind : SCIP_Symbol_Kind) return Natural;

   ---------------------------------------------------------------------------
   --  SCIP SymbolRole bitmask constants (matching scip.proto)
   ---------------------------------------------------------------------------

   Role_Definition         : constant Natural := 1;
   Role_Import             : constant Natural := 2;
   Role_Write_Access       : constant Natural := 4;
   Role_Read_Access        : constant Natural := 8;
   Role_Forward_Definition : constant Natural := 64;

   ---------------------------------------------------------------------------
   --  Typed scope segments for building accurate SCIP descriptor chains
   ---------------------------------------------------------------------------

   type Segment_Kind is
     (Namespace_Segment,      --  Name/
      Type_Segment,           --  Name#
      Term_Segment,           --  Name.
      Method_Segment,         --  Name(overload).
      Type_Parameter_Segment, --  [Name]
      Parameter_Segment);     --  (Name)

   type Scope_Segment is record
      Name     : Unbounded_String;
      Kind     : Segment_Kind := Term_Segment;
      Overload : Natural := 0;  --  For Method_Segment; 0 = no disambiguator
   end record;

   package Segment_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Scope_Segment);

   --  Map an SCIP_Symbol_Kind to its SCIP descriptor segment kind.
   function Kind_To_Segment_Kind
     (Kind : SCIP_Symbol_Kind) return Segment_Kind;

   ---------------------------------------------------------------------------
   --  Relationships between entities
   ---------------------------------------------------------------------------

   type Relationship_Kind is (Extends, Implements, Overrides);

   type Relationship_Info is record
      Target_Key         : Unbounded_String;
      --  Canonical entity key of the target entity in Semantic_Model.Entities
      Fallback_Target    : Unbounded_String;
      --  Unresolved spelling only; never synthesized into a target symbol
      Kind               : Relationship_Kind := Extends;
      Is_Implementation  : Boolean := False;
      Is_Type_Definition : Boolean := False;
   end record;

   package Relationship_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Relationship_Info);

   ---------------------------------------------------------------------------
   --  Entity_Info — canonical declaration metadata
   ---------------------------------------------------------------------------

   type Entity_Info is record
      Key              : Unbounded_String;  --  canonical "path:line:col"
      Name             : Unbounded_String;  --  simple name (e.g. "Area")
      Segments         : Segment_Vectors.Vector;
      Source_Path      : Unbounded_String;  --  project-relative or external
      Line             : Positive := 1;
      Column           : Positive := 1;
      Kind             : SCIP_Symbol_Kind := Unspecified;
      Is_External      : Boolean := False;
      Is_Local         : Boolean := False;
      External_Manager : Unbounded_String;
      External_Package : Unbounded_String;
      Signature        : Unbounded_String;
      Documentation    : Unbounded_String;
      Display_Name     : Unbounded_String;  --  override (e.g. "abstract Foo")
      Relationships    : Relationship_Vectors.Vector;
   end record;

   package Entity_Maps is new Ada.Containers.Indefinite_Hashed_Maps
     (Key_Type        => String,
      Element_Type    => Entity_Info,
      Hash            => Ada.Strings.Hash,
      Equivalent_Keys => "=");

   ---------------------------------------------------------------------------
   --  Occurrence_Info — a definition or reference site in a project file
   ---------------------------------------------------------------------------

   type Occurrence_Info is record
      Source_Path : Unbounded_String;  --  project-relative
      Line        : Positive := 1;
      Column      : Positive := 1;
      Name_Length : Natural := 0;
      Role        : Natural := 0;      --  SCIP SymbolRole bitmask
      Entity_Key  : Unbounded_String;  --  key into Semantic_Model.Entities
   end record;

   package Occurrence_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Occurrence_Info);

   package String_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Unbounded_String);

   ---------------------------------------------------------------------------
   --  Semantic_Model — complete analysis output for a project
   ---------------------------------------------------------------------------

   type Semantic_Model is record
      Entities     : Entity_Maps.Map;
      Occurrences  : Occurrence_Vectors.Vector;
      Source_Files : String_Vectors.Vector;  --  project-relative, sorted
      Project_Root : Unbounded_String;
      Text_Encoding : Natural := 1;  --  SCIP UTF8, or 0 if not representable
      Unresolved_References : Natural := 0;
   end record;

   ---------------------------------------------------------------------------
   --  Helpers
   ---------------------------------------------------------------------------

   --  Build a canonical map key "path:line:col" for an entity declaration.
   function Make_Entity_Key
     (Path : String;
      Line : Positive;
      Col  : Positive) return String;

end SCIP_Ada.LAL.Types;
