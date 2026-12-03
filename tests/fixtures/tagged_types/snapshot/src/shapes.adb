  with Ada.Text_IO;
//     ^^^ reference scip-ada gnat ada_runtime . Ada/
//         ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
  
  package body Shapes is
//             ^^^^^^ definition scip-ada . Tagged_Types . Shapes/
     procedure Move (S : in out Shape; DX, DY : Float) is
//             ^^^^ definition scip-ada . Tagged_Types . Shapes/Move().
//                   ^ definition scip-ada . Tagged_Types . Shapes/Move().(S)
//                              ^^^^^ reference scip-ada . Tagged_Types . Shapes/Shape#
//                                     ^^ definition scip-ada . Tagged_Types . Shapes/Move().(DX)
//                                         ^^ definition scip-ada . Tagged_Types . Shapes/Move().(DY)
//                                              ^^^^^ reference scip-ada gnat standard . Standard/Float#
     begin
        S.X := S.X + DX;
//      ^ reference scip-ada . Tagged_Types . Shapes/Move().(S)
//        ^ reference scip-ada . Tagged_Types . Shapes/Shape#X.
//             ^ reference scip-ada . Tagged_Types . Shapes/Move().(S)
//               ^ reference scip-ada . Tagged_Types . Shapes/Shape#X.
//                   ^^ reference scip-ada . Tagged_Types . Shapes/Move().(DX)
        S.Y := S.Y + DY;
//      ^ reference scip-ada . Tagged_Types . Shapes/Move().(S)
//        ^ reference scip-ada . Tagged_Types . Shapes/Shape#Y.
//             ^ reference scip-ada . Tagged_Types . Shapes/Move().(S)
//               ^ reference scip-ada . Tagged_Types . Shapes/Shape#Y.
//                   ^^ reference scip-ada . Tagged_Types . Shapes/Move().(DY)
     end Move;
//       ^^^^ reference scip-ada . Tagged_Types . Shapes/Move().
  
     overriding function Area (S : Circle) return Float is
//                       ^^^^ definition scip-ada . Tagged_Types . Shapes/Area(+1).
//                             ^ definition scip-ada . Tagged_Types . Shapes/Area(+1).(S)
//                                 ^^^^^^ reference scip-ada . Tagged_Types . Shapes/Circle#
//                                                ^^^^^ reference scip-ada gnat standard . Standard/Float#
        Pi : constant Float := 3.14159;
//      ^^ definition local 1
//      kind Constant
//                    ^^^^^ reference scip-ada gnat standard . Standard/Float#
     begin
        return Pi * S.Radius * S.Radius;
//             ^^ reference local 1
//                  ^ reference scip-ada . Tagged_Types . Shapes/Area(+1).(S)
//                    ^^^^^^ reference scip-ada . Tagged_Types . Shapes/Circle#Radius.
//                             ^ reference scip-ada . Tagged_Types . Shapes/Area(+1).(S)
//                               ^^^^^^ reference scip-ada . Tagged_Types . Shapes/Circle#Radius.
     end Area;
//       ^^^^ reference scip-ada . Tagged_Types . Shapes/Area(+1).
  
     overriding procedure Draw (S : Circle) is
//                        ^^^^ definition scip-ada . Tagged_Types . Shapes/Draw(+1).
//                              ^ definition scip-ada . Tagged_Types . Shapes/Draw(+1).(S)
//                                  ^^^^^^ reference scip-ada . Tagged_Types . Shapes/Circle#
     begin
        Ada.Text_IO.Put_Line ("Drawing circle");
//      ^^^ reference scip-ada gnat ada_runtime . Ada/
//          ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
//                  ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
     end Draw;
//       ^^^^ reference scip-ada . Tagged_Types . Shapes/Draw(+1).
  
     overriding function Area (S : Rectangle) return Float is
//                       ^^^^ definition scip-ada . Tagged_Types . Shapes/Area(+2).
//                             ^ definition scip-ada . Tagged_Types . Shapes/Area(+2).(S)
//                                 ^^^^^^^^^ reference scip-ada . Tagged_Types . Shapes/Rectangle#
//                                                   ^^^^^ reference scip-ada gnat standard . Standard/Float#
     begin
        return S.Width * S.Height;
//             ^ reference scip-ada . Tagged_Types . Shapes/Area(+2).(S)
//               ^^^^^ reference scip-ada . Tagged_Types . Shapes/Rectangle#Width.
//                       ^ reference scip-ada . Tagged_Types . Shapes/Area(+2).(S)
//                         ^^^^^^ reference scip-ada . Tagged_Types . Shapes/Rectangle#Height.
     end Area;
//       ^^^^ reference scip-ada . Tagged_Types . Shapes/Area(+2).
  end Shapes;
//    ^^^^^^ reference scip-ada . Tagged_Types . Shapes/
  
