with AUnit.Assertions;
with Sedlib.Diagnostics;
with Sedlib.Event_Queues;
with Sedlib.Options;
with Sedlib.Output;
with Sedlib.Text;

package body Sedlib.Event_Queues_Test_Access is
   use AUnit.Assertions;
   use type Sedlib.Diagnostics.Diagnostic_Code;
   use type Sedlib.Diagnostics.Limit_Kind;
   use type Sedlib.Text.Text_Value;

   function Event
     (Text : String;
      Terminated : Boolean := True) return Sedlib.Output.Output_Event is
   begin
      return
        (Kind           => Sedlib.Output.Appended_Text,
         Text           => Sedlib.Text.To_Text (Text),
         Has_Terminator => Terminated,
         Input_Line     => 1,
         Source_Name    => Sedlib.Text.Empty_Text);
   end Event;

   procedure Assert_Event_Size_Accounting is
   begin
      Assert
        (Sedlib.Event_Queues.Event_Size (Event ("abc", False)) = 3,
         "unterminated event size is text bytes");
      Assert
        (Sedlib.Event_Queues.Event_Size (Event ("abc", True)) = 4,
         "terminated event size includes LF terminator byte");
      Assert
        (Sedlib.Event_Queues.Event_Size (Event ("", True)) = 1,
         "empty terminated event still emits one byte");
   end Assert_Event_Size_Accounting;

   procedure Assert_Pending_Queue_Exact_Boundary is
      Pending : Sedlib.Event_Queues.Event_Vectors.Vector;
      Bytes   : Natural := 0;
      Limits  : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Execution_Options);
      Diags   : Sedlib.Diagnostics.Diagnostic_List :=
        Sedlib.Diagnostics.Empty_List;
      Item    : constant Sedlib.Output.Output_Event := Event ("ab", True);
   begin
      Limits.Pending_Append_Events := 1;
      Limits.Pending_Append_Bytes := 3;
      Assert
        (Sedlib.Event_Queues.Can_Queue_Pending
           (Natural (Pending.Length), Bytes, Item, Limits),
         "pending queue predicate accepts exact boundary");
      Assert
        (Sedlib.Event_Queues.Queue_Pending (Pending, Bytes, Item, Limits, Diags),
         "pending queue accepts exact boundary");
      Assert (Natural (Pending.Length) = 1, "pending queue records one event");
      Assert (Bytes = 3, "pending queue records exact byte count");
      Assert
        (Sedlib.Diagnostics.Length (Diags) = 0,
         "successful pending queue records no diagnostics");
   end Assert_Pending_Queue_Exact_Boundary;

   procedure Assert_Pending_Queue_Failure_Is_Atomic is
      Pending : Sedlib.Event_Queues.Event_Vectors.Vector;
      Bytes   : Natural := 0;
      Limits  : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Execution_Options);
      Diags   : Sedlib.Diagnostics.Diagnostic_List :=
        Sedlib.Diagnostics.Empty_List;
      First   : constant Sedlib.Output.Output_Event := Event ("a", True);
      Second  : constant Sedlib.Output.Output_Event := Event ("bc", True);
      Diag    : Sedlib.Diagnostics.Diagnostic;
   begin
      Limits.Pending_Append_Events := 2;
      Limits.Pending_Append_Bytes := 2;
      Assert
        (Sedlib.Event_Queues.Queue_Pending
           (Pending, Bytes, First, Limits, Diags),
         "pending queue setup accepts first event");
      Assert
        (not Sedlib.Event_Queues.Can_Queue_Pending
           (Natural (Pending.Length), Bytes, Second, Limits),
         "pending queue predicate rejects byte overflow");
      Assert
        (not Sedlib.Event_Queues.Queue_Pending
           (Pending, Bytes, Second, Limits, Diags),
         "pending queue rejects byte overflow");
      Assert (Natural (Pending.Length) = 1, "pending queue failure is atomic");
      Assert (Bytes = 2, "pending byte count remains unchanged after failure");
      Assert
        (Sedlib.Diagnostics.Length (Diags) = 1,
         "pending queue failure records one diagnostic");
      Diag := Sedlib.Diagnostics.Element (Diags, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Pending_Output_Limit_Exceeded,
         "pending queue failure reports stable diagnostic code");
      Assert
        (Diag.Limit = Sedlib.Diagnostics.Pending_Append_Bytes,
         "pending queue failure reports byte limit");
   end Assert_Pending_Queue_Failure_Is_Atomic;
end Sedlib.Event_Queues_Test_Access;
