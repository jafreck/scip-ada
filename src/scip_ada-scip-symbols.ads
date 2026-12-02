--  SCIP_Ada.SCIP.Symbols — SCIP symbol string construction
--
--  Builds fully-qualified SCIP symbol strings from Ada entity information.
--  Format: "scip-ada <manager> <package> <version> <descriptors>"

with Ada.Strings.Unbounded;
with Ada.Containers.Vectors;
with SCIP_Ada.LAL.Types;

package SCIP_Ada.SCIP.Symbols is

   use Ada.Strings.Unbounded;

   Scheme : constant String := "scip-ada";

   ---------------------------------------------------------------------------
   --  Descriptor_Kind — SCIP descriptor suffix variants
   ---------------------------------------------------------------------------

   type Descriptor_Kind is
     (Namespace,       --  Name/
      Type_Descriptor, --  Name#
      Term,            --  Name.
      Method,          --  Name(overload).
      Type_Parameter,  --  [Name]
      Parameter,       --  (Name)
      Meta,            --  Name:
      Macro);          --  Name!

   ---------------------------------------------------------------------------
   --  Descriptor — one segment in a descriptor chain
   ---------------------------------------------------------------------------

   type Descriptor is record
      Name     : Unbounded_String;
      Kind     : Descriptor_Kind := Term;
      Overload : Natural := 0;  --  For Method descriptors; 0 = no suffix
   end record;

   package Descriptor_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Descriptor);

   ---------------------------------------------------------------------------
   --  Symbol_Context — carries project-level info needed for symbol creation
   ---------------------------------------------------------------------------

   type Symbol_Context is record
      Manager      : Unbounded_String;  --  "alire", "gnat", or "."
      Package_Name : Unbounded_String;  --  crate/project name
      Version      : Unbounded_String;  --  version string or "."
   end record;

   --  Convenience constructor
   function Make_Context
     (Manager      : String;
      Package_Name : String;
      Version      : String := ".") return Symbol_Context;

   ---------------------------------------------------------------------------
   --  Symbol string construction
   ---------------------------------------------------------------------------

   --  Build a SCIP symbol string from typed scope segments and context.
   function To_Symbol_String
     (Segments : SCIP_Ada.LAL.Types.Segment_Vectors.Vector;
      Context  : Symbol_Context) return String;

   --  Build a SCIP symbol string from a dot-separated qualified name and kind.
   --  Intermediate segments use Namespace ('/'), and the final segment uses
   --  the descriptor kind derived from Kind.
   function To_Symbol_String
     (Qualified_Name : String;
      Kind           : SCIP_Ada.LAL.Types.SCIP_Symbol_Kind;
      Context        : Symbol_Context) return String;

   --  Build a local symbol string (file-scoped, not globally addressable).
   function To_Local_Symbol (Local_Id : Positive) return String;

   --  Map an LAL SCIP_Symbol_Kind to a SCIP Descriptor_Kind.
   function Kind_To_Descriptor_Kind
     (Kind : SCIP_Ada.LAL.Types.SCIP_Symbol_Kind) return Descriptor_Kind;

   --  Map an LAL Segment_Kind to a SCIP Descriptor_Kind.
   function Segment_To_Descriptor_Kind
     (Kind : SCIP_Ada.LAL.Types.Segment_Kind) return Descriptor_Kind;

   --  Format a single descriptor as its SCIP string suffix.
   function Format_Descriptor (D : Descriptor) return String;

   --  Build a complete symbol from context + descriptor chain.
   function Build_Symbol
     (Context     : Symbol_Context;
      Descriptors : Descriptor_Vectors.Vector) return String;

   ---------------------------------------------------------------------------
   --  Convenience helper
   ---------------------------------------------------------------------------

   function Make_Symbol
     (Package_Name : String;
      Entity_Name  : String;
      Descriptor   : String := "") return String;

end SCIP_Ada.SCIP.Symbols;
