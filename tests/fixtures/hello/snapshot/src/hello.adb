  with Ada.Text_IO;
//     ^^^ reference scip-ada gnat ada_runtime . Ada/
//         ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
  
  --  Main entry point; prints a greeting message
  procedure Hello is
//          ^^^^^ definition scip-ada . Hello . Hello().
//          kind Function
//          documentation
//          > Main entry point; prints a greeting message
     Message : constant String := "Hello, World!";
//   ^^^^^^^ definition local 1
//   kind Constant
//                      ^^^^^^ reference scip-ada gnat standard . Standard/String#
  begin
     Ada.Text_IO.Put_Line (Message);
//   ^^^ reference scip-ada gnat ada_runtime . Ada/
//       ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
//               ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                         ^^^^^^^ reference local 1
  end Hello;
//    ^^^^^ reference scip-ada . Hello . Hello().
  
