package Roots is
end Roots;
generic
   type Item is private;
package Roots . Box is
   Value : Item;
end Roots.Box;
generic
   type Item is private;
procedure Roots . Apply (Value : in out Item);
with Roots.Box; package Instance is new Roots.Box (Integer);
with Roots.Apply; procedure Apply is new Roots.Apply (Integer);
with Instance; package Alias renames Instance;
with Roots.Box; generic package Box_Alias renames Roots.Box;
with Roots.Apply; generic procedure Apply_Alias renames Roots.Apply;
procedure Run;
procedure Run is
begin
   null;
end Run;
with Run; procedure Shortcut renames Run;
procedure Nothing is null;
function Value return Integer is (1);
