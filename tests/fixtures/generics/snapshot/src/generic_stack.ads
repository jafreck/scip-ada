  generic
     type Element_Type is private;
//        ^^^^^^^^^^^^ definition scip-ada . Generics . Generic_Stack/[Element_Type]
//        kind TypeParameter
     Max_Size : Positive;
//   ^^^^^^^^ definition scip-ada . Generics . Generic_Stack/Max_Size.
//   kind Constant
//              ^^^^^^^^ reference scip-ada gnat standard . Standard/Positive#
  package Generic_Stack is
//        ^^^^^^^^^^^^^ definition scip-ada . Generics . Generic_Stack/
//        kind Namespace
     type Stack is private;
//        ^^^^^ definition scip-ada . Generics . Generic_Stack/Stack#
//        kind Type
  
     procedure Push (S : in out Stack; Item : Element_Type);
//             ^^^^ definition scip-ada . Generics . Generic_Stack/Push().
//             kind Function
//                   ^ definition scip-ada . Generics . Generic_Stack/Push().(S)
//                   kind Parameter
//                              ^^^^^ reference scip-ada . Generics . Generic_Stack/Stack#
//                                     ^^^^ definition scip-ada . Generics . Generic_Stack/Push().(Item)
//                                     kind Parameter
//                                            ^^^^^^^^^^^^ reference scip-ada . Generics . Generic_Stack/[Element_Type]
     procedure Pop (S : in out Stack; Item : out Element_Type);
//             ^^^ definition scip-ada . Generics . Generic_Stack/Pop().
//             kind Function
//                  ^ definition scip-ada . Generics . Generic_Stack/Pop().(S)
//                  kind Parameter
//                             ^^^^^ reference scip-ada . Generics . Generic_Stack/Stack#
//                                    ^^^^ definition scip-ada . Generics . Generic_Stack/Pop().(Item)
//                                    kind Parameter
//                                               ^^^^^^^^^^^^ reference scip-ada . Generics . Generic_Stack/[Element_Type]
     function Is_Empty (S : Stack) return Boolean;
//            ^^^^^^^^ definition scip-ada . Generics . Generic_Stack/Is_Empty().
//            kind Function
//                      ^ definition scip-ada . Generics . Generic_Stack/Is_Empty().(S)
//                      kind Parameter
//                          ^^^^^ reference scip-ada . Generics . Generic_Stack/Stack#
//                                        ^^^^^^^ reference scip-ada gnat standard . Standard/Boolean#
     function Size (S : Stack) return Natural;
//            ^^^^ definition scip-ada . Generics . Generic_Stack/Size().
//            kind Function
//                  ^ definition scip-ada . Generics . Generic_Stack/Size().(S)
//                  kind Parameter
//                      ^^^^^ reference scip-ada . Generics . Generic_Stack/Stack#
//                                    ^^^^^^^ reference scip-ada gnat standard . Standard/Natural#
  
  private
     type Element_Array is array (1 .. Max_Size) of Element_Type;
//        ^^^^^^^^^^^^^ definition scip-ada . Generics . Generic_Stack/Element_Array#
//        kind Type
//                                     ^^^^^^^^ reference scip-ada . Generics . Generic_Stack/Max_Size.
//                                                  ^^^^^^^^^^^^ reference scip-ada . Generics . Generic_Stack/[Element_Type]
  
     type Stack is record
//        ^^^^^ definition scip-ada . Generics . Generic_Stack/Stack#
//        kind Type
        Data : Element_Array;
//      ^^^^ definition scip-ada . Generics . Generic_Stack/Stack#Data.
//      kind Field
//             ^^^^^^^^^^^^^ reference scip-ada . Generics . Generic_Stack/Element_Array#
        Top  : Natural := 0;
//      ^^^ definition scip-ada . Generics . Generic_Stack/Stack#Top.
//      kind Field
//             ^^^^^^^ reference scip-ada gnat standard . Standard/Natural#
     end record;
  end Generic_Stack;
//    ^^^^^^^^^^^^^ reference scip-ada . Generics . Generic_Stack/
  
