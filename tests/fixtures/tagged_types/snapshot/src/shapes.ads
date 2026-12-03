  --  Geometric shape hierarchy for 2D figures
  package Shapes is
//        ^^^^^^ definition scip-ada . Tagged_Types . Shapes/
//        kind Namespace
//        documentation
//        > Geometric shape hierarchy for 2D figures
     --  Drawable interface for rendering capability
     type Drawable is interface;
//        ^^^^^^^^ definition scip-ada . Tagged_Types . Shapes/Drawable#
//        kind Interface
//        documentation
//        > Drawable interface for rendering capability
  
     --  Draw the object
     procedure Draw (D : Drawable) is abstract;
//             ^^^^ definition scip-ada . Tagged_Types . Shapes/Draw().
//             kind Function
//             documentation
//             > Draw the object
//                   ^ definition scip-ada . Tagged_Types . Shapes/Draw().(D)
//                   kind Parameter
//                       ^^^^^^^^ reference scip-ada . Tagged_Types . Shapes/Drawable#
  
     --  Base abstract shape with position
     type Shape is abstract tagged record
//        ^^^^^ definition scip-ada . Tagged_Types . Shapes/Shape#
//        kind Class
//        documentation
//        > Base abstract shape with position
        X : Float := 0.0;
//      ^ definition scip-ada . Tagged_Types . Shapes/Shape#X.
//      kind Field
//          ^^^^^ reference scip-ada gnat standard . Standard/Float#
        Y : Float := 0.0;
//      ^ definition scip-ada . Tagged_Types . Shapes/Shape#Y.
//      kind Field
//          ^^^^^ reference scip-ada gnat standard . Standard/Float#
     end record;
  
     --  Compute the area of the shape
     function Area (S : Shape) return Float is abstract;
//            ^^^^ definition scip-ada . Tagged_Types . Shapes/Area().
//            kind Function
//            documentation
//            > Compute the area of the shape
//                  ^ definition scip-ada . Tagged_Types . Shapes/Area().(S)
//                  kind Parameter
//                      ^^^^^ reference scip-ada . Tagged_Types . Shapes/Shape#
//                                    ^^^^^ reference scip-ada gnat standard . Standard/Float#
     --  Move the shape by the given delta
     procedure Move (S : in out Shape; DX, DY : Float);
//             ^^^^ definition scip-ada . Tagged_Types . Shapes/Move().
//             kind Function
//             documentation
//             > Move the shape by the given delta
//                   ^ definition scip-ada . Tagged_Types . Shapes/Move().(S)
//                   kind Parameter
//                              ^^^^^ reference scip-ada . Tagged_Types . Shapes/Shape#
//                                     ^^ definition scip-ada . Tagged_Types . Shapes/Move().(DX)
//                                     kind Parameter
//                                         ^^ definition scip-ada . Tagged_Types . Shapes/Move().(DY)
//                                         kind Parameter
//                                              ^^^^^ reference scip-ada gnat standard . Standard/Float#
  
     --  A pointer to any shape
     type Shape_Access is access all Shape'Class;
//        ^^^^^^^^^^^^ definition scip-ada . Tagged_Types . Shapes/Shape_Access#
//        kind Type
//        documentation
//        > A pointer to any shape
//                                   ^^^^^ reference scip-ada . Tagged_Types . Shapes/Shape#
  
     --  A circle with a radius
     type Circle is new Shape and Drawable with record
//        ^^^^^^ definition scip-ada . Tagged_Types . Shapes/Circle#
//        kind Class
//        documentation
//        > A circle with a radius
//        relationship scip-ada . Tagged_Types . Shapes/Drawable# type_definition
//        relationship scip-ada . Tagged_Types . Shapes/Shape# type_definition
//                      ^^^^^ reference scip-ada . Tagged_Types . Shapes/Shape#
//                                ^^^^^^^^ reference scip-ada . Tagged_Types . Shapes/Drawable#
        Radius : Float := 1.0;
//      ^^^^^^ definition scip-ada . Tagged_Types . Shapes/Circle#Radius.
//      kind Field
//               ^^^^^ reference scip-ada gnat standard . Standard/Float#
     end record;
  
     overriding function Area (S : Circle) return Float;
//                       ^^^^ definition scip-ada . Tagged_Types . Shapes/Area(+1).
//                       kind Function
//                       relationship scip-ada . Tagged_Types . Shapes/Area(). implementation
//                             ^ definition scip-ada . Tagged_Types . Shapes/Area(+1).(S)
//                             kind Parameter
//                                 ^^^^^^ reference scip-ada . Tagged_Types . Shapes/Circle#
//                                                ^^^^^ reference scip-ada gnat standard . Standard/Float#
     overriding procedure Draw (S : Circle);
//                        ^^^^ definition scip-ada . Tagged_Types . Shapes/Draw(+1).
//                        kind Function
//                        relationship scip-ada . Tagged_Types . Shapes/Draw(). implementation
//                              ^ definition scip-ada . Tagged_Types . Shapes/Draw(+1).(S)
//                              kind Parameter
//                                  ^^^^^^ reference scip-ada . Tagged_Types . Shapes/Circle#
  
     type Rectangle is new Shape with record
//        ^^^^^^^^^ definition scip-ada . Tagged_Types . Shapes/Rectangle#
//        kind Class
//        relationship scip-ada . Tagged_Types . Shapes/Shape# type_definition
//                         ^^^^^ reference scip-ada . Tagged_Types . Shapes/Shape#
        Width  : Float := 1.0;
//      ^^^^^ definition scip-ada . Tagged_Types . Shapes/Rectangle#Width.
//      kind Field
//               ^^^^^ reference scip-ada gnat standard . Standard/Float#
        Height : Float := 1.0;
//      ^^^^^^ definition scip-ada . Tagged_Types . Shapes/Rectangle#Height.
//      kind Field
//               ^^^^^ reference scip-ada gnat standard . Standard/Float#
     end record;
  
     overriding function Area (S : Rectangle) return Float;
//                       ^^^^ definition scip-ada . Tagged_Types . Shapes/Area(+2).
//                       kind Function
//                       relationship scip-ada . Tagged_Types . Shapes/Area(). implementation
//                             ^ definition scip-ada . Tagged_Types . Shapes/Area(+2).(S)
//                             kind Parameter
//                                 ^^^^^^^^^ reference scip-ada . Tagged_Types . Shapes/Rectangle#
//                                                   ^^^^^ reference scip-ada gnat standard . Standard/Float#
  end Shapes;
//    ^^^^^^ reference scip-ada . Tagged_Types . Shapes/
  
