  package Utils.Strings is
//        ^^^^^ reference scip-ada . Multi_Unit . Utils/
//              ^^^^^^^ definition scip-ada . Multi_Unit . Utils/Strings/
//              kind Namespace
     function Repeat_Char (C : Character; Count : Natural) return String;
//            ^^^^^^^^^^^ definition scip-ada . Multi_Unit . Utils/Strings/Repeat_Char().
//            kind Function
//                         ^ definition scip-ada . Multi_Unit . Utils/Strings/Repeat_Char().(C)
//                         kind Parameter
//                             ^^^^^^^^^ reference scip-ada gnat standard . Standard/Character#
//                                        ^^^^^ definition scip-ada . Multi_Unit . Utils/Strings/Repeat_Char().(Count)
//                                        kind Parameter
//                                                ^^^^^^^ reference scip-ada gnat standard . Standard/Natural#
//                                                                ^^^^^^ reference scip-ada gnat standard . Standard/String#
  end Utils.Strings;
//    ^^^^^ reference scip-ada . Multi_Unit . Utils/
//          ^^^^^^^ reference scip-ada . Multi_Unit . Utils/Strings/
  
