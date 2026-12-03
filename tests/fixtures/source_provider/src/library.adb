package Café is
   Value : Integer := 41;
   function Adjust (X : Integer) return Integer;
end Café;
package body Café is
   function Adjust (X : Integer) return Integer is separate;
end Café;
package Café . Étage is
   function Read_Value return Integer;
end Café.Étage;
package body Café . Étage is
   function Read_Value return Integer is (Café.Adjust (Café.Value));
end Café.Étage;
separate (Café)
function Adjust (X : Integer) return Integer is
begin
   return X + 1;
end Adjust;
generic
   type Item is private;
package Café . Boîte is
   Value : Item;
end Café.Boîte;
