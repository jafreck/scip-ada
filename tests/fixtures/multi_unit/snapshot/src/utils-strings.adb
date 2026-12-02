  package body Utils.Strings is
//             ^^^^^ reference scip-ada . Multi_Unit . Utils/
//                   ^^^^^^^ definition scip-ada . Multi_Unit . Utils/Strings/
     function Repeat_Char (C : Character; Count : Natural) return String is
//            ^^^^^^^^^^^ definition scip-ada . Multi_Unit . Utils/Strings/Repeat_Char().
//                         ^ definition scip-ada . Multi_Unit . Utils/Strings/Repeat_Char().(C)
//                             ^^^^^^^^^ reference scip-ada gnat standard . Standard/Character#
//                                        ^^^^^ definition scip-ada . Multi_Unit . Utils/Strings/Repeat_Char().(Count)
//                                                ^^^^^^^ reference scip-ada gnat standard . Standard/Natural#
//                                                                ^^^^^^ reference scip-ada gnat standard . Standard/String#
        Result : String (1 .. Count) := (others => C);
//      ^^^^^^ definition local 1
//      kind Variable
//               ^^^^^^ reference scip-ada gnat standard . Standard/String#
//                            ^^^^^ reference scip-ada . Multi_Unit . Utils/Strings/Repeat_Char().(Count)
//                                                 ^ reference scip-ada . Multi_Unit . Utils/Strings/Repeat_Char().(C)
     begin
        return Result;
//             ^^^^^^ reference local 1
     end Repeat_Char;
//       ^^^^^^^^^^^ reference scip-ada . Multi_Unit . Utils/Strings/Repeat_Char().
  end Utils.Strings;
//    ^^^^^ reference scip-ada . Multi_Unit . Utils/
//          ^^^^^^^ reference scip-ada . Multi_Unit . Utils/Strings/
  
