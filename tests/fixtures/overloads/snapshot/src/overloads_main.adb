  with Converters;
//     ^^^^^^^^^^ reference scip-ada . Overloads . Converters/
  
  procedure Overloads_Main is
//          ^^^^^^^^^^^^^^ definition scip-ada . Overloads . Overloads_Main().
//          kind Function
  begin
     Converters.Print (42);
//   ^^^^^^^^^^ reference scip-ada . Overloads . Converters/
//              ^^^^^ reference scip-ada . Overloads . Converters/Print().
     Converters.Print (3.14);
//   ^^^^^^^^^^ reference scip-ada . Overloads . Converters/
//              ^^^^^ reference scip-ada . Overloads . Converters/Print(+1).
     Converters.Print ("hello");
//   ^^^^^^^^^^ reference scip-ada . Overloads . Converters/
//              ^^^^^ reference scip-ada . Overloads . Converters/Print(+2).
  
     declare
        S1 : constant String := Converters.To_String (100);
//      ^^ definition local 1
//      kind Constant
//                    ^^^^^^ reference scip-ada gnat standard . Standard/String#
//                              ^^^^^^^^^^ reference scip-ada . Overloads . Converters/
//                                         ^^^^^^^^^ reference scip-ada . Overloads . Converters/To_String().
        S2 : constant String := Converters.To_String (2.718);
//      ^^ definition local 2
//      kind Constant
//                    ^^^^^^ reference scip-ada gnat standard . Standard/String#
//                              ^^^^^^^^^^ reference scip-ada . Overloads . Converters/
//                                         ^^^^^^^^^ reference scip-ada . Overloads . Converters/To_String(+1).
        S3 : constant String := Converters.To_String (True);
//      ^^ definition local 3
//      kind Constant
//                    ^^^^^^ reference scip-ada gnat standard . Standard/String#
//                              ^^^^^^^^^^ reference scip-ada . Overloads . Converters/
//                                         ^^^^^^^^^ reference scip-ada . Overloads . Converters/To_String(+2).
//                                                    ^^^^ reference scip-ada gnat standard . Standard/Boolean#True.
     begin
        Converters.Print (S1);
//      ^^^^^^^^^^ reference scip-ada . Overloads . Converters/
//                 ^^^^^ reference scip-ada . Overloads . Converters/Print(+2).
//                        ^^ reference local 1
        Converters.Print (S2);
//      ^^^^^^^^^^ reference scip-ada . Overloads . Converters/
//                 ^^^^^ reference scip-ada . Overloads . Converters/Print(+2).
//                        ^^ reference local 2
        Converters.Print (S3);
//      ^^^^^^^^^^ reference scip-ada . Overloads . Converters/
//                 ^^^^^ reference scip-ada . Overloads . Converters/Print(+2).
//                        ^^ reference local 3
     end;
  end Overloads_Main;
//    ^^^^^^^^^^^^^^ reference scip-ada . Overloads . Overloads_Main().
  
