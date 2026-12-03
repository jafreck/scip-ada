  with Ada.Text_IO;
//     ^^^ reference scip-ada gnat ada_runtime . Ada/
//         ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
  with Generic_Stack;
//     ^^^^^^^^^^^^^ reference scip-ada . Generics . Generic_Stack/
  
  procedure Generics_Main is
//          ^^^^^^^^^^^^^ definition scip-ada . Generics . Generics_Main().
//          kind Function
     package Int_Stack is new Generic_Stack
//           ^^^^^^^^^ definition local 1
//           kind Namespace
//                            ^^^^^^^^^^^^^ reference scip-ada . Generics . Generic_Stack/
       (Element_Type => Integer,
//      ^^^^^^^^^^^^ reference scip-ada . Generics . Generic_Stack/[Element_Type]
//                      ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
        Max_Size     => 10);
//      ^^^^^^^^ reference scip-ada . Generics . Generic_Stack/Max_Size.
  
     package Char_Stack is new Generic_Stack
//           ^^^^^^^^^^ definition local 2
//           kind Namespace
//                             ^^^^^^^^^^^^^ reference scip-ada . Generics . Generic_Stack/
       (Element_Type => Character,
//      ^^^^^^^^^^^^ reference scip-ada . Generics . Generic_Stack/[Element_Type]
//                      ^^^^^^^^^ reference scip-ada gnat standard . Standard/Character#
        Max_Size     => 5);
//      ^^^^^^^^ reference scip-ada . Generics . Generic_Stack/Max_Size.
  
     S : Int_Stack.Stack;
//   ^ definition local 3
//   kind Variable
//       ^^^^^^^^^ reference local 1
//                 ^^^^^ reference scip-ada . Generics . Generic_Stack/Stack#
     C : Char_Stack.Stack;
//   ^ definition local 4
//   kind Variable
//       ^^^^^^^^^^ reference local 2
//                  ^^^^^ reference scip-ada . Generics . Generic_Stack/Stack#
  begin
     Int_Stack.Push (S, 42);
//   ^^^^^^^^^ reference local 1
//             ^^^^ reference scip-ada . Generics . Generic_Stack/Push().
//                   ^ reference local 3
     Int_Stack.Push (S, 99);
//   ^^^^^^^^^ reference local 1
//             ^^^^ reference scip-ada . Generics . Generic_Stack/Push().
//                   ^ reference local 3
  
     Char_Stack.Push (C, 'A');
//   ^^^^^^^^^^ reference local 2
//              ^^^^ reference scip-ada . Generics . Generic_Stack/Push().
//                    ^ reference local 4
  
     Ada.Text_IO.Put_Line ("Int stack size:" & Natural'Image (Int_Stack.Size (S)));
//   ^^^ reference scip-ada gnat ada_runtime . Ada/
//       ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
//               ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                                             ^^^^^^^ reference scip-ada gnat standard . Standard/Natural#
//                                                            ^^^^^^^^^ reference local 1
//                                                                      ^^^^ reference scip-ada . Generics . Generic_Stack/Size().
//                                                                            ^ reference local 3
     Ada.Text_IO.Put_Line ("Char stack empty: " & Boolean'Image (Char_Stack.Is_Empty (C)));
//   ^^^ reference scip-ada gnat ada_runtime . Ada/
//       ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
//               ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                                                ^^^^^^^ reference scip-ada gnat standard . Standard/Boolean#
//                                                               ^^^^^^^^^^ reference local 2
//                                                                          ^^^^^^^^ reference scip-ada . Generics . Generic_Stack/Is_Empty().
//                                                                                    ^ reference local 4
  
     declare
        Val : Integer;
//      ^^^ definition local 5
//      kind Variable
//            ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
     begin
        Int_Stack.Pop (S, Val);
//      ^^^^^^^^^ reference local 1
//                ^^^ reference scip-ada . Generics . Generic_Stack/Pop().
//                     ^ reference local 3
//                        ^^^ reference local 5
        Ada.Text_IO.Put_Line ("Popped:" & Integer'Image (Val));
//      ^^^ reference scip-ada gnat ada_runtime . Ada/
//          ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
//                  ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                                        ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
//                                                       ^^^ reference local 5
     end;
  end Generics_Main;
//    ^^^^^^^^^^^^^ reference scip-ada . Generics . Generics_Main().
  
