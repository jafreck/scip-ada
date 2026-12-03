procedure Padding is null;
package body Deferred is
   task body Worker is
   begin
      accept Start;
   end Worker;
   protected body Gate is
      procedure Open is
      begin
         Ready := True;
      end Open;
   end Gate;
end Deferred;
