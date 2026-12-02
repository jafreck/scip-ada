  with Ada.Text_IO;
//     ^^^ reference scip-ada gnat ada_runtime . Ada/
//         ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
  with Utils;
//     ^^^^^ reference scip-ada . Multi_Unit . Utils/
  with Utils.Strings;
//     ^^^^^ reference scip-ada . Multi_Unit . Utils/
//           ^^^^^^^ reference scip-ada . Multi_Unit . Utils/Strings/
  
  procedure Multi_Main is
//          ^^^^^^^^^^ definition scip-ada . Multi_Unit . Multi_Main().
//          kind Function
     Sum  : constant Integer := Utils.Add (3, 4);
//   ^^^ definition local 1
//   kind Constant
//                   ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
//                              ^^^^^ reference scip-ada . Multi_Unit . Utils/
//                                    ^^^ reference scip-ada . Multi_Unit . Utils/Add().
     Fact : constant Positive := Utils.Factorial (5);
//   ^^^^ definition local 2
//   kind Constant
//                   ^^^^^^^^ reference scip-ada gnat standard . Standard/Positive#
//                               ^^^^^ reference scip-ada . Multi_Unit . Utils/
//                                     ^^^^^^^^^ reference scip-ada . Multi_Unit . Utils/Factorial().
     Line : constant String := Utils.Strings.Repeat_Char ('-', 20);
//   ^^^^ definition local 3
//   kind Constant
//                   ^^^^^^ reference scip-ada gnat standard . Standard/String#
//                             ^^^^^ reference scip-ada . Multi_Unit . Utils/
//                                   ^^^^^^^ reference scip-ada . Multi_Unit . Utils/Strings/
//                                           ^^^^^^^^^^^ reference scip-ada . Multi_Unit . Utils/Strings/Repeat_Char().
  begin
     Ada.Text_IO.Put_Line (Line);
//   ^^^ reference scip-ada gnat ada_runtime . Ada/
//       ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
//               ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                         ^^^^ reference local 3
     Ada.Text_IO.Put_Line ("Sum:" & Integer'Image (Sum));
//   ^^^ reference scip-ada gnat ada_runtime . Ada/
//       ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
//               ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                                  ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
//                                                 ^^^ reference local 1
     Ada.Text_IO.Put_Line ("Fact:" & Positive'Image (Fact));
//   ^^^ reference scip-ada gnat ada_runtime . Ada/
//       ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
//               ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                                   ^^^^^^^^ reference scip-ada gnat standard . Standard/Positive#
//                                                   ^^^^ reference local 2
     Ada.Text_IO.Put_Line (Line);
//   ^^^ reference scip-ada gnat ada_runtime . Ada/
//       ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
//               ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                         ^^^^ reference local 3
  end Multi_Main;
//    ^^^^^^^^^^ reference scip-ada . Multi_Unit . Multi_Main().
  
