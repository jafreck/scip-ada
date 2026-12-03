  package Utils is
//        ^^^^^ definition scip-ada . Multi_Unit . Utils/
//        kind Namespace
     function Add (X, Y : Integer) return Integer;
//            ^^^ definition scip-ada . Multi_Unit . Utils/Add().
//            kind Function
//                 ^ definition scip-ada . Multi_Unit . Utils/Add().(X)
//                 kind Parameter
//                    ^ definition scip-ada . Multi_Unit . Utils/Add().(Y)
//                    kind Parameter
//                        ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
//                                        ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
     function Factorial (N : Natural) return Positive;
//            ^^^^^^^^^ definition scip-ada . Multi_Unit . Utils/Factorial().
//            kind Function
//                       ^ definition scip-ada . Multi_Unit . Utils/Factorial().(N)
//                       kind Parameter
//                           ^^^^^^^ reference scip-ada gnat standard . Standard/Natural#
//                                           ^^^^^^^^ reference scip-ada gnat standard . Standard/Positive#
  end Utils;
//    ^^^^^ reference scip-ada . Multi_Unit . Utils/
  
