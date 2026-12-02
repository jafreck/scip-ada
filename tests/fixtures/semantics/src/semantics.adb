package body Semantics is
   function "+" (Left, Right : Counter) return Counter is
     (Counter (Integer (Left) + Integer (Right)));
   function "-" (Value : Counter) return Counter is
     (Counter (-Integer (Value)));
   procedure Step (Value : in out Integer) is
   begin
      Value := Value + 1;
   end Step;
   procedure Reset (Value : out Integer) is
   begin
      Value := 0;
   end Reset;
   task body Worker is
   begin
      accept Start;
   end Worker;
   protected body Gate is
      entry Open when Ready is
      begin
         Ready := False;
      end Open;
   end Gate;
   procedure Separate_Step (Value : in out Integer) is separate;
end Semantics;
