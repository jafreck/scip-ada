  --  Type conversion and printing utilities
  package Converters is
//        ^^^^^^^^^^ definition scip-ada . Overloads . Converters/
//        kind Namespace
//        documentation
//        > Type conversion and printing utilities
     --  Convert an integer to its string representation
     function To_String (Value : Integer) return String;
//            ^^^^^^^^^ definition scip-ada . Overloads . Converters/To_String().
//            kind Function
//            documentation
//            > Convert an integer to its string representation
//                       ^^^^^ definition scip-ada . Overloads . Converters/To_String().(Value)
//                       kind Parameter
//                               ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
//                                               ^^^^^^ reference scip-ada gnat standard . Standard/String#
     --  Convert a float to its string representation
     function To_String (Value : Float) return String;
//            ^^^^^^^^^ definition scip-ada . Overloads . Converters/To_String(+1).
//            kind Function
//            documentation
//            > Convert a float to its string representation
//                       ^^^^^ definition scip-ada . Overloads . Converters/To_String(+1).(Value)
//                       kind Parameter
//                               ^^^^^ reference scip-ada gnat standard . Standard/Float#
//                                             ^^^^^^ reference scip-ada gnat standard . Standard/String#
     --  Convert a boolean to its string representation
     function To_String (Value : Boolean) return String;
//            ^^^^^^^^^ definition scip-ada . Overloads . Converters/To_String(+2).
//            kind Function
//            documentation
//            > Convert a boolean to its string representation
//                       ^^^^^ definition scip-ada . Overloads . Converters/To_String(+2).(Value)
//                       kind Parameter
//                               ^^^^^^^ reference scip-ada gnat standard . Standard/Boolean#
//                                               ^^^^^^ reference scip-ada gnat standard . Standard/String#
  
     --  Print an integer value to standard output
     procedure Print (Value : Integer);
//             ^^^^^ definition scip-ada . Overloads . Converters/Print().
//             kind Function
//             documentation
//             > Print an integer value to standard output
//                    ^^^^^ definition scip-ada . Overloads . Converters/Print().(Value)
//                    kind Parameter
//                            ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
     --  Print a float value to standard output
     procedure Print (Value : Float);
//             ^^^^^ definition scip-ada . Overloads . Converters/Print(+1).
//             kind Function
//             documentation
//             > Print a float value to standard output
//                    ^^^^^ definition scip-ada . Overloads . Converters/Print(+1).(Value)
//                    kind Parameter
//                            ^^^^^ reference scip-ada gnat standard . Standard/Float#
     --  Print a string value to standard output
     procedure Print (Value : String);
//             ^^^^^ definition scip-ada . Overloads . Converters/Print(+2).
//             kind Function
//             documentation
//             > Print a string value to standard output
//                    ^^^^^ definition scip-ada . Overloads . Converters/Print(+2).(Value)
//                    kind Parameter
//                            ^^^^^^ reference scip-ada gnat standard . Standard/String#
  end Converters;
//    ^^^^^^^^^^ reference scip-ada . Overloads . Converters/
  
