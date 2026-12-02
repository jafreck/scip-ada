package Semantics is
   type Counter is new Integer;
   function "+" (Left, Right : Counter) return Counter;
   function "-" (Value : Counter) return Counter;
   procedure Step (Value : in out Integer);
   procedure Reset (Value : out Integer);
   procedure Alias_Step (Value : in out Integer) renames Step;
   type Cell is record
      Value : Integer := 0;
   end record;
   type Vector is array (Positive range <>) of Integer;
   task type Worker is
      entry Start;
   end Worker;
   protected type Gate is
      entry Open;
   private
      Ready : Boolean := True;
   end Gate;
   procedure Separate_Step (Value : in out Integer);
end Semantics;
