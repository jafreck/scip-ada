with AUnit.Assertions;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with SCIP_Ada.LAL.Types;    use SCIP_Ada.LAL.Types;
with SCIP_Ada.SCIP.Symbols; use SCIP_Ada.SCIP.Symbols;

package body Test_SCIP_Symbols is

   procedure Check
     (Name     : String;
      Got      : String;
      Expected : String)
   is
   begin
      AUnit.Assertions.Assert
        (Got = Expected,
         Name & "; expected """ & Expected & """, got """ & Got & """");
   end Check;

   procedure Test_Core_Symbol_Kinds
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
      Alr_Ctx : constant Symbol_Context :=
        Make_Context ("alire", "my_project", ".");
      Dot_Ctx : constant Symbol_Context :=
        Make_Context (".", "standalone", "1.0.0");
   begin
      Check
        ("Package (top-level)",
         To_Symbol_String ("Hello", Namespace, Alr_Ctx),
         "scip-ada alire my_project . Hello/");
      Check
        ("Procedure in package",
         To_Symbol_String ("Hello.Say_Hello", Function_Kind, Alr_Ctx),
         "scip-ada alire my_project . Hello/Say_Hello().");
      Check
        ("Method in package",
         To_Symbol_String ("Hello.Start", Method, Alr_Ctx),
         "scip-ada alire my_project . Hello/Start().");
      Check
        ("Class type",
         To_Symbol_String ("Hello.Greeting", Class, Alr_Ctx),
         "scip-ada alire my_project . Hello/Greeting#");
      Check
        ("Interface type",
         To_Symbol_String ("Hello.Drawable", Interface_Kind, Alr_Ctx),
         "scip-ada alire my_project . Hello/Drawable#");
      Check
        ("Struct type",
         To_Symbol_String ("Hello.Point", Struct, Alr_Ctx),
         "scip-ada alire my_project . Hello/Point#");
      Check
        ("Enum type",
         To_Symbol_String ("Hello.Color", Enum, Alr_Ctx),
         "scip-ada alire my_project . Hello/Color#");
      Check
        ("Enum literal",
         To_Symbol_String ("Hello.Red", EnumMember, Alr_Ctx),
         "scip-ada alire my_project . Hello/Red.");
      Check
        ("Variable",
         To_Symbol_String ("Hello.X", Variable, Alr_Ctx),
         "scip-ada alire my_project . Hello/X.");
      Check
        ("Constant",
         To_Symbol_String ("Hello.Max", Constant_Kind, Alr_Ctx),
         "scip-ada alire my_project . Hello/Max.");
      Check
        ("Field",
         To_Symbol_String ("Hello.Length", Field, Alr_Ctx),
         "scip-ada alire my_project . Hello/Length.");
      Check
        ("Generic formal type",
         To_Symbol_String ("Hello.Element", TypeParameter, Alr_Ctx),
         "scip-ada alire my_project . Hello/[Element]");
      Check
        ("Parameter",
         To_Symbol_String ("Hello.Value", Parameter_Kind, Alr_Ctx),
         "scip-ada alire my_project . Hello/(Value)");
      Check
        ("Child package procedure",
         To_Symbol_String ("Parent.Child.Do_Work", Function_Kind, Alr_Ctx),
         "scip-ada alire my_project . Parent/Child/Do_Work().");
      Check
        ("Local symbol 1",
         To_Local_Symbol (1),
         "local 1");
      Check
        ("Local symbol 42",
         To_Local_Symbol (42),
         "local 42");
      Check
        ("Standalone GPR package",
         To_Symbol_String ("Utils", Namespace, Dot_Ctx),
         "scip-ada . standalone 1.0.0 Utils/");
   end Test_Core_Symbol_Kinds;

   procedure Test_Typed_Segments
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
      Ctx  : constant Symbol_Context := Make_Context (".", "shapes", ".");
      Segs : Segment_Vectors.Vector;
   begin
      --  Record component: Shapes/Shape#X.
      Segs.Append
        ((Name => To_Unbounded_String ("Shapes"),
          Kind => Namespace_Segment, Overload => 0));
      Segs.Append
        ((Name => To_Unbounded_String ("Shape"),
          Kind => Type_Segment, Overload => 0));
      Segs.Append
        ((Name => To_Unbounded_String ("X"),
          Kind => Term_Segment, Overload => 0));
      Check
        ("Record component typed segments",
         To_Symbol_String (Segs, Ctx),
         "scip-ada . shapes . Shapes/Shape#X.");

      --  Overloaded subprogram parameter: Shapes/Area(+1).(S)
      Segs.Clear;
      Segs.Append
        ((Name => To_Unbounded_String ("Shapes"),
          Kind => Namespace_Segment, Overload => 0));
      Segs.Append
        ((Name => To_Unbounded_String ("Area"),
          Kind => Method_Segment, Overload => 1));
      Segs.Append
        ((Name => To_Unbounded_String ("S"),
          Kind => Parameter_Segment, Overload => 0));
      Check
        ("Overloaded subprogram parameter",
         To_Symbol_String (Segs, Ctx),
         "scip-ada . shapes . Shapes/Area(+1).(S)");
   end Test_Typed_Segments;

   procedure Test_Descriptor_Helpers
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
      Alr_Ctx : constant Symbol_Context :=
        Make_Context ("alire", "my_project", ".");
   begin
      Check
        ("Method descriptor with overload",
         Format_Descriptor
           ((Name     => To_Unbounded_String ("Put"),
             Kind     => Method,
             Overload => 3)),
         "Put(+3).");
      Check
        ("Parameter descriptor",
         Format_Descriptor
           ((Name     => To_Unbounded_String ("Item"),
             Kind     => Parameter,
             Overload => 0)),
         "(Item)");
      Check
        ("Meta descriptor",
         Format_Descriptor
           ((Name     => To_Unbounded_String ("Info"),
             Kind     => Meta,
             Overload => 0)),
         "Info:");
      Check
        ("Macro descriptor",
         Format_Descriptor
           ((Name     => To_Unbounded_String ("Expand"),
             Kind     => Macro,
             Overload => 0)),
         "Expand!");

      declare
         Chain : Descriptor_Vectors.Vector;
      begin
         Chain.Append
           ((Name     => To_Unbounded_String ("Pkg"),
             Kind     => Namespace,
             Overload => 0));
         Chain.Append
           ((Name     => To_Unbounded_String ("My_Type"),
             Kind     => Type_Descriptor,
             Overload => 0));
         Check
           ("Build_Symbol manual chain",
            Build_Symbol (Alr_Ctx, Chain),
            "scip-ada alire my_project . Pkg/My_Type#");
      end;

      Check
        ("Make_Symbol convenience helper",
         Make_Symbol ("test_pkg", "Greet"),
         "scip-ada . test_pkg . Greet/");
   end Test_Descriptor_Helpers;

   procedure Test_Kind_Values
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
   begin
      AUnit.Assertions.Assert (Kind_Value (Unspecified) = 0, "Unspecified=0");
      AUnit.Assertions.Assert (Kind_Value (Class) = 7, "Class=7");
      AUnit.Assertions.Assert (Kind_Value (Constant_Kind) = 8, "Constant=8");
      AUnit.Assertions.Assert (Kind_Value (Enum) = 11, "Enum=11");
      AUnit.Assertions.Assert (Kind_Value (EnumMember) = 12, "EnumMember=12");
      AUnit.Assertions.Assert (Kind_Value (Field) = 15, "Field=15");
      AUnit.Assertions.Assert (Kind_Value (Function_Kind) = 17, "Function=17");
      AUnit.Assertions.Assert
        (Kind_Value (Interface_Kind) = 21, "Interface=21");
      AUnit.Assertions.Assert (Kind_Value (Method) = 26, "Method=26");
      AUnit.Assertions.Assert (Kind_Value (Namespace) = 30, "Namespace=30");
      AUnit.Assertions.Assert
        (Kind_Value (Parameter_Kind) = 37, "Parameter=37");
      AUnit.Assertions.Assert (Kind_Value (Struct) = 49, "Struct=49");
      AUnit.Assertions.Assert (Kind_Value (Type_Kind) = 54, "Type=54");
      AUnit.Assertions.Assert
        (Kind_Value (TypeParameter) = 58, "TypeParameter=58");
      AUnit.Assertions.Assert (Kind_Value (Variable) = 61, "Variable=61");
   end Test_Kind_Values;

   procedure Test_Name_Escaping
     (T : in out SCIP_Ada.Tests.Fixture)
   is
      pragma Unreferenced (T);
      Alr_Ctx : constant Symbol_Context :=
        Make_Context ("alire", "my_project", ".");
   begin
      Check
        ("Plain name no escaping",
         Format_Descriptor
           ((Name     => To_Unbounded_String ("Hello"),
             Kind     => Term,
             Overload => 0)),
         "Hello.");
      Check
        ("Name with space",
         Format_Descriptor
           ((Name     => To_Unbounded_String ("My Name"),
             Kind     => Term,
             Overload => 0)),
         "`My Name`.");
      Check
        ("Name with backtick",
         Format_Descriptor
           ((Name     => To_Unbounded_String ("has`tick"),
             Kind     => Term,
             Overload => 0)),
         "`has``tick`.");
      Check
        ("Operator + descriptor",
         Format_Descriptor
           ((Name     => To_Unbounded_String ("""+"""),
             Kind     => Method,
             Overload => 0)),
         "`""+""`().");
      Check
        ("Operator = full symbol",
         To_Symbol_String ("Hello." & """=""", Function_Kind, Alr_Ctx),
         "scip-ada alire my_project . Hello/`""=""`().");
   end Test_Name_Escaping;

end Test_SCIP_Symbols;
