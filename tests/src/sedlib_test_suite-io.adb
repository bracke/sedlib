with Ada.Streams;
with AUnit.Assertions;
with Sedlib.Compilation;
with Sedlib.Diagnostics;
with Sedlib.Execution;
with Sedlib.Input;
with Sedlib.Input.Strings;
with Sedlib.Input.Streams;
with Sedlib.Options;
with Sedlib.Output;
with Sedlib.Output.Strings;
with Sedlib.Text;
with Sedlib_Test_Suite.Support;

package body Sedlib_Test_Suite.IO is
   use AUnit.Assertions;
   use type Sedlib.Diagnostics.Diagnostic_Code;
   use type Sedlib.Diagnostics.Domain;
   use type Sedlib.Diagnostics.Limit_Kind;
   use type Sedlib.Diagnostics.Severity;
   use type Sedlib.Execution.Termination_Reason;
   use type Sedlib.Input.Read_Status;
   use type Sedlib.Output.Event_Kind;
   use type Sedlib.Text.Text_Value;
   use Sedlib_Test_Suite.Support;

   type Reject_After_Accepting_Sink is new Sedlib.Output.Event_Sink with record
      Calls         : Natural := 0;
      Accept_Before : Natural := 0;
      Last_Kind     : Sedlib.Output.Event_Kind := Sedlib.Output.Automatic_Print;
      Last_Line     : Natural := 0;
   end record;

   overriding function Emit
     (Sink  : in out Reject_After_Accepting_Sink;
      Event : Sedlib.Output.Output_Event) return Sedlib.Output.Sink_Result;

   overriding function Emit
     (Sink  : in out Reject_After_Accepting_Sink;
      Event : Sedlib.Output.Output_Event) return Sedlib.Output.Sink_Result is
   begin
      Sink.Calls := Sink.Calls + 1;
      if Sink.Calls <= Sink.Accept_Before then
         Sink.Last_Kind := Event.Kind;
         Sink.Last_Line := Event.Input_Line;
         return (Status => Sedlib.Output.Accepted, Diagnostic => <>);
      end if;

      return
        (Status     => Sedlib.Output.Rejected,
         Diagnostic =>
           Sedlib.Diagnostics.Make
             (Sedlib.Diagnostics.Output_Write_Failed,
              Sedlib.Diagnostics.Error,
              Sedlib.Diagnostics.Output_Processing));
   end Emit;

   overriding function Name (Test : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (Test);
   begin
      return AUnit.Format ("sedlib io");
   end Name;

   procedure String_Sink_Records_Structured_Events
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
      First  : Sedlib.Output.Output_Event;
      Second : Sedlib.Output.Output_Event;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      First := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Second := Sedlib.Output.Strings.Recorded_Event (Sink, 2);

      Assert (Result.Succeeded, "execution succeeds");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) =
           "a" & ASCII.LF & "a" & ASCII.LF,
         "recording keeps flattened string output");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 2,
         "two output events are recorded");
      Assert
        (First.Kind = Sedlib.Output.Explicit_Print,
         "first event records explicit print kind");
      Assert
        (Second.Kind = Sedlib.Output.Automatic_Print,
         "second event records automatic print kind");
      Assert (Sedlib.Text.To_String (First.Text) = "a", "event stores text");
      Assert (First.Has_Terminator, "event stores terminator state");
      Assert (First.Input_Line = 1, "event stores input line");
   end String_Sink_Records_Structured_Events;

   procedure String_Sink_Clear_And_Disable_Recordings
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (Result.Succeeded, "execution succeeds");

      Sedlib.Output.Strings.Clear (Sink);
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "clear removes flattened output");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 0,
         "clear removes recorded events");

      Sedlib.Output.Strings.Set_Event_Recording (Sink, False);
      Assert
        (not Sedlib.Output.Strings.Event_Recording_Enabled (Sink),
         "recording can be disabled");
   end String_Sink_Clear_And_Disable_Recordings;

   procedure String_Source_Read_Model_Preserves_Record_Shape
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          ("a" & ASCII.LF & ASCII.LF & "b", "memory");
      First  : Sedlib.Input.Read_Result;
      Second : Sedlib.Input.Read_Result;
      Third  : Sedlib.Input.Read_Result;
      Fourth : Sedlib.Input.Read_Result;
   begin
      First := Sedlib.Input.Strings.Read (Source);
      Second := Sedlib.Input.Strings.Read (Source);
      Third := Sedlib.Input.Strings.Read (Source);
      Fourth := Sedlib.Input.Strings.Read (Source);

      Assert
        (First.Status = Sedlib.Input.Record_Available,
         "first string record is available");
      Assert
        (Sedlib.Text.To_String (First.Item.Text) = "a",
         "first string record stores bytes before LF");
      Assert
        (First.Item.Has_Terminator,
         "first string record preserves external LF");
      Assert
        (Sedlib.Text.To_String (First.Item.Source_Name) = "memory",
         "string source name is attached to first record");

      Assert
        (Second.Status = Sedlib.Input.Record_Available,
         "empty string record is available");
      Assert
        (Sedlib.Text.Is_Empty (Second.Item.Text),
         "repeated LF creates an empty record");
      Assert
        (Second.Item.Has_Terminator,
         "empty string record is terminated");

      Assert
        (Third.Status = Sedlib.Input.Record_Available,
         "final unterminated string record is available");
      Assert
        (Sedlib.Text.To_String (Third.Item.Text) = "b",
         "final string record preserves text");
      Assert
        (not Third.Item.Has_Terminator,
         "final string record records missing terminator");
      Assert
        (Fourth.Status = Sedlib.Input.End_Of_Input,
         "string source ends after final unterminated record");
   end String_Source_Read_Model_Preserves_Record_Shape;

   procedure String_Source_Empty_Input_Has_No_Records
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("");
      Result : constant Sedlib.Input.Read_Result :=
        Sedlib.Input.Strings.Read (Source);
   begin
      Assert
        (Result.Status = Sedlib.Input.End_Of_Input,
         "empty string input produces no synthetic record");
   end String_Source_Empty_Input_Has_No_Records;

   procedure Stream_Source_Preserves_Empty_Records
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Stream   : aliased Memory_Stream :=
        (Ada.Streams.Root_Stream_Type with
         Data => Sedlib.Text.To_Text ("a" & ASCII.LF & ASCII.LF & "b"),
         Cursor => 1,
         Fail_Read => False);
      Source   : Sedlib.Input.Streams.Stream_Source :=
        Sedlib.Input.Streams.From_Stream (Stream'Access);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("");
      Sink     : Sedlib.Output.Strings.String_Sink;
      Result   : Sedlib.Execution.Execution_Result;
      Diag     : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (Result.Succeeded, "stream execution succeeds");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) =
           "a" & ASCII.LF & ASCII.LF & "b",
         "stream source preserves empty and final unterminated records");
   end Stream_Source_Preserves_Empty_Records;

   procedure Stream_Source_Does_Not_Add_Synthetic_Trailing_Record
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Stream   : aliased Memory_Stream :=
        (Ada.Streams.Root_Stream_Type with
         Data => Sedlib.Text.To_Text ("a" & ASCII.LF),
         Cursor => 1,
         Fail_Read => False);
      Source   : Sedlib.Input.Streams.Stream_Source :=
        Sedlib.Input.Streams.From_Stream (Stream'Access);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("$=");
      Sink     : Sedlib.Output.Strings.String_Sink;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (Result.Succeeded, "stream execution succeeds");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) =
           "1" & ASCII.LF & "a" & ASCII.LF,
         "stream source does not create a synthetic trailing record");
   end Stream_Source_Does_Not_Add_Synthetic_Trailing_Record;

   procedure Stream_Source_Name_Reaches_Output_Events
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Stream   : aliased Memory_Stream :=
        (Ada.Streams.Root_Stream_Type with
         Data => Sedlib.Text.To_Text ("a" & ASCII.LF),
         Cursor => 1,
         Fail_Read => False);
      Source   : Sedlib.Input.Streams.Stream_Source :=
        Sedlib.Input.Streams.From_Stream (Stream'Access, "fixture");
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p");
      Sink     : Sedlib.Output.Strings.String_Sink;
      Options  : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result   : Sedlib.Execution.Execution_Result;
      Event    : Sedlib.Output.Output_Event;
   begin
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);

      Assert (Result.Succeeded, "stream execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "one event is recorded");
      Assert
        (Sedlib.Text.To_String (Event.Source_Name) = "fixture",
         "event source name comes from stream adapter");
      Assert (Event.Input_Line = 1, "event input line is retained");
   end Stream_Source_Name_Reaches_Output_Events;

   procedure Cycle_Limit_Fails_Execution
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF & "b" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Limits  : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Options);
      Result  : Sedlib.Execution.Execution_Result;
      Diag    : Sedlib.Diagnostics.Diagnostic;
   begin
      Limits.Cycles := 1;
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (not Result.Succeeded, "second cycle fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Limit_Exceeded,
         "cycle limit terminates with limit exceeded");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Instruction_Limit_Exceeded,
         "cycle limit reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Instruction_Limit_Exceeded)),
         "cycle limit reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Limit_Enforcement,
         "cycle limit reports limit domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "cycle limit reports error severity");
      Assert
        (Diag.Limit = Sedlib.Diagnostics.Cycle_Count,
         "cycle limit reports cycle-count limit kind");
      Assert (Diag.Actual = 2, "cycle limit reports attempted cycle");
      Assert (Diag.Allowed = 1, "cycle limit reports allowed cycles");
   end Cycle_Limit_Fails_Execution;

   procedure Instructions_Per_Cycle_Limit_Fails_Execution
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p;p");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Limits  : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Options);
      Result  : Sedlib.Execution.Execution_Result;
      Diag    : Sedlib.Diagnostics.Diagnostic;
   begin
      Limits.Instructions_Per_Cycle := 1;
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (not Result.Succeeded, "second instruction in cycle fails");
      Assert
        (Result.Termination = Sedlib.Execution.Limit_Exceeded,
         "instructions-per-cycle limit terminates with limit exceeded");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Instruction_Limit_Exceeded,
         "instructions-per-cycle limit reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Instruction_Limit_Exceeded)),
         "instructions-per-cycle limit reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Limit_Enforcement,
         "instructions-per-cycle limit reports limit domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "instructions-per-cycle limit reports error severity");
      Assert
        (Diag.Limit = Sedlib.Diagnostics.Instructions_Per_Cycle,
         "instructions-per-cycle limit reports limit kind");
      Assert
        (Diag.Actual = 2,
         "instructions-per-cycle limit reports attempted instruction");
      Assert
        (Diag.Allowed = 1,
         "instructions-per-cycle limit reports allowed instructions");
   end Instructions_Per_Cycle_Limit_Fails_Execution;

   procedure Total_Instruction_Limit_Fails_Execution
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p;p");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Limits  : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Options);
      Result  : Sedlib.Execution.Execution_Result;
      Diag    : Sedlib.Diagnostics.Diagnostic;
   begin
      Limits.Total_Instructions := 1;
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);

      Assert (not Result.Succeeded, "total instruction limit fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Limit_Exceeded,
         "total instruction limit terminates with limit exceeded");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Instruction_Limit_Exceeded,
         "total instruction limit reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Instruction_Limit_Exceeded)),
         "total instruction limit reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Limit_Enforcement,
         "total instruction limit reports limit domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "total instruction limit reports error severity");
      Assert
        (Diag.Limit = Sedlib.Diagnostics.Total_Instruction_Count,
         "total instruction limit reports limit kind");
      Assert
        (Diag.Actual = 2,
         "total instruction limit reports attempted instruction");
      Assert
        (Diag.Allowed = 1,
         "total instruction limit reports allowed instructions");
   end Total_Instruction_Limit_Fails_Execution;

   procedure Cancellation_Before_Next_Instruction_Stops_Side_Effects
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Flag : constant Boolean_Access := new Boolean'(False);
      Cancellation : aliased Flag_Cancellation := (Flag => Flag);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p;p");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink    : Flagging_Sink := (Flag => Flag, Events => 0);
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result  : Sedlib.Execution.Execution_Result;
      Diag    : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Execution.Execute
        (Program      => Sedlib.Compilation.Compiled_Program (Compiled),
         Source       => Source,
         Sink         => Sink,
         Options      => Options,
         Result       => Result,
         Cancellation => Cancellation'Access);
      Assert (not Result.Succeeded, "execution reports cancellation");
      Assert
        (Result.Termination = Sedlib.Execution.Cancelled,
         "termination is cancellation");
      Assert
        (Sink.Events = 1,
         "cancellation before next instruction stops later output");
      Assert
        (Sedlib.Diagnostics.Length (Result.Diagnostics) = 1,
         "cancellation reports one diagnostic");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Cancelled,
         "cancellation diagnostic code is stable");
      Assert
        (Diag.Identifier = Sedlib.Text.To_Text ("sedlib.cancelled"),
         "cancellation diagnostic identifier is stable");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Cancellation,
         "cancellation diagnostic domain is stable");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Information,
         "cancellation diagnostic severity is informational");
   end Cancellation_Before_Next_Instruction_Stops_Side_Effects;

   procedure Assert_Cancellation_Diagnostic
     (Result       : Sedlib.Execution.Execution_Result;
      Label        : String;
      Code_Message : String)
   is
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Assert
        (Sedlib.Diagnostics.Length (Result.Diagnostics) = 1,
         Label & " reports one diagnostic");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Cancelled,
         Code_Message);
      Assert
        (Diag.Identifier = Sedlib.Text.To_Text ("sedlib.cancelled"),
         Label & " reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Cancellation,
         Label & " reports cancellation domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Information,
         Label & " reports informational severity");
   end Assert_Cancellation_Diagnostic;

   procedure Cancellation_Before_Pending_Flush_Preserves_Accepted_Output
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Flag : constant Boolean_Access := new Boolean'(False);
      Cancellation : aliased Flag_Cancellation := (Flag => Flag);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("a deferred");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink    : Flagging_Sink := (Flag => Flag, Events => 0);
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program      => Sedlib.Compilation.Compiled_Program (Compiled),
         Source       => Source,
         Sink         => Sink,
         Result       => Result,
         Cancellation => Cancellation'Access);
      Assert (not Result.Succeeded, "execution reports cancellation");
      Assert
        (Result.Termination = Sedlib.Execution.Cancelled,
         "pending flush boundary maps cancellation to cancellation");
      Assert_Cancellation_Diagnostic
        (Result,
         "pending flush cancellation",
         "pending flush cancellation reports stable diagnostic code");
      Assert
        (Sink.Events = 1,
         "deferred append is not emitted after cancellation");
      Assert
        (Result.Statistics.Output_Events_Emitted = 1,
         "accepted automatic output remains counted");
   end Cancellation_Before_Pending_Flush_Preserves_Accepted_Output;

   procedure Cancellation_After_First_Record_Stops_Before_Next_Input
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Flag : constant Boolean_Access := new Boolean'(False);
      Cancellation : aliased Flag_Cancellation := (Flag => Flag);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          ("a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF);
      Sink    : Flagging_Sink := (Flag => Flag, Events => 0);
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program      => Sedlib.Compilation.Compiled_Program (Compiled),
         Source       => Source,
         Sink         => Sink,
         Result       => Result,
         Cancellation => Cancellation'Access);
      Assert (not Result.Succeeded, "execution reports cancellation");
      Assert
        (Result.Termination = Sedlib.Execution.Cancelled,
         "multi-record cancellation reports cancellation");
      Assert_Cancellation_Diagnostic
        (Result,
         "multi-record cancellation",
         "multi-record cancellation reports stable diagnostic code");
      Assert (Sink.Events = 1, "only the first record is emitted");
      Assert
        (Result.Statistics.Input_Records_Read = 1,
         "cancellation happens before reading the second record");
      Assert
        (Result.Statistics.Output_Events_Emitted = 1,
         "accepted first output event remains counted");
   end Cancellation_After_First_Record_Stops_Before_Next_Input;

   procedure Stream_Source_Exception_Becomes_Input_Failure
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Stream   : aliased Memory_Stream :=
        (Ada.Streams.Root_Stream_Type with
         Data      => Sedlib.Text.To_Text ("a" & ASCII.LF),
         Cursor    => 1,
         Fail_Read => True);
      Source   : Sedlib.Input.Streams.Stream_Source :=
        Sedlib.Input.Streams.From_Stream (Stream'Access);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("");
      Sink     : Sedlib.Output.Strings.String_Sink;
      Result   : Sedlib.Execution.Execution_Result;
      Diag     : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (not Result.Succeeded, "stream read exception fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Input_Failure,
         "stream exception is mapped to input failure");
      Assert
        (Sedlib.Diagnostics.Length (Result.Diagnostics) = 1,
         "stream exception records one diagnostic");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Input_Read_Failed,
         "stream exception reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Input_Read_Failed)),
         "stream exception reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Input_Processing,
         "stream exception reports input domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "stream exception reports error severity");
   end Stream_Source_Exception_Becomes_Input_Failure;

   procedure Input_Source_Exception_Becomes_Input_Failure
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("");
      Source : Raising_Source := (Calls => 0);
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
      Diag   : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (not Result.Succeeded, "source exception fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Input_Failure,
         "source exception maps to input failure");
      Assert
        (Sedlib.Diagnostics.Length (Result.Diagnostics) = 1,
         "source exception records one diagnostic");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Input_Read_Failed,
         "source exception reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Input_Read_Failed)),
         "source exception reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Input_Processing,
         "source exception reports input domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "source exception reports error severity");
   end Input_Source_Exception_Becomes_Input_Failure;

   procedure Input_Source_Exception_Can_Propagate
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("");
      Source  : Raising_Source := (Calls => 0);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result  : Sedlib.Execution.Execution_Result;
      Raised  : Boolean := False;
   begin
      Sedlib.Options.Set_Callback_Policy
        (Options, Sedlib.Options.Propagate_Callback_Exceptions);
      begin
         Sedlib.Execution.Execute
           (Program => Sedlib.Compilation.Compiled_Program (Compiled),
            Source  => Source,
            Sink    => Sink,
            Options => Options,
            Result  => Result);
      exception
         when Program_Error =>
            Raised := True;
      end;

      Assert (Raised, "source exception propagates when configured");
   end Input_Source_Exception_Can_Propagate;

   procedure Sink_Rejection_Becomes_Output_Failure
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink    : Rejecting_Sink := (Calls => 0);
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result  : Sedlib.Execution.Execution_Result;
      Diag    : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (not Result.Succeeded, "sink rejection fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Output_Failure,
         "sink rejection is mapped to output failure");
      Assert (Sink.Calls = 1, "sink is called once before failure");
      Assert
        (Sedlib.Diagnostics.Length (Result.Diagnostics) = 1,
         "sink rejection records one diagnostic");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Output_Write_Failed,
         "sink rejection reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Output_Write_Failed)),
         "sink rejection reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Output_Processing,
         "sink rejection reports output domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "sink rejection reports error severity");
      Assert (Diag.Input_Line = 1, "sink rejection reports input line");
   end Sink_Rejection_Becomes_Output_Failure;

   procedure Sink_Rejection_Suppresses_Deferred_Pending_Output
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("a deferred");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink    : Rejecting_Sink := (Calls => 0);
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (not Result.Succeeded, "sink rejection fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Output_Failure,
         "sink rejection remains output failure");
      Assert
        (Sink.Calls = 1,
         "deferred append is not emitted after automatic output rejection");
      Assert
        (Result.Statistics.Output_Events_Emitted = 0,
         "rejected output event is not counted as accepted");
   end Sink_Rejection_Suppresses_Deferred_Pending_Output;

   procedure Sink_Rejection_After_Two_Records_Preserves_Accepted_Statistics
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          ("a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF);
      Sink    : Reject_After_Accepting_Sink :=
        (Calls => 0,
         Accept_Before => 2,
         Last_Kind => Sedlib.Output.Automatic_Print,
         Last_Line => 0);
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (not Result.Succeeded, "third record rejection fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Output_Failure,
         "multi-record sink rejection reports output failure");
      Assert (Sink.Calls = 3, "sink rejects the third output event");
      Assert
        (Sink.Last_Kind = Sedlib.Output.Automatic_Print,
         "last accepted event was automatic output");
      Assert (Sink.Last_Line = 2, "last accepted event was line 2");
      Assert
        (Result.Statistics.Input_Records_Read = 3,
         "third record was read before its output was rejected");
      Assert
        (Result.Statistics.Output_Events_Emitted = 2,
         "only accepted output events are counted");
   end Sink_Rejection_After_Two_Records_Preserves_Accepted_Statistics;

   procedure Sink_Exception_Becomes_Output_Failure
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink    : Raising_Sink := (Calls => 0);
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result  : Sedlib.Execution.Execution_Result;
      Diag    : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (not Result.Succeeded, "sink exception fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Output_Failure,
         "sink exception is mapped to output failure");
      Assert (Sink.Calls = 1, "sink raises on the first call");
      Assert
        (Sedlib.Diagnostics.Length (Result.Diagnostics) = 1,
         "sink exception records one diagnostic");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Output_Write_Failed,
         "sink exception reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Output_Write_Failed)),
         "sink exception reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Output_Processing,
         "sink exception reports output domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "sink exception reports error severity");
      Assert (Diag.Input_Line = 1, "sink exception reports input line");
   end Sink_Exception_Becomes_Output_Failure;

   overriding procedure Register_Tests (Test : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (Test,
         String_Sink_Records_Structured_Events'Access,
         "string sink records structured events");
      Register_Routine
        (Test,
         String_Sink_Clear_And_Disable_Recordings'Access,
         "string sink clears and disables recordings");
      Register_Routine
        (Test,
         String_Source_Read_Model_Preserves_Record_Shape'Access,
         "string source read model preserves record shape");
      Register_Routine
        (Test,
         String_Source_Empty_Input_Has_No_Records'Access,
         "string source empty input has no records");
      Register_Routine
        (Test,
         Stream_Source_Preserves_Empty_Records'Access,
         "stream source preserves empty records");
      Register_Routine
        (Test,
         Stream_Source_Does_Not_Add_Synthetic_Trailing_Record'Access,
         "stream source does not add synthetic trailing record");
      Register_Routine
        (Test,
         Stream_Source_Name_Reaches_Output_Events'Access,
         "stream source name reaches output events");
      Register_Routine
        (Test,
         Cycle_Limit_Fails_Execution'Access,
         "cycle limit fails execution");
      Register_Routine
        (Test,
         Instructions_Per_Cycle_Limit_Fails_Execution'Access,
         "instructions per cycle limit fails execution");
      Register_Routine
        (Test,
         Total_Instruction_Limit_Fails_Execution'Access,
         "total instruction limit fails execution");
      Register_Routine
        (Test,
         Cancellation_Before_Next_Instruction_Stops_Side_Effects'Access,
         "cancellation before next instruction stops side effects");
      Register_Routine
        (Test,
         Cancellation_Before_Pending_Flush_Preserves_Accepted_Output'Access,
         "cancellation before pending flush preserves accepted output");
      Register_Routine
        (Test,
         Cancellation_After_First_Record_Stops_Before_Next_Input'Access,
         "cancellation after first record stops before next input");
      Register_Routine
        (Test,
         Stream_Source_Exception_Becomes_Input_Failure'Access,
         "stream source exception becomes input failure");
      Register_Routine
        (Test,
         Input_Source_Exception_Becomes_Input_Failure'Access,
         "input source exception becomes input failure");
      Register_Routine
        (Test,
         Input_Source_Exception_Can_Propagate'Access,
         "input source exception can propagate");
      Register_Routine
        (Test,
         Sink_Rejection_Becomes_Output_Failure'Access,
         "sink rejection becomes output failure");
      Register_Routine
        (Test,
         Sink_Rejection_Suppresses_Deferred_Pending_Output'Access,
         "sink rejection suppresses deferred pending output");
      Register_Routine
        (Test,
         Sink_Rejection_After_Two_Records_Preserves_Accepted_Statistics'Access,
         "sink rejection after two records preserves accepted statistics");
      Register_Routine
        (Test,
         Sink_Exception_Becomes_Output_Failure'Access,
         "sink exception becomes output failure");
   end Register_Tests;
end Sedlib_Test_Suite.IO;
