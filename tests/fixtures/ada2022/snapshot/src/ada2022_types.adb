  package body Ada2022_Types is
//             ^^^^^^^^^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/
  
     function Is_Valid (Value : Positive_Int) return Boolean is
//            ^^^^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Is_Valid().
//                      ^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Is_Valid().(Value)
//                              ^^^^^^^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Positive_Int#
//                                                   ^^^^^^^ reference scip-ada gnat standard . Standard/Boolean#
     begin
        return Value.Value > 0;
//             ^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Is_Valid().(Value)
//                   ^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Positive_Int#Value.
     end Is_Valid;
//       ^^^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Is_Valid().
  
     function Make (V : Positive) return Positive_Int is
//            ^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Make().
//                  ^ definition scip-ada . Ada2022 . Ada2022_Types/Make().(V)
//                      ^^^^^^^^ reference scip-ada gnat standard . Standard/Positive#
//                                       ^^^^^^^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Positive_Int#
     begin
        return (Value => V);
//              ^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Positive_Int#Value.
//                       ^ reference scip-ada . Ada2022 . Ada2022_Types/Make().(V)
     end Make;
//       ^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Make().
  
     function Get (Value : Positive_Int) return Positive is
//            ^^^ definition scip-ada . Ada2022 . Ada2022_Types/Get().
//                 ^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Get().(Value)
//                         ^^^^^^^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Positive_Int#
//                                              ^^^^^^^^ reference scip-ada gnat standard . Standard/Positive#
     begin
        return Value.Value;
//             ^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Get().(Value)
//                   ^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Positive_Int#Value.
     end Get;
//       ^^^ reference scip-ada . Ada2022 . Ada2022_Types/Get().
  
     function Area (S : Shape) return Float is
//            ^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Area().
//                  ^ definition scip-ada . Ada2022 . Ada2022_Types/Area().(S)
//                      ^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Shape#
//                                    ^^^^^ reference scip-ada gnat standard . Standard/Float#
        pragma Unreferenced (S);
//                           ^ reference scip-ada . Ada2022 . Ada2022_Types/Area().(S)
     begin
        return 0.0;
     end Area;
//       ^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Area().
  
     function Area (S : Circle) return Float is
//            ^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Area(+1).
//                  ^ definition scip-ada . Ada2022 . Ada2022_Types/Area(+1).(S)
//                      ^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Circle#
//                                     ^^^^^ reference scip-ada gnat standard . Standard/Float#
     begin
        return 3.14159 * S.Radius * S.Radius;
//                       ^ reference scip-ada . Ada2022 . Ada2022_Types/Area(+1).(S)
//                         ^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Circle#Radius.
//                                  ^ reference scip-ada . Ada2022 . Ada2022_Types/Area(+1).(S)
//                                    ^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Circle#Radius.
     end Area;
//       ^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Area(+1).
  
  end Ada2022_Types;
//    ^^^^^^^^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/
  
