with Ada.Containers.Indefinite_Vectors;
with Sedlib.Checked_Arithmetic;
with Sedlib.Diagnostics;
with Sedlib.Options;
with Sedlib.Output;
with Sedlib.Text;

private package Sedlib.Event_Queues is
   use type Sedlib.Output.Output_Event;

   package Event_Vectors is new Ada.Containers.Indefinite_Vectors
     (Index_Type   => Positive,
      Element_Type => Sedlib.Output.Output_Event);
   use type Event_Vectors.Vector;

   function Event_Size (Event : Sedlib.Output.Output_Event) return Natural
     with Post =>
       (if Event.Has_Terminator
        then
          (if Sedlib.Text.Length (Event.Text) = Natural'Last
           then Event_Size'Result = Natural'Last
           else Event_Size'Result = Sedlib.Text.Length (Event.Text) + 1)
        else Event_Size'Result = Sedlib.Text.Length (Event.Text));

   function Can_Queue_Pending
     (Pending_Count : Natural;
      Pending_Bytes : Natural;
      Event         : Sedlib.Output.Output_Event;
      Limits        : Sedlib.Options.Execution_Limits) return Boolean
     with Post =>
       Can_Queue_Pending'Result =
         (Pending_Count < Limits.Pending_Append_Events
          and then
            Sedlib.Checked_Arithmetic.Can_Add
              (Pending_Bytes,
               Event_Size (Event),
               Limits.Pending_Append_Bytes));

   function Queue_Pending
     (Pending       : in out Event_Vectors.Vector;
      Pending_Bytes : in out Natural;
      Event         : Sedlib.Output.Output_Event;
      Limits        : Sedlib.Options.Execution_Limits;
      Diagnostics   : in out Sedlib.Diagnostics.Diagnostic_List)
      return Boolean
     with Post =>
       (if Queue_Pending'Result
        then
          Can_Queue_Pending
            (Natural (Pending'Old.Length),
             Pending_Bytes'Old,
             Event,
             Limits)
          and then Pending_Bytes = Pending_Bytes'Old + Event_Size (Event)
        else
          Pending_Bytes = Pending_Bytes'Old
          and then Pending = Pending'Old);
end Sedlib.Event_Queues;
