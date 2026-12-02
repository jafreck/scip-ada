generic
   type Item is private;
package Callback_Cases is
   function Find (Value : Item) return Boolean;
   procedure Visit (Value : Item; Predicate : access function (E : Item) return Boolean);
end Callback_Cases;
