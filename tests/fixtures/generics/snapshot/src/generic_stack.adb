  package body Generic_Stack is
//             ^^^^^^^^^^^^^ definition scip-ada . Generics . Generic_Stack/
     procedure Push (S : in out Stack; Item : Element_Type) is
//             ^^^^ definition scip-ada . Generics . Generic_Stack/Push().
//                   ^ definition scip-ada . Generics . Generic_Stack/Push().(S)
//                              ^^^^^ reference scip-ada . Generics . Generic_Stack/Stack#
//                                     ^^^^ definition scip-ada . Generics . Generic_Stack/Push().(Item)
//                                            ^^^^^^^^^^^^ reference scip-ada . Generics . Generic_Stack/[Element_Type]
     begin
        if S.Top < Max_Size then
//         ^ reference scip-ada . Generics . Generic_Stack/Push().(S)
//           ^^^ reference scip-ada . Generics . Generic_Stack/Stack#Top.
//                 ^^^^^^^^ reference scip-ada . Generics . Generic_Stack/Max_Size.
           S.Top := S.Top + 1;
//         ^ reference scip-ada . Generics . Generic_Stack/Push().(S)
//           ^^^ reference scip-ada . Generics . Generic_Stack/Stack#Top.
//                  ^ reference scip-ada . Generics . Generic_Stack/Push().(S)
//                    ^^^ reference scip-ada . Generics . Generic_Stack/Stack#Top.
           S.Data (S.Top) := Item;
//         ^ reference scip-ada . Generics . Generic_Stack/Push().(S)
//           ^^^^ reference scip-ada . Generics . Generic_Stack/Stack#Data.
//                 ^ reference scip-ada . Generics . Generic_Stack/Push().(S)
//                   ^^^ reference scip-ada . Generics . Generic_Stack/Stack#Top.
//                           ^^^^ reference scip-ada . Generics . Generic_Stack/Push().(Item)
        end if;
     end Push;
//       ^^^^ reference scip-ada . Generics . Generic_Stack/Push().
  
     procedure Pop (S : in out Stack; Item : out Element_Type) is
//             ^^^ definition scip-ada . Generics . Generic_Stack/Pop().
//                  ^ definition scip-ada . Generics . Generic_Stack/Pop().(S)
//                             ^^^^^ reference scip-ada . Generics . Generic_Stack/Stack#
//                                    ^^^^ definition scip-ada . Generics . Generic_Stack/Pop().(Item)
//                                               ^^^^^^^^^^^^ reference scip-ada . Generics . Generic_Stack/[Element_Type]
     begin
        Item := S.Data (S.Top);
//      ^^^^ reference scip-ada . Generics . Generic_Stack/Pop().(Item)
//              ^ reference scip-ada . Generics . Generic_Stack/Pop().(S)
//                ^^^^ reference scip-ada . Generics . Generic_Stack/Stack#Data.
//                      ^ reference scip-ada . Generics . Generic_Stack/Pop().(S)
//                        ^^^ reference scip-ada . Generics . Generic_Stack/Stack#Top.
        S.Top := S.Top - 1;
//      ^ reference scip-ada . Generics . Generic_Stack/Pop().(S)
//        ^^^ reference scip-ada . Generics . Generic_Stack/Stack#Top.
//               ^ reference scip-ada . Generics . Generic_Stack/Pop().(S)
//                 ^^^ reference scip-ada . Generics . Generic_Stack/Stack#Top.
     end Pop;
//       ^^^ reference scip-ada . Generics . Generic_Stack/Pop().
  
     function Is_Empty (S : Stack) return Boolean is
//            ^^^^^^^^ definition scip-ada . Generics . Generic_Stack/Is_Empty().
//                      ^ definition scip-ada . Generics . Generic_Stack/Is_Empty().(S)
//                          ^^^^^ reference scip-ada . Generics . Generic_Stack/Stack#
//                                        ^^^^^^^ reference scip-ada gnat standard . Standard/Boolean#
     begin
        return S.Top = 0;
//             ^ reference scip-ada . Generics . Generic_Stack/Is_Empty().(S)
//               ^^^ reference scip-ada . Generics . Generic_Stack/Stack#Top.
     end Is_Empty;
//       ^^^^^^^^ reference scip-ada . Generics . Generic_Stack/Is_Empty().
  
     function Size (S : Stack) return Natural is
//            ^^^^ definition scip-ada . Generics . Generic_Stack/Size().
//                  ^ definition scip-ada . Generics . Generic_Stack/Size().(S)
//                      ^^^^^ reference scip-ada . Generics . Generic_Stack/Stack#
//                                    ^^^^^^^ reference scip-ada gnat standard . Standard/Natural#
     begin
        return S.Top;
//             ^ reference scip-ada . Generics . Generic_Stack/Size().(S)
//               ^^^ reference scip-ada . Generics . Generic_Stack/Stack#Top.
     end Size;
//       ^^^^ reference scip-ada . Generics . Generic_Stack/Size().
  end Generic_Stack;
//    ^^^^^^^^^^^^^ reference scip-ada . Generics . Generic_Stack/
  
