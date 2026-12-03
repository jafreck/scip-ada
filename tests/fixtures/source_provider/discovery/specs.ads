package Deferred is
   task type Worker is
      entry Start;
   end Worker;
   protected Gate is
      procedure Open;
   private
      Ready : Boolean := False;
   end Gate;
end Deferred;
