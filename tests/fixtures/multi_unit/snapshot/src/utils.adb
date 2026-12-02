  package body Utils is
//             ^^^^^ definition scip-ada . Multi_Unit . Utils/
     function Add (X, Y : Integer) return Integer is
//            ^^^ definition scip-ada . Multi_Unit . Utils/Add().
//                 ^ definition scip-ada . Multi_Unit . Utils/Add().(X)
//                    ^ definition scip-ada . Multi_Unit . Utils/Add().(Y)
//                        ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
//                                        ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
     begin
        return X + Y;
//             ^ reference scip-ada . Multi_Unit . Utils/Add().(X)
//                 ^ reference scip-ada . Multi_Unit . Utils/Add().(Y)
     end Add;
//       ^^^ reference scip-ada . Multi_Unit . Utils/Add().
  
     function Factorial (N : Natural) return Positive is
//            ^^^^^^^^^ definition scip-ada . Multi_Unit . Utils/Factorial().
//                       ^ definition scip-ada . Multi_Unit . Utils/Factorial().(N)
//                           ^^^^^^^ reference scip-ada gnat standard . Standard/Natural#
//                                           ^^^^^^^^ reference scip-ada gnat standard . Standard/Positive#
     begin
        if N <= 1 then
//         ^ reference scip-ada . Multi_Unit . Utils/Factorial().(N)
           return 1;
        else
           return N * Factorial (N - 1);
//                ^ reference scip-ada . Multi_Unit . Utils/Factorial().(N)
//                    ^^^^^^^^^ reference scip-ada . Multi_Unit . Utils/Factorial().
//                               ^ reference scip-ada . Multi_Unit . Utils/Factorial().(N)
        end if;
     end Factorial;
//       ^^^^^^^^^ reference scip-ada . Multi_Unit . Utils/Factorial().
  end Utils;
//    ^^^^^ reference scip-ada . Multi_Unit . Utils/
  
