package body Unresolved is
   task body Missing_Worker is
   begin
      null;
   end Missing_Worker;
   protected body Missing_Gate is
      procedure Open is
      begin
         null;
      end Open;
   end Missing_Gate;
end Unresolved;
