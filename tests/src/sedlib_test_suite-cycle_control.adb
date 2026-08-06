with AUnit.Assertions;
with Sedlib.Compilation;
with Sedlib.Diagnostics;
with Sedlib.Execution;
with Sedlib.Input.Strings;
with Sedlib.Options;
with Sedlib.Output;
with Sedlib.Output.Strings;
with Sedlib.Text;
with Sedlib_Test_Suite.Support;

package body Sedlib_Test_Suite.Cycle_Control is
   use AUnit.Assertions;
   use type Sedlib.Diagnostics.Diagnostic_Code;
   use type Sedlib.Diagnostics.Domain;
   use type Sedlib.Diagnostics.Limit_Kind;
   use type Sedlib.Diagnostics.Severity;
   use type Sedlib.Execution.Termination_Reason;
   use type Sedlib.Output.Event_Kind;
   use type Sedlib.Text.Text_Value;
   use Sedlib_Test_Suite.Support;

   type Reject_After_Sink is new Sedlib.Output.Event_Sink with record
      Calls         : Natural := 0;
      Accept_Before : Natural := 0;
   end record;

   overriding function Emit
     (Sink  : in out Reject_After_Sink;
      Event : Sedlib.Output.Output_Event) return Sedlib.Output.Sink_Result;

   overriding function Emit
     (Sink  : in out Reject_After_Sink;
      Event : Sedlib.Output.Output_Event) return Sedlib.Output.Sink_Result
   is
      pragma Unreferenced (Event);
   begin
      Sink.Calls := Sink.Calls + 1;
      if Sink.Calls <= Sink.Accept_Before then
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
      return AUnit.Format ("sedlib cycle control");
   end Name;

   procedure Automatic_Output_Can_Be_Disabled
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (Result.Succeeded, "execution succeeds");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "disabled automatic output emits no bytes");
   end Automatic_Output_Can_Be_Disabled;

   procedure Automatic_Output_Events_Use_Source_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          ("a" & ASCII.LF & "b" & ASCII.LF, "records");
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

      Assert (Result.Succeeded, "automatic output metadata execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 2,
         "automatic output records one event per input record");

      First := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (First.Kind = Sedlib.Output.Automatic_Print,
         "first automatic output event kind is automatic print");
      Assert
        (First.Text = Sedlib.Text.To_Text ("a"),
         "first automatic output event contains first record");
      Assert (First.Has_Terminator, "first automatic output is terminated");
      Assert
        (First.Source_Name = Sedlib.Text.To_Text ("records"),
         "first automatic output uses selected source metadata");
      Assert
        (First.Input_Line = 1,
         "first automatic output uses selected input line");

      Second := Sedlib.Output.Strings.Recorded_Event (Sink, 2);
      Assert
        (Second.Kind = Sedlib.Output.Automatic_Print,
         "second automatic output event kind is automatic print");
      Assert
        (Second.Text = Sedlib.Text.To_Text ("b"),
         "second automatic output event contains second record");
      Assert (Second.Has_Terminator, "second automatic output is terminated");
      Assert
        (Second.Source_Name = Sedlib.Text.To_Text ("records"),
         "second automatic output uses selected source metadata");
      Assert
        (Second.Input_Line = 2,
         "second automatic output uses selected input line");
   end Automatic_Output_Events_Use_Source_Metadata;

   procedure Automatic_Output_Preserves_Unterminated_Source_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a", "records");
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
      Event  : Sedlib.Output.Output_Event;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);

      Assert
        (Result.Succeeded,
         "unterminated automatic output metadata execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "unterminated automatic output records one event");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Automatic_Print,
         "unterminated automatic output event kind is automatic print");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("a"),
         "unterminated automatic output contains final record");
      Assert
        (not Event.Has_Terminator,
         "unterminated automatic output preserves missing terminator");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         "unterminated automatic output uses selected source metadata");
      Assert
        (Event.Input_Line = 1,
         "unterminated automatic output uses selected input line");
   end Automatic_Output_Preserves_Unterminated_Source_Metadata;

   procedure Print_Command_Emits_Explicit_And_Automatic
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("p", "a" & ASCII.LF) = "a" & ASCII.LF & "a" & ASCII.LF,
         "p prints immediately and automatic output still runs");
   end Print_Command_Emits_Explicit_And_Automatic;

   procedure Print_Command_Events_Use_Source_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF, "records");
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

      Assert (Result.Succeeded, "p metadata execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 2,
         "p records explicit and automatic output events");

      First := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (First.Kind = Sedlib.Output.Explicit_Print,
         "p immediate output event kind is explicit print");
      Assert
        (First.Text = Sedlib.Text.To_Text ("a"),
         "p immediate output contains selected pattern");
      Assert (First.Has_Terminator, "p immediate output is terminated");
      Assert
        (First.Source_Name = Sedlib.Text.To_Text ("records"),
         "p immediate output uses selected source metadata");
      Assert
        (First.Input_Line = 1,
         "p immediate output uses selected input line");

      Second := Sedlib.Output.Strings.Recorded_Event (Sink, 2);
      Assert
        (Second.Kind = Sedlib.Output.Automatic_Print,
         "p automatic output event kind is automatic print");
      Assert
        (Second.Text = Sedlib.Text.To_Text ("a"),
         "p automatic output contains selected pattern");
      Assert (Second.Has_Terminator, "p automatic output is terminated");
      Assert
        (Second.Source_Name = Sedlib.Text.To_Text ("records"),
         "p automatic output uses selected source metadata");
      Assert
        (Second.Input_Line = 1,
         "p automatic output uses selected input line");
   end Print_Command_Events_Use_Source_Metadata;

   procedure Delete_Command_Suppresses_Automatic_Output
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("d", "a" & ASCII.LF & "b" & ASCII.LF) = "",
         "d deletes cycles");
   end Delete_Command_Suppresses_Automatic_Output;

   procedure Delete_Pending_Output_Failure_Terminates_As_Output_Failure
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("a deferred;d");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink   : Reject_After_Sink := (Calls => 0, Accept_Before => 0);
      Result : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (not Result.Succeeded, "pending append rejection fails d");
      Assert
        (Result.Termination = Sedlib.Execution.Output_Failure,
         "d pending flush failure terminates as output failure");
      Assert (Sink.Calls = 1, "d attempts only the pending append");
   end Delete_Pending_Output_Failure_Terminates_As_Output_Failure;

   procedure Delete_Pending_Output_Uses_Source_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("a deferred;d");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF, "records");
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
      Event  : Sedlib.Output.Output_Event;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);

      Assert (Result.Succeeded, "d pending metadata execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "d records only the pending append event");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Appended_Text,
         "d pending output event kind is appended text");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("deferred"),
         "d pending output contains appended text");
      Assert
        (Event.Has_Terminator,
         "d pending output is terminated");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         "d pending output uses selected source metadata");
      Assert
        (Event.Input_Line = 1,
         "d pending output uses selected input line");
   end Delete_Pending_Output_Uses_Source_Metadata;

   procedure Line_Number_Command_Uses_Decimal_Event
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("=", "a" & ASCII.LF & "b" & ASCII.LF) =
           "1" & ASCII.LF & "a" & ASCII.LF & "2" & ASCII.LF & "b" & ASCII.LF,
         "= emits line number before automatic output");
   end Line_Number_Command_Uses_Decimal_Event;

   procedure Line_Number_Command_Events_Use_Source_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("=");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          ("a" & ASCII.LF & "b" & ASCII.LF, "records");
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
      First  : Sedlib.Output.Output_Event;
      Third  : Sedlib.Output.Output_Event;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);

      Assert (Result.Succeeded, "line-number metadata execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 4,
         "line-number command records line-number and automatic events");

      First := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (First.Kind = Sedlib.Output.Line_Number,
         "first line-number event kind is line number");
      Assert
        (First.Text = Sedlib.Text.To_Text ("1"),
         "first line-number event payload is decimal line 1");
      Assert (First.Has_Terminator, "first line-number event is terminated");
      Assert
        (First.Source_Name = Sedlib.Text.To_Text ("records"),
         "first line-number event uses selected source metadata");
      Assert
        (First.Input_Line = 1,
         "first line-number event uses selected input line");

      Third := Sedlib.Output.Strings.Recorded_Event (Sink, 3);
      Assert
        (Third.Kind = Sedlib.Output.Line_Number,
         "second line-number event kind is line number");
      Assert
        (Third.Text = Sedlib.Text.To_Text ("2"),
         "second line-number event payload is decimal line 2");
      Assert (Third.Has_Terminator, "second line-number event is terminated");
      Assert
        (Third.Source_Name = Sedlib.Text.To_Text ("records"),
         "second line-number event uses selected source metadata");
      Assert
        (Third.Input_Line = 2,
         "second line-number event uses selected input line");
   end Line_Number_Command_Events_Use_Source_Metadata;

   procedure Line_Number_After_Read_Next_Uses_New_Record_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("n;=");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          ("a" & ASCII.LF & "b" & ASCII.LF, "records");
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result  : Sedlib.Execution.Execution_Result;
      Event   : Sedlib.Output.Output_Event;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);

      Assert (Result.Succeeded, "n then = execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "n then = records only the line-number event");
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Line_Number,
         "event kind is Line_Number after n");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("2"),
         "line-number payload uses the record read by n");
      Assert (Event.Has_Terminator, "line-number event is terminated");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         "line-number event keeps source name after n");
      Assert
        (Event.Input_Line = 2,
         "line-number event uses the logical line read by n");
   end Line_Number_After_Read_Next_Uses_New_Record_Metadata;

   procedure Quit_Command_Prints_And_Stops
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("q", "a" & ASCII.LF & "b" & ASCII.LF) = "a" & ASCII.LF,
         "q emits current pattern space and stops");
   end Quit_Command_Prints_And_Stops;

   procedure Quit_Terminates_With_Quit_Command_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("q");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF & "b" & ASCII.LF);
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (Result.Succeeded, "q succeeds");
      Assert
        (Result.Termination = Sedlib.Execution.Quit_Command,
         "q reports quit-command termination metadata");
   end Quit_Terminates_With_Quit_Command_Metadata;

   procedure Quit_Output_Uses_Selected_Source_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("q");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF & "b" & ASCII.LF,
                                        "records");
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
      Event  : Sedlib.Output.Output_Event;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);

      Assert (Result.Succeeded, "q metadata execution succeeds");
      Assert
        (Result.Termination = Sedlib.Execution.Quit_Command,
         "q metadata execution terminates by quit command");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "q records only the quit-time automatic output event");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Automatic_Print,
         "q output event kind is automatic print");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("a"),
         "q output event contains selected pattern space");
      Assert
        (Event.Has_Terminator,
         "q output preserves selected terminator metadata");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         "q output uses selected source metadata");
      Assert
        (Event.Input_Line = 1,
         "q output uses selected input line");
   end Quit_Output_Uses_Selected_Source_Metadata;

   procedure Quit_Pending_Output_Failure_Terminates_As_Output_Failure
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("a deferred;q");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink   : Reject_After_Sink := (Calls => 0, Accept_Before => 1);
      Result : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (not Result.Succeeded, "pending append rejection fails q");
      Assert
        (Result.Termination = Sedlib.Execution.Output_Failure,
         "q pending flush failure terminates as output failure");
      Assert (Sink.Calls = 2, "q emits current pattern before pending append");
      Assert
        (Result.Statistics.Output_Events_Emitted = 1,
         "q counts only accepted output before failure");
   end Quit_Pending_Output_Failure_Terminates_As_Output_Failure;

   procedure Quit_Pending_Output_Uses_Source_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("a deferred;q");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF, "records");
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

      Assert (Result.Succeeded, "q pending metadata execution succeeds");
      Assert
        (Result.Termination = Sedlib.Execution.Quit_Command,
         "q pending metadata terminates by quit command");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 2,
         "q records current pattern and pending append events");

      First := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (First.Kind = Sedlib.Output.Automatic_Print,
         "q pending first event kind is automatic print");
      Assert
        (First.Text = Sedlib.Text.To_Text ("a"),
         "q pending first event contains selected pattern");
      Assert (First.Has_Terminator, "q pending first event is terminated");
      Assert
        (First.Source_Name = Sedlib.Text.To_Text ("records"),
         "q pending first event uses selected source metadata");
      Assert
        (First.Input_Line = 1,
         "q pending first event uses selected input line");

      Second := Sedlib.Output.Strings.Recorded_Event (Sink, 2);
      Assert
        (Second.Kind = Sedlib.Output.Appended_Text,
         "q pending second event kind is appended text");
      Assert
        (Second.Text = Sedlib.Text.To_Text ("deferred"),
         "q pending second event contains appended text");
      Assert (Second.Has_Terminator, "q pending second event is terminated");
      Assert
        (Second.Source_Name = Sedlib.Text.To_Text ("records"),
         "q pending second event uses selected source metadata");
      Assert
        (Second.Input_Line = 1,
         "q pending second event uses selected input line");
   end Quit_Pending_Output_Uses_Source_Metadata;

   procedure Addressed_Quit_Stops_Only_When_Selected
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2q", "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "a" & ASCII.LF & "b" & ASCII.LF,
         "addressed q ignores line 1 and stops on selected line 2");
   end Addressed_Quit_Stops_Only_When_Selected;

   procedure Append_Next_Record_Builds_Multiline_Pattern
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("N;P", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "a" & ASCII.LF & "b" & ASCII.LF,
         "N appends the next record with an internal LF");
   end Append_Next_Record_Builds_Multiline_Pattern;

   --  POSIX: with no next line to append, N quits without starting a new
   --  cycle, and the pattern space is not written. Printing it is a GNU
   --  extension that GNU itself turns off under --posix, and it changes what
   --  scripts do -- the $!N idiom exists precisely because plain N drops an
   --  odd last line.
   procedure Append_Next_Record_At_End_Discards_Pattern
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("N;s/a/A/", "a" & ASCII.LF) = "",
         "N at end of input quits without writing the pattern space");
      Assert
        (Run ("$!N;s/a/A/", "a" & ASCII.LF) = "A" & ASCII.LF,
         "guarding N with $! keeps the odd last line");
   end Append_Next_Record_At_End_Discards_Pattern;

   procedure Append_Next_Record_At_End_Reports_Completed_Input
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("N");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (Result.Succeeded, "N at EOF succeeds");
      Assert
        (Result.Termination = Sedlib.Execution.Completed_Input,
         "N at EOF reports completed input");
   end Append_Next_Record_At_End_Reports_Completed_Input;

   procedure Append_Next_Record_At_End_Uses_Current_Source_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("N");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF, "records");
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
      Event  : Sedlib.Output.Output_Event;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);

      Assert (Result.Succeeded, "N EOF metadata execution succeeds");
      Assert
        (Result.Termination = Sedlib.Execution.Completed_Input,
         "N EOF metadata execution completes input");
      --  Quitting without writing means no output event at all, so there is
      --  no metadata to carry. The guarded form is what a script uses when it
      --  wants the last line, and that one does produce an event.
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 0,
         "N at end of input records no output event");
   end Append_Next_Record_At_End_Uses_Current_Source_Metadata;

   procedure Guarded_Append_Next_Record_At_End_Uses_Current_Source_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("$!N");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF, "records");
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
      Event  : Sedlib.Output.Output_Event;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);

      Assert (Result.Succeeded, "guarded N metadata execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "a guarded N records the current-pattern automatic output event");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Automatic_Print,
         "guarded N output event kind is automatic print");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("a"),
         "guarded N output event contains current pattern space");
      Assert
        (Event.Has_Terminator,
         "guarded N output preserves current terminator metadata");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         "guarded N output uses current source metadata");
      Assert
        (Event.Input_Line = 1,
         "guarded N output uses current input line");
   end Guarded_Append_Next_Record_At_End_Uses_Current_Source_Metadata;

   procedure Delete_First_Line_Without_Internal_LF_Behaves_Like_Delete
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("D", "a" & ASCII.LF) = "",
         "D without internal LF deletes cycle");
   end Delete_First_Line_Without_Internal_LF_Behaves_Like_Delete;

   procedure Delete_First_Line_Restarts_With_Remainder
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      --  The restarted script reaches N again with nothing left to append,
      --  so it quits without writing, and nothing is produced. `$!N;P;D` is
      --  the idiom that keeps the tail, and it is checked below.
      Assert
        (Run ("N;D", "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) = "",
         "D restarts the script, which then quits on N at end of input");
      Assert
        (Run ("$!N;P;D", "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF,
         "D deletes through the first internal LF and restarts the script");
   end Delete_First_Line_Restarts_With_Remainder;

   procedure Delete_First_Line_Restart_Uses_Remaining_Source_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        --  Addressed so that the restarted script skips the N and reaches the
        --  end normally, leaving the remaining pattern space to be written
        --  automatically with its own metadata. An unaddressed N would meet
        --  the end of input on the restart and quit without writing.
        Sedlib.Compilation.Compile ("1{N;D}");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          ("a" & ASCII.LF & "b" & ASCII.LF, "records");
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
      Event  : Sedlib.Output.Output_Event;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);

      Assert (Result.Succeeded, "D restart metadata execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "D restart records only the remaining-pattern output event");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Automatic_Print,
         "D restart output event kind is automatic print");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("b"),
         "D restart output contains remaining pattern space");
      Assert
        (Event.Has_Terminator,
         "D restart output preserves remaining terminator metadata");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         "D restart output uses remaining source metadata");
      Assert
        (Event.Input_Line = 2,
         "D restart output uses remaining input line");
   end Delete_First_Line_Restart_Uses_Remaining_Source_Metadata;

   procedure Delete_First_Line_Restart_Counts_Toward_Instruction_Limit
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("N;D");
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
      Limits.Instructions_Per_Cycle := 2;
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (not Result.Succeeded, "D restart reaches instruction limit");
      Assert
        (Result.Termination = Sedlib.Execution.Limit_Exceeded,
         "D restart reports limit exceeded");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Instruction_Limit_Exceeded,
         "D restart instruction limit reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Instruction_Limit_Exceeded)),
         "D restart instruction limit reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Limit_Enforcement,
         "D restart instruction limit reports limit domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "D restart instruction limit reports error severity");
      Assert
        (Diag.Limit = Sedlib.Diagnostics.Instructions_Per_Cycle,
         "D restart instruction limit reports per-cycle limit kind");
      Assert (Diag.Actual = 3, "D restart instruction limit reports actual count");
      Assert (Diag.Allowed = 2, "D restart instruction limit reports allowed count");
   end Delete_First_Line_Restart_Counts_Toward_Instruction_Limit;

   procedure Addressed_Delete_First_Line_Only_Restarts_When_Selected
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("N;2D", "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "b" & ASCII.LF & "c" & ASCII.LF,
         "addressed D restarts only after N advances to selected line 2");
   end Addressed_Delete_First_Line_Only_Restarts_When_Selected;

   procedure Quit_Without_Output_Terminates_With_Extended_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compile_Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF & "b" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Mode
        (Compile_Options, Sedlib.Options.Extended_Mode);
      declare
         Compiled : constant Sedlib.Compilation.Compilation_Result :=
           Sedlib.Compilation.Compile ("Q", Compile_Options);
      begin
         Sedlib.Execution.Execute
           (Program => Sedlib.Compilation.Compiled_Program (Compiled),
            Source  => Source,
            Sink    => Sink,
            Result  => Result);
      end;

      Assert (Result.Succeeded, "Q succeeds");
      Assert
        (Result.Termination = Sedlib.Execution.Quit_Without_Output_Command,
         "Q reports quit-without-output termination metadata");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "Q suppresses automatic pattern output");
   end Quit_Without_Output_Terminates_With_Extended_Metadata;

   procedure Quit_Without_Output_Pending_Uses_Source_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compile_Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF, "records");
      Sink     : Sedlib.Output.Strings.String_Sink;
      Result   : Sedlib.Execution.Execution_Result;
      Event    : Sedlib.Output.Output_Event;
   begin
      Sedlib.Options.Set_Mode
        (Compile_Options, Sedlib.Options.Extended_Mode);
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);

      declare
         Compiled : constant Sedlib.Compilation.Compilation_Result :=
           Sedlib.Compilation.Compile ("a deferred;Q", Compile_Options);
      begin
         Sedlib.Execution.Execute
           (Program => Sedlib.Compilation.Compiled_Program (Compiled),
            Source  => Source,
            Sink    => Sink,
            Result  => Result);
      end;

      Assert (Result.Succeeded, "Q pending metadata execution succeeds");
      Assert
        (Result.Termination = Sedlib.Execution.Quit_Without_Output_Command,
         "Q pending metadata terminates without automatic output");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "Q records only the pending append event");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Appended_Text,
         "Q pending output event kind is appended text");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("deferred"),
         "Q pending output contains appended text");
      Assert
        (Event.Has_Terminator,
         "Q pending output is terminated");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         "Q pending output uses selected source metadata");
      Assert
        (Event.Input_Line = 1,
         "Q pending output uses selected input line");
   end Quit_Without_Output_Pending_Uses_Source_Metadata;

   procedure Quit_Without_Output_Pending_Output_Failure_Terminates_As_Output_Failure
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compile_Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink   : Reject_After_Sink := (Calls => 0, Accept_Before => 0);
      Result : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Mode
        (Compile_Options, Sedlib.Options.Extended_Mode);
      declare
         Compiled : constant Sedlib.Compilation.Compilation_Result :=
           Sedlib.Compilation.Compile ("a deferred;Q", Compile_Options);
      begin
         Sedlib.Execution.Execute
           (Program => Sedlib.Compilation.Compiled_Program (Compiled),
            Source  => Source,
            Sink    => Sink,
            Result  => Result);
      end;

      Assert (not Result.Succeeded, "pending append rejection fails Q");
      Assert
        (Result.Termination = Sedlib.Execution.Output_Failure,
         "Q pending flush failure terminates as output failure");
      Assert (Sink.Calls = 1, "Q attempts only the pending append");
   end Quit_Without_Output_Pending_Output_Failure_Terminates_As_Output_Failure;

   procedure Read_Next_Record_Prints_Current_When_Automatic
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("n;s/b/B/", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "B" & ASCII.LF,
         "n prints current pattern, reads next, and continues");
   end Read_Next_Record_Prints_Current_When_Automatic;

   procedure Read_Next_Record_Output_Uses_Source_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("n;s/b/B/");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          ("a" & ASCII.LF & "b" & ASCII.LF, "records");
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

      Assert (Result.Succeeded, "n source metadata execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 2,
         "n records pre-read and post-read automatic output events");

      First := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (First.Kind = Sedlib.Output.Automatic_Print,
         "n pre-read output event kind is automatic print");
      Assert
        (First.Text = Sedlib.Text.To_Text ("a"),
         "n pre-read output contains original pattern");
      Assert (First.Has_Terminator, "n pre-read output is terminated");
      Assert
        (First.Source_Name = Sedlib.Text.To_Text ("records"),
         "n pre-read output uses current source metadata");
      Assert
        (First.Input_Line = 1,
         "n pre-read output uses current input line");

      Second := Sedlib.Output.Strings.Recorded_Event (Sink, 2);
      Assert
        (Second.Kind = Sedlib.Output.Automatic_Print,
         "n post-read output event kind is automatic print");
      Assert
        (Second.Text = Sedlib.Text.To_Text ("B"),
         "n post-read output contains updated pattern");
      Assert (Second.Has_Terminator, "n post-read output is terminated");
      Assert
        (Second.Source_Name = Sedlib.Text.To_Text ("records"),
         "n post-read output uses new source metadata");
      Assert
        (Second.Input_Line = 2,
         "n post-read output uses new input line");
   end Read_Next_Record_Output_Uses_Source_Metadata;

   procedure Read_Next_Record_Skips_Print_When_Automatic_Disabled
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("n;p", "a" & ASCII.LF & "b" & ASCII.LF, False) =
           "b" & ASCII.LF,
         "n does not print current pattern when automatic output is disabled");
   end Read_Next_Record_Skips_Print_When_Automatic_Disabled;

   procedure Read_Next_Record_At_End_Terminates
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("n;s/a/A/", "a" & ASCII.LF) = "a" & ASCII.LF,
         "n at EOF stops before later instructions");
   end Read_Next_Record_At_End_Terminates;

   procedure Read_Next_Record_At_End_Reports_Completed_Input
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("n");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (Result.Succeeded, "n at EOF succeeds");
      Assert
        (Result.Termination = Sedlib.Execution.Completed_Input,
         "n at EOF reports completed input");
   end Read_Next_Record_At_End_Reports_Completed_Input;

   procedure Read_Next_Record_Output_Failure_Terminates_As_Output_Failure
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("n");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF & "b" & ASCII.LF);
      Sink   : Reject_After_Sink := (Calls => 0, Accept_Before => 0);
      Result : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (not Result.Succeeded, "automatic output rejection fails n");
      Assert
        (Result.Termination = Sedlib.Execution.Output_Failure,
         "n automatic output failure terminates as output failure");
      Assert (Sink.Calls = 1, "n stops after rejected automatic output");
   end Read_Next_Record_Output_Failure_Terminates_As_Output_Failure;

   procedure Read_Next_Record_Pending_Output_Failure_Terminates_As_Output_Failure
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("a deferred;n");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF & "b" & ASCII.LF);
      Sink   : Reject_After_Sink := (Calls => 0, Accept_Before => 1);
      Result : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (not Result.Succeeded, "pending append rejection fails n");
      Assert
        (Result.Termination = Sedlib.Execution.Output_Failure,
         "n pending flush failure terminates as output failure");
      Assert (Sink.Calls = 2, "n emits current pattern before pending append");
      Assert
        (Result.Statistics.Output_Events_Emitted = 1,
         "n counts only accepted output before failure");
   end Read_Next_Record_Pending_Output_Failure_Terminates_As_Output_Failure;

   procedure Addressed_Read_Next_Record_Only_When_Selected
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2n;s/c/C/", "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "a" & ASCII.LF & "b" & ASCII.LF & "C" & ASCII.LF,
         "addressed n skips line 1 and reads ahead only on selected line 2");
   end Addressed_Read_Next_Record_Only_When_Selected;

   procedure Addressed_Append_Next_Record_Only_When_Selected
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2N;P",
              "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "a" & ASCII.LF & "a" & ASCII.LF
           & "b" & ASCII.LF
           & "b" & ASCII.LF & "c" & ASCII.LF,
         "addressed N appends only when the selected line is reached");
   end Addressed_Append_Next_Record_Only_When_Selected;

   procedure Range_State_Persists_Across_Read_Next_Record
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("1,2n;p",
              "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "a" & ASCII.LF & "b" & ASCII.LF & "b" & ASCII.LF
           & "c" & ASCII.LF,
         "active range state persists across n");
   end Range_State_Persists_Across_Read_Next_Record;

   procedure Range_State_Persists_Across_Append_Next_Record
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      --  The range still selects the second cycle even though N consumed a
      --  record inside the first. Chosen so that N never runs out of input:
      --  what happens then is a separate question, and mixing it in would
      --  make this test about the end of input rather than about the range.
      Assert
        (Run ("1,3N;p",
              "a" & ASCII.LF & "b" & ASCII.LF
              & "c" & ASCII.LF & "d" & ASCII.LF) =
           "a" & ASCII.LF & "b" & ASCII.LF
           & "a" & ASCII.LF & "b" & ASCII.LF
           & "c" & ASCII.LF & "d" & ASCII.LF
           & "c" & ASCII.LF & "d" & ASCII.LF,
         "active range state persists across N");
   end Range_State_Persists_Across_Append_Next_Record;

   procedure Range_State_Persists_Across_Delete_First_Line_Restart
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("1,2{N;D};p",
              "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "c" & ASCII.LF & "c" & ASCII.LF,
         "active range state persists across D restart");
   end Range_State_Persists_Across_Delete_First_Line_Restart;

   overriding procedure Register_Tests (Test : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (Test,
         Automatic_Output_Can_Be_Disabled'Access,
         "automatic output can be disabled");
      Register_Routine
        (Test,
         Automatic_Output_Events_Use_Source_Metadata'Access,
         "automatic output uses selected source metadata");
      Register_Routine
        (Test,
         Automatic_Output_Preserves_Unterminated_Source_Metadata'Access,
         "automatic output preserves unterminated source metadata");
      Register_Routine
        (Test,
         Print_Command_Emits_Explicit_And_Automatic'Access,
         "p emits explicit and automatic output");
      Register_Routine
        (Test,
         Print_Command_Events_Use_Source_Metadata'Access,
         "p output events use selected source metadata");
      Register_Routine
        (Test,
         Delete_Command_Suppresses_Automatic_Output'Access,
         "d suppresses automatic output");
      Register_Routine
        (Test,
         Delete_Pending_Output_Failure_Terminates_As_Output_Failure'Access,
         "d pending output failure terminates as output failure");
      Register_Routine
        (Test,
         Delete_Pending_Output_Uses_Source_Metadata'Access,
         "d pending output uses selected source metadata");
      Register_Routine
        (Test,
         Line_Number_Command_Uses_Decimal_Event'Access,
         "= emits decimal line numbers");
      Register_Routine
        (Test,
         Line_Number_Command_Events_Use_Source_Metadata'Access,
         "= output events use selected source metadata");
      Register_Routine
        (Test,
         Line_Number_After_Read_Next_Uses_New_Record_Metadata'Access,
         "= after n uses new record metadata");
      Register_Routine
        (Test,
         Quit_Command_Prints_And_Stops'Access,
         "q prints and stops");
      Register_Routine
        (Test,
         Quit_Terminates_With_Quit_Command_Metadata'Access,
         "q reports quit-command termination");
      Register_Routine
        (Test,
         Quit_Output_Uses_Selected_Source_Metadata'Access,
         "q output uses selected source metadata");
      Register_Routine
        (Test,
         Quit_Pending_Output_Failure_Terminates_As_Output_Failure'Access,
         "q pending output failure terminates as output failure");
      Register_Routine
        (Test,
         Quit_Pending_Output_Uses_Source_Metadata'Access,
         "q pending output uses selected source metadata");
      Register_Routine
        (Test,
         Addressed_Quit_Stops_Only_When_Selected'Access,
         "addressed q stops only when selected");
      Register_Routine
        (Test,
         Append_Next_Record_Builds_Multiline_Pattern'Access,
         "N builds multiline pattern space");
      Register_Routine
        (Test,
         Append_Next_Record_At_End_Discards_Pattern'Access,
         "N at end outputs current pattern");
      Register_Routine
        (Test,
         Append_Next_Record_At_End_Reports_Completed_Input'Access,
         "N at end reports completed input");
      Register_Routine
        (Test,
         Append_Next_Record_At_End_Uses_Current_Source_Metadata'Access,
         "N EOF output uses current source metadata");
      Register_Routine
        (Test,
         Guarded_Append_Next_Record_At_End_Uses_Current_Source_Metadata'Access,
         "guarded N EOF output uses current source metadata");
      Register_Routine
        (Test,
         Delete_First_Line_Without_Internal_LF_Behaves_Like_Delete'Access,
         "D without LF behaves like d");
      Register_Routine
        (Test,
         Delete_First_Line_Restarts_With_Remainder'Access,
         "D restarts with remainder");
      Register_Routine
        (Test,
         Delete_First_Line_Restart_Uses_Remaining_Source_Metadata'Access,
         "D restart output uses remaining source metadata");
      Register_Routine
        (Test,
         Delete_First_Line_Restart_Counts_Toward_Instruction_Limit'Access,
         "D restart counts toward instruction limit");
      Register_Routine
        (Test,
         Addressed_Delete_First_Line_Only_Restarts_When_Selected'Access,
         "addressed D restarts only when selected");
      Register_Routine
        (Test,
         Quit_Without_Output_Terminates_With_Extended_Metadata'Access,
         "Q reports quit-without-output termination");
      Register_Routine
        (Test,
         Quit_Without_Output_Pending_Uses_Source_Metadata'Access,
         "Q pending output uses selected source metadata");
      Register_Routine
        (Test,
         Quit_Without_Output_Pending_Output_Failure_Terminates_As_Output_Failure'Access,
         "Q pending output failure terminates as output failure");
      Register_Routine
        (Test,
         Read_Next_Record_Prints_Current_When_Automatic'Access,
         "n prints current and reads next");
      Register_Routine
        (Test,
         Read_Next_Record_Output_Uses_Source_Metadata'Access,
         "n output uses source metadata before and after read");
      Register_Routine
        (Test,
         Read_Next_Record_Skips_Print_When_Automatic_Disabled'Access,
         "n honors disabled automatic output");
      Register_Routine
        (Test,
         Read_Next_Record_At_End_Terminates'Access,
         "n at EOF terminates");
      Register_Routine
        (Test,
         Read_Next_Record_At_End_Reports_Completed_Input'Access,
         "n at EOF reports completed input");
      Register_Routine
        (Test,
         Read_Next_Record_Output_Failure_Terminates_As_Output_Failure'Access,
         "n output failure terminates as output failure");
      Register_Routine
        (Test,
         Read_Next_Record_Pending_Output_Failure_Terminates_As_Output_Failure'Access,
         "n pending output failure terminates as output failure");
      Register_Routine
        (Test,
         Addressed_Read_Next_Record_Only_When_Selected'Access,
         "addressed n reads only when selected");
      Register_Routine
        (Test,
         Addressed_Append_Next_Record_Only_When_Selected'Access,
         "addressed N appends only when selected");
      Register_Routine
        (Test,
         Range_State_Persists_Across_Read_Next_Record'Access,
         "range state persists across n");
      Register_Routine
        (Test,
         Range_State_Persists_Across_Append_Next_Record'Access,
         "range state persists across N");
      Register_Routine
        (Test,
         Range_State_Persists_Across_Delete_First_Line_Restart'Access,
         "range state persists across D");
   end Register_Tests;
end Sedlib_Test_Suite.Cycle_Control;
