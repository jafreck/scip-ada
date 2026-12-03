  with Ada.Text_IO;
//     ^^^ reference scip-ada gnat ada_runtime . Ada/
//         ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
  
  package body Converters is
//             ^^^^^^^^^^ definition scip-ada . Overloads . Converters/
     function To_String (Value : Integer) return String is
//            ^^^^^^^^^ definition scip-ada . Overloads . Converters/To_String().
//                       ^^^^^ definition scip-ada . Overloads . Converters/To_String().(Value)
//                               ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
//                                               ^^^^^^ reference scip-ada gnat standard . Standard/String#
     begin
        return Integer'Image (Value);
//             ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
//                            ^^^^^ reference scip-ada . Overloads . Converters/To_String().(Value)
     end To_String;
//       ^^^^^^^^^ reference scip-ada . Overloads . Converters/To_String().
  
     function To_String (Value : Float) return String is
//            ^^^^^^^^^ definition scip-ada . Overloads . Converters/To_String(+1).
//                       ^^^^^ definition scip-ada . Overloads . Converters/To_String(+1).(Value)
//                               ^^^^^ reference scip-ada gnat standard . Standard/Float#
//                                             ^^^^^^ reference scip-ada gnat standard . Standard/String#
     begin
        return Float'Image (Value);
//             ^^^^^ reference scip-ada gnat standard . Standard/Float#
//                          ^^^^^ reference scip-ada . Overloads . Converters/To_String(+1).(Value)
     end To_String;
//       ^^^^^^^^^ reference scip-ada . Overloads . Converters/To_String(+1).
  
     function To_String (Value : Boolean) return String is
//            ^^^^^^^^^ definition scip-ada . Overloads . Converters/To_String(+2).
//                       ^^^^^ definition scip-ada . Overloads . Converters/To_String(+2).(Value)
//                               ^^^^^^^ reference scip-ada gnat standard . Standard/Boolean#
//                                               ^^^^^^ reference scip-ada gnat standard . Standard/String#
     begin
        return Boolean'Image (Value);
//             ^^^^^^^ reference scip-ada gnat standard . Standard/Boolean#
//                            ^^^^^ reference scip-ada . Overloads . Converters/To_String(+2).(Value)
     end To_String;
//       ^^^^^^^^^ reference scip-ada . Overloads . Converters/To_String(+2).
  
     procedure Print (Value : Integer) is
//             ^^^^^ definition scip-ada . Overloads . Converters/Print().
//                    ^^^^^ definition scip-ada . Overloads . Converters/Print().(Value)
//                            ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
     begin
        Ada.Text_IO.Put_Line ("Int: " & To_String (Value));
//      ^^^ reference scip-ada gnat ada_runtime . Ada/
//          ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
//                  ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                                      ^^^^^^^^^ reference scip-ada . Overloads . Converters/To_String().
//                                                 ^^^^^ reference scip-ada . Overloads . Converters/Print().(Value)
     end Print;
//       ^^^^^ reference scip-ada . Overloads . Converters/Print().
  
     procedure Print (Value : Float) is
//             ^^^^^ definition scip-ada . Overloads . Converters/Print(+1).
//                    ^^^^^ definition scip-ada . Overloads . Converters/Print(+1).(Value)
//                            ^^^^^ reference scip-ada gnat standard . Standard/Float#
     begin
        Ada.Text_IO.Put_Line ("Float: " & To_String (Value));
//      ^^^ reference scip-ada gnat ada_runtime . Ada/
//          ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
//                  ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                                        ^^^^^^^^^ reference scip-ada . Overloads . Converters/To_String(+1).
//                                                   ^^^^^ reference scip-ada . Overloads . Converters/Print(+1).(Value)
     end Print;
//       ^^^^^ reference scip-ada . Overloads . Converters/Print(+1).
  
     procedure Print (Value : String) is
//             ^^^^^ definition scip-ada . Overloads . Converters/Print(+2).
//                    ^^^^^ definition scip-ada . Overloads . Converters/Print(+2).(Value)
//                            ^^^^^^ reference scip-ada gnat standard . Standard/String#
     begin
        Ada.Text_IO.Put_Line ("String: " & Value);
//      ^^^ reference scip-ada gnat ada_runtime . Ada/
//          ^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/
//                  ^^^^^^^^ reference scip-ada gnat ada_runtime . Ada/Text_IO/Put_Line(+1).
//                                         ^^^^^ reference scip-ada . Overloads . Converters/Print(+2).(Value)
     end Print;
//       ^^^^^ reference scip-ada . Overloads . Converters/Print(+2).
  end Converters;
//    ^^^^^^^^^^ reference scip-ada . Overloads . Converters/
  
