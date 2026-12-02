  --  Ada 2022 Types — types and contracts for Ada 2022 feature testing
  
  package Ada2022_Types is
//        ^^^^^^^^^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/
//        kind Namespace
  
     --  Basic record type for delta aggregates
     type Point is record
//        ^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Point#
//        kind Struct
//        documentation
//        > Basic record type for delta aggregates
        X : Integer := 0;
//      ^ definition scip-ada . Ada2022 . Ada2022_Types/Point#X.
//      kind Field
//          ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
        Y : Integer := 0;
//      ^ definition scip-ada . Ada2022 . Ada2022_Types/Point#Y.
//      kind Field
//          ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
     end record;
  
     --  Record with more fields for aggregate testing
     type Color is record
//        ^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Color#
//        kind Struct
//        documentation
//        > Record with more fields for aggregate testing
        R : Integer := 0;
//      ^ definition scip-ada . Ada2022 . Ada2022_Types/Color#R.
//      kind Field
//          ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
        G : Integer := 0;
//      ^ definition scip-ada . Ada2022 . Ada2022_Types/Color#G.
//      kind Field
//          ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
        B : Integer := 0;
//      ^ definition scip-ada . Ada2022 . Ada2022_Types/Color#B.
//      kind Field
//          ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
        A : Integer := 255;
//      ^ definition scip-ada . Ada2022 . Ada2022_Types/Color#A.
//      kind Field
//          ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
     end record;
  
     --  Array types for iterated component associations
     type Int_Array is array (Positive range <>) of Integer;
//        ^^^^^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Int_Array#
//        kind Type
//        documentation
//        > Array types for iterated component associations
//                            ^^^^^^^^ reference scip-ada gnat standard . Standard/Positive#
//                                                  ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
     type Fixed_Array is array (1 .. 5) of Integer;
//        ^^^^^^^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Fixed_Array#
//        kind Type
//                                         ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
     type Matrix is array (1 .. 3, 1 .. 3) of Integer;
//        ^^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Matrix#
//        kind Type
//                                            ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
  
     --  Type with Default_Initial_Condition (Ada 2022 contract aspect)
     type Positive_Int is private
//        ^^^^^^^^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Positive_Int#
//        kind Type
//        documentation
//        > Type with Default_Initial_Condition (Ada 2022 contract aspect)
       with Default_Initial_Condition => Is_Valid (Positive_Int);
//                                       ^^^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Is_Valid().
//                                                 ^^^^^^^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Positive_Int#
  
     function Is_Valid (Value : Positive_Int) return Boolean;
//            ^^^^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Is_Valid().
//            kind Function
//                      ^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Is_Valid().(Value)
//                      kind Parameter
//                              ^^^^^^^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Positive_Int#
//                                                   ^^^^^^^ reference scip-ada gnat standard . Standard/Boolean#
     function Make (V : Positive) return Positive_Int;
//            ^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Make().
//            kind Function
//                  ^ definition scip-ada . Ada2022 . Ada2022_Types/Make().(V)
//                  kind Parameter
//                      ^^^^^^^^ reference scip-ada gnat standard . Standard/Positive#
//                                       ^^^^^^^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Positive_Int#
     function Get (Value : Positive_Int) return Positive;
//            ^^^ definition scip-ada . Ada2022 . Ada2022_Types/Get().
//            kind Function
//                 ^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Get().(Value)
//                 kind Parameter
//                         ^^^^^^^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Positive_Int#
//                                              ^^^^^^^^ reference scip-ada gnat standard . Standard/Positive#
  
     --  Tagged type for class-wide / extension testing
     type Shape is tagged record
//        ^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Shape#
//        kind Class
//        documentation
//        > Tagged type for class-wide / extension testing
        Name : String (1 .. 10) := (others => ' ');
//      ^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Shape#Name.
//      kind Field
//             ^^^^^^ reference scip-ada gnat standard . Standard/String#
     end record;
  
     function Area (S : Shape) return Float;
//            ^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Area().
//            kind Function
//                  ^ definition scip-ada . Ada2022 . Ada2022_Types/Area().(S)
//                  kind Parameter
//                      ^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Shape#
//                                    ^^^^^ reference scip-ada gnat standard . Standard/Float#
  
     type Circle is new Shape with record
//        ^^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Circle#
//        kind Class
//        relationship scip-ada . Ada2022 . Ada2022_Types/Shape# type_definition
//                      ^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Shape#
        Radius : Float := 0.0;
//      ^^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Circle#Radius.
//      kind Field
//               ^^^^^ reference scip-ada gnat standard . Standard/Float#
     end record;
  
     overriding function Area (S : Circle) return Float;
//                       ^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Area(+1).
//                       kind Function
//                       relationship scip-ada . Ada2022 . Ada2022_Types/Area(). implementation
//                             ^ definition scip-ada . Ada2022 . Ada2022_Types/Area(+1).(S)
//                             kind Parameter
//                                 ^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/Circle#
//                                                ^^^^^ reference scip-ada gnat standard . Standard/Float#
  
     --  Enumeration for various tests
     type Direction is (North, South, East, West);
//        ^^^^^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Direction#
//        kind Enum
//        documentation
//        > Enumeration for various tests
//                      ^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Direction#North.
//                      kind EnumMember
//                             ^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Direction#South.
//                             kind EnumMember
//                                    ^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Direction#East.
//                                    kind EnumMember
//                                          ^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Direction#West.
//                                          kind EnumMember
  
     --  Access type
     type Int_Access is access all Integer;
//        ^^^^^^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Int_Access#
//        kind Type
//        documentation
//        > Access type
//                                 ^^^^^^^ reference scip-ada gnat standard . Standard/Integer#
  
  private
     type Positive_Int is record
//        ^^^^^^^^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Positive_Int#
//        kind Type
//        documentation
//        > Type with Default_Initial_Condition (Ada 2022 contract aspect)
        Value : Positive := 1;
//      ^^^^^ definition scip-ada . Ada2022 . Ada2022_Types/Positive_Int#Value.
//      kind Field
//              ^^^^^^^^ reference scip-ada gnat standard . Standard/Positive#
     end record;
  
  end Ada2022_Types;
//    ^^^^^^^^^^^^^ reference scip-ada . Ada2022 . Ada2022_Types/
  
