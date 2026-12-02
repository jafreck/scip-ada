package body Callback_Cases is
   function Find (Value : access constant Item) return Boolean;
   function Find (Value : access constant Item) return Boolean is
     (Value /= null);
   function Find (Value : Item) return Boolean is (True);
   procedure Visit (Value : Item; Predicate : access function (E : Item) return Boolean) is
   begin
      if Find (Value) then
         if Predicate (E => Value) then
            null;
         end if;
      end if;
   end Visit;
end Callback_Cases;
