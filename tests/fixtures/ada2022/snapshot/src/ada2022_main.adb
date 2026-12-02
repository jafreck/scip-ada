  --  Ada 2022 Main — exercises Ada 2022 language constructs
  --  Features tested:
  --    - Delta aggregates
  --    - Iterated component associations
  --    - Declare expressions
  --    - Target name symbol (@) in assignments
  --    - Default_Initial_Condition aspect (via Ada2022_Types)
  --    - Image attribute on all types ('Image without prefix in Ada 2022)
  
  with Ada.Text_IO;   use Ada.Text_IO;
//     ^^^ reference scip-ada gnat ada_runtime . Ada/
//         ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
//                        ^^^ reference scip-ada gnat ada_runtime . Ada/
//                            ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
  with Ada2022_Types; use Ada2022_Types;
//     ^^^^^^^^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/
//                        ^^^^^^^^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/
  
  procedure Ada2022_Main is
//          ^^^^^^^^^^^^ definition scip-ada . Ada2022 . Ada2022_Main().
//          kind Function
  
     -----------------------------------------------------------------
     --  Delta aggregates
     -----------------------------------------------------------------
     Origin : constant Point := (X => 0, Y => 0);
//   ^^^^^^ definition local 1
//   kind Constant
//   documentation
//   > --------------------------------------------------------------
//   > Delta aggregates
//   > --------------------------------------------------------------
//                     ^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Point#
//                               ^ reference scip-ada . Ada2022 . Ada2022_Types/Point#X.
//                                       ^ reference scip-ada . Ada2022 . Ada2022_Types/Point#Y.
  
     --  Record delta aggregate: modify one field
     P1 : Point := (Origin with delta X => 10);
//   ^^ definition local 2
//   kind Variable
//   documentation
//   > Record delta aggregate: modify one field
//        ^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Point#
//                  ^^^^^^ reference local 1
//                                    ^ reference scip-ada . Ada2022 . Ada2022_Types/Point#X.
  
     --  Chain delta: modify both fields
     P2 : constant Point := (P1 with delta Y => 20);
//   ^^ definition local 3
//   kind Constant
//   documentation
//   > Chain delta: modify both fields
//                 ^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Point#
//                           ^^ reference local 2
//                                         ^ reference scip-ada . Ada2022 . Ada2022_Types/Point#Y.
  
     --  Color delta aggregate
     Base_Color : constant Color := (R => 255, G => 128, B => 0, A => 255);
//   ^^^^^^^^^^ definition local 4
//   kind Constant
//   documentation
//   > Color delta aggregate
//                         ^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Color#
//                                   ^ reference scip-ada . Ada2022 . Ada2022_Types/Color#R.
//                                             ^ reference scip-ada . Ada2022 . Ada2022_Types/Color#G.
//                                                       ^ reference scip-ada . Ada2022 . Ada2022_Types/Color#B.
//                                                               ^ reference scip-ada . Ada2022 . Ada2022_Types/Color#A.
     Faded      : constant Color := (Base_Color with delta A => 128);
//   ^^^^^ definition local 5
//   kind Constant
//                         ^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Color#
//                                   ^^^^^^^^^^ reference local 4
//                                                         ^ reference scip-ada . Ada2022 . Ada2022_Types/Color#A.
  
     -----------------------------------------------------------------
     --  Iterated component associations
     -----------------------------------------------------------------
  
     --  Array with iterated association: squares
     Squares : constant Fixed_Array := (for I in 1 .. 5 => I * I);
//   ^^^^^^^ definition local 6
//   kind Constant
//   documentation
//   > Array with iterated association: squares
//                      ^^^^^^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Fixed_Array#
//                                          ^ definition local 7
//                                          kind Variable
//                                                         ^ reference local 7
//                                                             ^ reference local 7
  
     --  Array with expression
     Doubled : constant Fixed_Array := (for I in 1 .. 5 => I * 2);
//   ^^^^^^^ definition local 8
//   kind Constant
//   documentation
//   > Array with expression
//                      ^^^^^^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Fixed_Array#
//                                          ^ definition local 9
//                                          kind Variable
//                                                         ^ reference local 9
  
     -----------------------------------------------------------------
     --  Target name symbol (@) in assignments
     -----------------------------------------------------------------
     Counter : Integer := 10;
//   ^^^^^^^ definition local 10
//   kind Variable
//   documentation
//   > --------------------------------------------------------------
//   > Target name symbol (@) in assignments
//   > --------------------------------------------------------------
//             ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
  
     -----------------------------------------------------------------
     --  Default_Initial_Condition (aspect on Positive_Int type)
     -----------------------------------------------------------------
     PI : Positive_Int := Make (42);
//   ^^ definition local 11
//   kind Variable
//   documentation
//   > --------------------------------------------------------------
//   > Default_Initial_Condition (aspect on Positive_Int type)
//   > --------------------------------------------------------------
//        ^^^^^^^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Positive_Int#
//                        ^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Make().
  
     -----------------------------------------------------------------
     --  Declare expression
     -----------------------------------------------------------------
     function Triangle_Area (Base, Height : Float) return Float is
//            ^^^^^^^^^^^^^ definition local 12
//            kind Function
//            documentation
//            > --------------------------------------------------------------
//            > Declare expression
//            > --------------------------------------------------------------
//                           ^^^^ definition local 13
//                           kind Parameter
//                                 ^^^^^^ definition local 14
//                                 kind Parameter
//                                          ^^^^^ reference scip-ada gnat standard . Standard/Float#
//                                                        ^^^^^ reference scip-ada gnat standard . Standard/Float#
       (declare
          Half : constant Float := Base / 2.0;
//        ^^^^ definition local 15
//        kind Constant
//                        ^^^^^ reference scip-ada gnat standard . Standard/Float#
//                                 ^^^^ reference local 13
        begin
          Half * Height);
//        ^^^^ reference local 15
//               ^^^^^^ reference local 14
  
     -----------------------------------------------------------------
     --  Local subprogram using Ada 2022 features
     -----------------------------------------------------------------
     procedure Show_Point (Label : String; P : Point) is
//             ^^^^^^^^^^ definition local 16
//             kind Function
//             documentation
//             > --------------------------------------------------------------
//             > Local subprogram using Ada 2022 features
//             > --------------------------------------------------------------
//                         ^^^^^ definition local 17
//                         kind Parameter
//                                 ^^^^^^ reference scip-ada gnat standard . Standard/String#
//                                         ^ definition local 18
//                                         kind Parameter
//                                             ^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Point#
     begin
        Put_Line (Label & ": (" & P.X'Image & "," & P.Y'Image & ")");
//      ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                ^^^^^ reference local 17
//                                ^ reference local 18
//                                  ^ reference scip-ada . Ada2022 . Ada2022_Types/Point#X.
//                                                  ^ reference local 18
//                                                    ^ reference scip-ada . Ada2022 . Ada2022_Types/Point#Y.
     end Show_Point;
//       ^^^^^^^^^^ reference local 16
  
     procedure Show_Array (Label : String; A : Fixed_Array) is
//             ^^^^^^^^^^ definition local 19
//             kind Function
//                         ^^^^^ definition local 20
//                         kind Parameter
//                                 ^^^^^^ reference scip-ada gnat standard . Standard/String#
//                                         ^ definition local 21
//                                         kind Parameter
//                                             ^^^^^^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Fixed_Array#
     begin
        Put (Label & ": [");
//      ^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put(+3).
//           ^^^^^ reference local 20
        for I in A'Range loop
//          ^ definition local 22
//          kind Variable
//               ^ reference local 21
           Put (A (I)'Image);
//         ^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put(+3).
//              ^ reference local 21
//                 ^ reference local 22
           if I < A'Last then
//            ^ reference local 22
//                ^ reference local 21
              Put (",");
//            ^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put(+3).
           end if;
        end loop;
        Put_Line ("]");
//      ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
     end Show_Array;
//       ^^^^^^^^^^ reference local 19
  
     --  More locals for testing
     Area_Val : Float;
//   ^^^^^^^^ definition local 23
//   kind Variable
//   documentation
//   > More locals for testing
//              ^^^^^ reference scip-ada gnat standard . Standard/Float#
  
  begin
     -----------------------------------------------------------------
     --  Show delta aggregate results
     -----------------------------------------------------------------
     Show_Point ("Origin", Origin);
//   ^^^^^^^^^^ reference local 16
//                         ^^^^^^ reference local 1
     Show_Point ("P1 (delta X)", P1);
//   ^^^^^^^^^^ reference local 16
//                               ^^ reference local 2
     Show_Point ("P2 (delta Y)", P2);
//   ^^^^^^^^^^ reference local 16
//                               ^^ reference local 3
  
     Put_Line ("Faded alpha: " & Faded.A'Image);
//   ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                               ^^^^^ reference local 5
//                                     ^ reference scip-ada . Ada2022 . Ada2022_Types/Color#A.
  
     -----------------------------------------------------------------
     --  Show iterated component associations
     -----------------------------------------------------------------
     Show_Array ("Squares", Squares);
//   ^^^^^^^^^^ reference local 19
//                          ^^^^^^^ reference local 6
     Show_Array ("Doubled", Doubled);
//   ^^^^^^^^^^ reference local 19
//                          ^^^^^^^ reference local 8
  
     -----------------------------------------------------------------
     --  Target name (@) — increment Counter using @
     -----------------------------------------------------------------
     Counter := @ + 5;
//   ^^^^^^^ reference local 10
     Put_Line ("Counter after @+5: " & Counter'Image);
//   ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                                     ^^^^^^^ reference local 10
  
     Counter := @ * 2;
//   ^^^^^^^ reference local 10
     Put_Line ("Counter after @*2: " & Counter'Image);
//   ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                                     ^^^^^^^ reference local 10
  
     -----------------------------------------------------------------
     --  Declare expression
     -----------------------------------------------------------------
     Area_Val := Triangle_Area (10.0, 5.0);
//   ^^^^^^^^ reference local 23
//               ^^^^^^^^^^^^^ reference local 12
     Put_Line ("Triangle area: " & Area_Val'Image);
//   ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                                 ^^^^^^^^ reference local 23
  
     -----------------------------------------------------------------
     --  Default_Initial_Condition — use the validated type
     -----------------------------------------------------------------
     Put_Line ("Positive_Int value: " & Get (PI)'Image);
//   ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                                      ^^^ reference scip-ada . Ada2022 . Ada2022_Types/Get().
//                                           ^^ reference local 11
     PI := Make (99);
//   ^^ reference local 11
//         ^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Make().
     Put_Line ("Updated value: " & Get (PI)'Image);
//   ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                                 ^^^ reference scip-ada . Ada2022 . Ada2022_Types/Get().
//                                      ^^ reference local 11
  
     -----------------------------------------------------------------
     --  Ada 2022 'Image on non-scalar prefix (if supported)
     -----------------------------------------------------------------
     Put_Line ("Direction: " & North'Image);
//   ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                             ^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Direction#North.
  
  end Ada2022_Main;
//    ^^^^^^^^^^^^ reference scip-ada . Ada2022 . Ada2022_Main().
  
