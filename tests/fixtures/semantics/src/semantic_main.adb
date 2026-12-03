with Semantics; use Semantics;
procedure Semantic_Main is
   A, B : Integer := 0;
   R : Cell;
   Items : Vector (1 .. 2) := (others => 0);
   Index : Positive := 1;
   C : Counter := 1;
   W : Worker;
   G : Gate;
   procedure Nested is
      A : Integer := 1;
   begin
      A := A + 1;
   end Nested;
begin
   A := B;
   R.Value := A;
   Items (Index) := B;
   Reset (A);
   Step (B);
   Alias_Step (A);
   Separate_Step (B);
   C := C + C;
   C := -C;
   C := "+" (C, C);
   Nested;
   W.Start;
   G.Open;
   declare
      A : Integer := 2;
   begin
      A := A + 1;
   end;
   declare
      A : Integer := 3;
   begin
      A := A + 1;
   end;
   for A in 1 .. 2 loop
      B := A;
   end loop;
   Reset (Value => A);
   Step (Value => Items (Index));
end Semantic_Main;
