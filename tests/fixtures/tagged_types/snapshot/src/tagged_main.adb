  with Ada.Text_IO;
//     ^^^ reference scip-ada gnat ada_runtime . Ada/
//         ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
  with Shapes;
//     ^^^^^^ reference scip-ada . Tagged_Types . Shapes/
  
  procedure Tagged_Main is
//          ^^^^^^^^^^^ definition scip-ada . Tagged_Types . Tagged_Main().
//          kind Function
     C : Shapes.Circle := (X => 0.0, Y => 0.0, Radius => 5.0);
//   ^ definition local 1
//   kind Variable
//       ^^^^^^ reference scip-ada . Tagged_Types . Shapes/
//              ^^^^^^ reference scip-ada . Tagged_Types . Shapes/Circle#
//                         ^ reference scip-ada . Tagged_Types . Shapes/Shape#X.
//                                   ^ reference scip-ada . Tagged_Types . Shapes/Shape#Y.
//                                             ^^^^^^ reference scip-ada . Tagged_Types . Shapes/Circle#Radius.
     R : Shapes.Rectangle := (X => 1.0, Y => 2.0, Width => 3.0, Height => 4.0);
//   ^ definition local 2
//   kind Variable
//       ^^^^^^ reference scip-ada . Tagged_Types . Shapes/
//              ^^^^^^^^^ reference scip-ada . Tagged_Types . Shapes/Rectangle#
//                            ^ reference scip-ada . Tagged_Types . Shapes/Shape#X.
//                                      ^ reference scip-ada . Tagged_Types . Shapes/Shape#Y.
//                                                ^^^^^ reference scip-ada . Tagged_Types . Shapes/Rectangle#Width.
//                                                              ^^^^^^ reference scip-ada . Tagged_Types . Shapes/Rectangle#Height.
  
     procedure Print_Area (S : Shapes.Shape'Class) is
//             ^^^^^^^^^^ definition local 3
//             kind Function
//                         ^ definition local 4
//                         kind Parameter
//                             ^^^^^^ reference scip-ada . Tagged_Types . Shapes/
//                                    ^^^^^ reference scip-ada . Tagged_Types . Shapes/Shape#
     begin
        Ada.Text_IO.Put_Line ("Area:" & Float'Image (Shapes.Area (S)));
//      ^^^ reference scip-ada gnat ada_runtime . Ada/
//          ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
//                  ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                                      ^^^^^ reference scip-ada gnat standard . Standard/Float#
//                                                   ^^^^^^ reference scip-ada . Tagged_Types . Shapes/
//                                                          ^^^^ reference scip-ada . Tagged_Types . Shapes/Area().
//                                                                ^ reference local 4
     end Print_Area;
//       ^^^^^^^^^^ reference local 3
  begin
     Print_Area (S => C);
//   ^^^^^^^^^^ reference local 3
//               ^ reference local 4
//                    ^ reference local 1
     Print_Area (S => R);
//   ^^^^^^^^^^ reference local 3
//               ^ reference local 4
//                    ^ reference local 2
  
     Shapes.Move (C, 1.0, 2.0);
//   ^^^^^^ reference scip-ada . Tagged_Types . Shapes/
//          ^^^^ reference scip-ada . Tagged_Types . Shapes/Move().
//                ^ reference local 1
     Ada.Text_IO.Put_Line ("Circle moved to:" &
//   ^^^ reference scip-ada gnat ada_runtime . Ada/
//       ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
//               ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
                            Float'Image (C.X) & "," & Float'Image (C.Y));
//                          ^^^^^ reference scip-ada gnat standard . Standard/Float#
//                                       ^ reference local 1
//                                         ^ reference scip-ada . Tagged_Types . Shapes/Shape#X.
//                                                    ^^^^^ reference scip-ada gnat standard . Standard/Float#
//                                                                 ^ reference local 1
//                                                                   ^ reference scip-ada . Tagged_Types . Shapes/Shape#Y.
  end Tagged_Main;
//    ^^^^^^^^^^^ reference scip-ada . Tagged_Types . Tagged_Main().
  
