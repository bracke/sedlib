package body Sedlib.Event_Queues is
   use Sedlib.Diagnostics;

   function Event_Size (Event : Sedlib.Output.Output_Event) return Natural is
      Text_Size : constant Natural := Sedlib.Text.Length (Event.Text);
   begin
      if Event.Has_Terminator then
         if Text_Size = Natural'Last then
            return Natural'Last;
         else
            return Text_Size + 1;
         end if;
      else
         return Text_Size;
      end if;
   end Event_Size;

   function Can_Queue_Pending
     (Pending_Count : Natural;
      Pending_Bytes : Natural;
      Event         : Sedlib.Output.Output_Event;
      Limits        : Sedlib.Options.Execution_Limits) return Boolean
   is
   begin
      return
        Pending_Count < Limits.Pending_Append_Events
        and then
          Sedlib.Checked_Arithmetic.Can_Add
            (Pending_Bytes,
             Event_Size (Event),
             Limits.Pending_Append_Bytes);
   end Can_Queue_Pending;

   function Queue_Pending
     (Pending       : in out Event_Vectors.Vector;
      Pending_Bytes : in out Natural;
      Event         : Sedlib.Output.Output_Event;
      Limits        : Sedlib.Options.Execution_Limits;
      Diagnostics   : in out Sedlib.Diagnostics.Diagnostic_List)
      return Boolean
   is
      Bytes : constant Natural := Event_Size (Event);
      New_Pending_Bytes : Natural := Pending_Bytes;
   begin
      if not Can_Queue_Pending
        (Natural (Pending.Length), Pending_Bytes, Event, Limits)
      then
         if Natural (Pending.Length) >= Limits.Pending_Append_Events then
            Append
              (Diagnostics,
               Make
                 (Pending_Output_Limit_Exceeded,
                  Error,
                  Limit_Enforcement,
                  Limit   => Pending_Append_Event_Count,
                  Actual  => Natural (Pending.Length) + 1,
                  Allowed => Limits.Pending_Append_Events));
         else
            Append
              (Diagnostics,
               Make
                 (Pending_Output_Limit_Exceeded,
                  Error,
                  Limit_Enforcement,
                  Limit   => Pending_Append_Bytes,
                  Actual  => Pending_Bytes,
                  Allowed => Limits.Pending_Append_Bytes));
         end if;
         return False;
      end if;

      if not Sedlib.Checked_Arithmetic.Checked_Add
        (Pending_Bytes,
         Bytes,
         Limits.Pending_Append_Bytes,
         New_Pending_Bytes)
      then
         Append
           (Diagnostics,
            Make
              (Pending_Output_Limit_Exceeded,
               Error,
               Limit_Enforcement,
               Limit   => Pending_Append_Bytes,
               Actual  => Pending_Bytes,
               Allowed => Limits.Pending_Append_Bytes));
         return False;
      end if;

      Event_Vectors.Append (Pending, Event);
      Pending_Bytes := New_Pending_Bytes;
      return True;
   end Queue_Pending;
end Sedlib.Event_Queues;
