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

package body Sedlib_Test_Suite.Text_Commands is
   use AUnit.Assertions;
   use type Sedlib.Diagnostics.Diagnostic_Code;
   use type Sedlib.Diagnostics.Domain;
   use type Sedlib.Diagnostics.Severity;
   use type Sedlib.Execution.Termination_Reason;
   use type Sedlib.Output.Event_Kind;
   use type Sedlib.Text.Text_Value;
   use Sedlib_Test_Suite.Support;

   overriding function Name (Test : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (Test);
   begin
      return AUnit.Format ("sedlib text commands");
   end Name;

   procedure Execute_With_Recording
     (Script : String;
      Input  : String;
      Sink   : in out Sedlib.Output.Strings.String_Sink)
   is
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile (Script);
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source (Input, "records");
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Assert
        (Sedlib.Compilation.Succeeded (Compiled),
         "script compiles: " & Script);
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (Result.Succeeded, "execution succeeds: " & Script);
   end Execute_With_Recording;

   procedure Assert_Recorded_Event
     (Sink       : Sedlib.Output.Strings.String_Sink;
      Kind       : Sedlib.Output.Event_Kind;
      Text       : String;
      Terminated : Boolean;
      Label      : String)
   is
      Event : Sedlib.Output.Output_Event;
   begin
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         Label & " records one event");
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert (Event.Kind = Kind, Label & " kind");
      Assert (Event.Text = Sedlib.Text.To_Text (Text), Label & " text");
      Assert (Event.Has_Terminator = Terminated, Label & " terminator");
      Assert (Event.Input_Line = 1, Label & " input line");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         Label & " source name metadata");
   end Assert_Recorded_Event;

   procedure Text_Operand_Limit_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Compile_Options);
   begin
      Limits.Text_Operand_Bytes := 1;
      Assert
        (not Compile_Succeeds ("a ab", Limits),
         "text operand limit is enforced");
   end Text_Operand_Limit_Fails_Compile;

   procedure Insert_Text_Emits_Immediately
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("i before", "a" & ASCII.LF) =
           "before" & ASCII.LF & "a" & ASCII.LF,
         "i emits text before automatic output");
   end Insert_Text_Emits_Immediately;

   procedure Insert_Text_Ignores_Automatic_Output_Setting
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("i before", "a" & ASCII.LF, False) = "before" & ASCII.LF,
         "i emits even when automatic output is disabled");
   end Insert_Text_Ignores_Automatic_Output_Setting;

   procedure Insert_Text_Records_Structured_Event
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Sink : Sedlib.Output.Strings.String_Sink;
   begin
      Execute_With_Recording ("i before", "a" & ASCII.LF, Sink);
      Assert_Recorded_Event
        (Sink, Sedlib.Output.Inserted_Text, "before", True, "insert text");
   end Insert_Text_Records_Structured_Event;

   procedure Numeric_Address_Selects_Insert_Text
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2i before", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "before" & ASCII.LF & "b" & ASCII.LF,
         "numeric address selects i");
   end Numeric_Address_Selects_Insert_Text;

   procedure Regexp_Address_Selects_Insert_Text
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("/b/i before", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "before" & ASCII.LF & "b" & ASCII.LF,
         "regexp address selects i");
   end Regexp_Address_Selects_Insert_Text;

   procedure Negated_Numeric_Address_Selects_Insert_Text
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2!i before", "a" & ASCII.LF & "b" & ASCII.LF) =
           "before" & ASCII.LF & "a" & ASCII.LF & "b" & ASCII.LF,
         "negated numeric address selects i on other records");
   end Negated_Numeric_Address_Selects_Insert_Text;

   procedure Insert_Text_Sink_Rejection_Fails
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("i before");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink   : Rejecting_Sink;
      Result : Sedlib.Execution.Execution_Result;
      Diag   : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert
        (not Result.Succeeded,
         "insert sink rejection fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Output_Failure,
         "insert sink rejection is output failure");
      Assert (Sink.Calls = 1, "insert attempts one event");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Output_Write_Failed,
         "insert rejection reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Output_Write_Failed)),
         "insert rejection reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Output_Processing,
         "insert rejection reports output domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "insert rejection reports error severity");
      Assert (Diag.Input_Line = 1, "insert rejection reports input line");
      Assert
        (Diag.Instruction_Index = 0,
         "insert rejection reports failing instruction index");
   end Insert_Text_Sink_Rejection_Fails;

   procedure Insert_Text_After_Read_Next_Uses_New_Record_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("n;i before");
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

      Assert (Result.Succeeded, "insert after n execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "insert after n records one inserted event");
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Inserted_Text,
         "insert after n event kind");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("before"),
         "insert after n event payload");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         "insert after n keeps new record source name");
      Assert
        (Event.Input_Line = 2,
         "insert after n uses the line read by n");
   end Insert_Text_After_Read_Next_Uses_New_Record_Metadata;

   procedure Insert_Text_After_Append_Next_Uses_Appended_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("N;i before");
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

      Assert (Result.Succeeded, "insert after N execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "insert after N records one inserted event");
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Inserted_Text,
         "insert after N event kind");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("before"),
         "insert after N event payload");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         "insert after N keeps appended record source name");
      Assert
        (Event.Input_Line = 2,
         "insert after N uses the appended logical line");
   end Insert_Text_After_Append_Next_Uses_Appended_Metadata;

   procedure Append_Text_Flushes_After_Automatic_Output
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("a after", "a" & ASCII.LF) =
           "a" & ASCII.LF & "after" & ASCII.LF,
         "a flushes after automatic output");
   end Append_Text_Flushes_After_Automatic_Output;

   procedure Append_Text_Records_Deferred_Structured_Event
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Sink : Sedlib.Output.Strings.String_Sink;
   begin
      Execute_With_Recording ("a after", "a" & ASCII.LF, Sink);
      Assert_Recorded_Event
        (Sink, Sedlib.Output.Appended_Text, "after", True, "append text");
   end Append_Text_Records_Deferred_Structured_Event;

   procedure Append_Text_Flushes_After_Delete
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("a after;d", "a" & ASCII.LF) = "after" & ASCII.LF,
         "d suppresses automatic output but flushes pending append events");
   end Append_Text_Flushes_After_Delete;

   procedure Append_Text_Flushes_Before_N_Read
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("a after;n;p", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "after" & ASCII.LF & "b" & ASCII.LF
           & "b" & ASCII.LF,
         "n flushes pending append events before reading the next record");
   end Append_Text_Flushes_Before_N_Read;

   procedure Append_Text_After_Read_Next_Uses_New_Record_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("n;a after");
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

      Assert (Result.Succeeded, "append after n execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "append after n records one deferred event");
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Appended_Text,
         "append after n event kind");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("after"),
         "append after n event payload");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         "append after n keeps new record source name");
      Assert
        (Event.Input_Line = 2,
         "append after n uses the line read by n");
   end Append_Text_After_Read_Next_Uses_New_Record_Metadata;

   procedure Append_Text_After_Append_Next_Uses_Appended_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("N;a after");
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

      Assert (Result.Succeeded, "append after N execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "append after N records one deferred event");
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Appended_Text,
         "append after N event kind");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("after"),
         "append after N event payload");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         "append after N keeps appended record source name");
      Assert
        (Event.Input_Line = 2,
         "append after N uses the appended logical line");
   end Append_Text_After_Append_Next_Uses_Appended_Metadata;

   procedure Append_Text_Flushes_On_Quit
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("a after;q", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "after" & ASCII.LF,
         "q flushes pending append events before terminating");
   end Append_Text_Flushes_On_Quit;

   procedure Numeric_Address_Selects_Append_Text
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2a after", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "b" & ASCII.LF & "after" & ASCII.LF,
         "numeric address selects a");
   end Numeric_Address_Selects_Append_Text;

   procedure Regexp_Address_Selects_Append_Text
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("/b/a after", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "b" & ASCII.LF & "after" & ASCII.LF,
         "regexp address selects a");
   end Regexp_Address_Selects_Append_Text;

   procedure Negated_Regexp_Address_Selects_Append_Text
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("/b/!a after", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "after" & ASCII.LF & "b" & ASCII.LF,
         "negated regexp address selects a on nonmatching records");
   end Negated_Regexp_Address_Selects_Append_Text;

   procedure Append_Text_Normal_Fallthrough_Sink_Rejection_Fails
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("a after");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink    : Rejecting_Sink;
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
      Assert
        (not Result.Succeeded,
         "append normal fallthrough sink rejection fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Output_Failure,
         "append normal fallthrough sink rejection is output failure");
      Assert (Sink.Calls = 1, "append normal fallthrough emits one event");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Output_Write_Failed,
         "append normal fallthrough rejection reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Output_Write_Failed)),
         "append normal fallthrough rejection reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Output_Processing,
         "append normal fallthrough rejection reports output domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "append normal fallthrough rejection reports error severity");
      Assert
        (Diag.Input_Line = 1,
         "append normal fallthrough rejection reports input line");
      Assert
        (Diag.Instruction_Index = 0,
         "append normal fallthrough rejection reports failing instruction index");
   end Append_Text_Normal_Fallthrough_Sink_Rejection_Fails;

   procedure Change_Text_Replaces_Selected_Cycle_Output
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("c changed", "a" & ASCII.LF & "b" & ASCII.LF) =
           "changed" & ASCII.LF & "changed" & ASCII.LF,
         "c emits changed text and suppresses automatic pattern output");
   end Change_Text_Replaces_Selected_Cycle_Output;

   procedure Change_Text_Records_Structured_Event
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Sink : Sedlib.Output.Strings.String_Sink;
   begin
      Execute_With_Recording ("c changed", "a" & ASCII.LF, Sink);
      Assert_Recorded_Event
        (Sink, Sedlib.Output.Changed_Text, "changed", True, "change text");
   end Change_Text_Records_Structured_Event;

   procedure Change_Text_After_Append_Next_Uses_Appended_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("N;c changed");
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

      Assert (Result.Succeeded, "change after N execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "change after N records one changed event");
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Changed_Text,
         "change after N event kind");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("changed"),
         "change after N event payload");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         "change after N keeps appended record source name");
      Assert
        (Event.Input_Line = 2,
         "change after N uses appended line metadata");
   end Change_Text_After_Append_Next_Uses_Appended_Metadata;

   procedure Change_Text_After_Read_Next_Uses_New_Record_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("n;c changed");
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

      Assert (Result.Succeeded, "change after n execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "change after n records one changed event");
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Changed_Text,
         "change after n event kind");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("changed"),
         "change after n event payload");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         "change after n keeps new record source name");
      Assert
        (Event.Input_Line = 2,
         "change after n uses the line read by n");
   end Change_Text_After_Read_Next_Uses_New_Record_Metadata;

   procedure Numeric_Address_Selects_Change_Text
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2c changed", "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "a" & ASCII.LF & "changed" & ASCII.LF & "c" & ASCII.LF,
         "numeric address selects c");
   end Numeric_Address_Selects_Change_Text;

   procedure Regexp_Address_Selects_Change_Text
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("/b/c changed",
              "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "a" & ASCII.LF & "changed" & ASCII.LF & "c" & ASCII.LF,
         "regexp address selects c");
   end Regexp_Address_Selects_Change_Text;

   procedure Negated_Numeric_Address_Selects_Change_Text
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2!c changed",
              "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "changed" & ASCII.LF & "b" & ASCII.LF & "changed" & ASCII.LF,
         "negated numeric address selects c on other records");
   end Negated_Numeric_Address_Selects_Change_Text;

   procedure Change_Text_Sink_Rejection_Fails
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("c changed");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink   : Rejecting_Sink;
      Result : Sedlib.Execution.Execution_Result;
      Diag   : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert
        (not Result.Succeeded,
         "change sink rejection fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Output_Failure,
         "change sink rejection is output failure");
      Assert (Sink.Calls = 1, "change attempts one event");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Output_Write_Failed,
         "change rejection reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Output_Write_Failed)),
         "change rejection reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Output_Processing,
         "change rejection reports output domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "change rejection reports error severity");
      Assert (Diag.Input_Line = 1, "change rejection reports input line");
      Assert
        (Diag.Instruction_Index = 0,
         "change rejection reports failing instruction index");
   end Change_Text_Sink_Rejection_Fails;

   procedure Change_Text_Flushes_Pending_Appends
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("a after;c changed", "a" & ASCII.LF) =
           "changed" & ASCII.LF & "after" & ASCII.LF,
         "c flushes already pending append events after changed text");
   end Change_Text_Flushes_Pending_Appends;

   procedure Change_Text_Range_Emits_Once_When_Range_Ends
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2,3c changed",
              "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF
              & "d" & ASCII.LF) =
           "a" & ASCII.LF & "changed" & ASCII.LF & "d" & ASCII.LF,
         "range-addressed c emits replacement once when the range ends");
   end Change_Text_Range_Emits_Once_When_Range_Ends;

   procedure Change_Text_Range_Sink_Rejection_Fails_When_Range_Ends
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("1,2c changed");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          ("a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF);
      Sink   : Rejecting_Sink;
      Result : Sedlib.Execution.Execution_Result;
      Diag   : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert
        (not Result.Succeeded,
         "range change sink rejection fails when range ends");
      Assert
        (Result.Termination = Sedlib.Execution.Output_Failure,
         "range change sink rejection is output failure");
      Assert (Sink.Calls = 1, "range change attempts one changed event");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Output_Write_Failed,
         "range change rejection reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Output_Write_Failed)),
         "range change rejection reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Output_Processing,
         "range change rejection reports output domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "range change rejection reports error severity");
      Assert
        (Diag.Input_Line = 2,
         "range change rejection reports ending input line");
      Assert
        (Diag.Instruction_Index = 0,
         "range change rejection reports failing instruction index");
   end Change_Text_Range_Sink_Rejection_Fails_When_Range_Ends;

   procedure Change_Text_Regexp_Range_Emits_Once_When_Range_Ends
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("/b/,/c/c changed",
              "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF
              & "d" & ASCII.LF) =
           "a" & ASCII.LF & "changed" & ASCII.LF & "d" & ASCII.LF,
         "regexp range-addressed c emits replacement once when the range ends");
   end Change_Text_Regexp_Range_Emits_Once_When_Range_Ends;

   procedure Change_Text_Range_Emits_Once_At_End_Of_Input
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2,/z/c changed",
              "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "a" & ASCII.LF & "changed" & ASCII.LF,
         "active range-addressed c emits once at end of input");
   end Change_Text_Range_Emits_Once_At_End_Of_Input;

   procedure Change_Text_Range_Sink_Rejection_Fails_At_End_Of_Input
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("1,/z/c changed");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF & "b" & ASCII.LF);
      Sink   : Rejecting_Sink;
      Result : Sedlib.Execution.Execution_Result;
      Diag   : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert
        (not Result.Succeeded,
         "active range change sink rejection fails at end of input");
      Assert
        (Result.Termination = Sedlib.Execution.Output_Failure,
         "active range change sink rejection is output failure");
      Assert (Sink.Calls = 1, "active range change attempts one changed event");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Output_Write_Failed,
         "active range change rejection reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Output_Write_Failed)),
         "active range change rejection reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Output_Processing,
         "active range change rejection reports output domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "active range change rejection reports error severity");
      Assert
        (Diag.Input_Line = 2,
         "active range change rejection reports final input line");
      Assert
        (Diag.Instruction_Index = 0,
         "active range change rejection reports failing instruction index");
   end Change_Text_Range_Sink_Rejection_Fails_At_End_Of_Input;

   --  POSIX writes a, i and c as a backslash ending the line followed by the
   --  text on the lines after it. These cases pin that form, which is the only
   --  one POSIX defines; the single-line form remains supported as well.

   procedure Append_Text_Accepts_Posix_Multiline_Form
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("a\" & ASCII.LF & "after", "a" & ASCII.LF) =
           "a" & ASCII.LF & "after" & ASCII.LF,
         "a accepts the POSIX multiline form");
   end Append_Text_Accepts_Posix_Multiline_Form;

   procedure Insert_Text_Accepts_Posix_Multiline_Form
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("i\" & ASCII.LF & "before", "a" & ASCII.LF) =
           "before" & ASCII.LF & "a" & ASCII.LF,
         "i accepts the POSIX multiline form");
   end Insert_Text_Accepts_Posix_Multiline_Form;

   procedure Change_Text_Accepts_Posix_Multiline_Form
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("c\" & ASCII.LF & "changed", "a" & ASCII.LF) =
           "changed" & ASCII.LF,
         "c accepts the POSIX multiline form");
   end Change_Text_Accepts_Posix_Multiline_Form;

   procedure Text_Operand_Keeps_Escaped_Newlines
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      --  An embedded newline is written as a backslash before the newline and
      --  stays in the operand; the backslash itself is removed.
      Assert
        (Run ("a\" & ASCII.LF & "one\" & ASCII.LF & "two", "a" & ASCII.LF) =
           "a" & ASCII.LF & "one" & ASCII.LF & "two" & ASCII.LF,
         "multiline text operand keeps escaped newlines");
   end Text_Operand_Keeps_Escaped_Newlines;

   procedure Text_Operand_Removes_Other_Backslashes
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("a\" & ASCII.LF & "a\tb", "x" & ASCII.LF) =
           "x" & ASCII.LF & "atb" & ASCII.LF,
         "multiline text operand takes escaped characters literally");
   end Text_Operand_Removes_Other_Backslashes;

   procedure Text_Command_Ends_At_Unescaped_Newline
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      --  The command after the text must still be parsed as a command.
      Assert
        (Run ("a\" & ASCII.LF & "after" & ASCII.LF & "d", "x" & ASCII.LF) =
           "after" & ASCII.LF,
         "multiline text ends at the first unescaped newline");
   end Text_Command_Ends_At_Unescaped_Newline;

   procedure Text_Command_Without_Operand_Fails
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (not Compile_Succeeds ("a\"),
         "a with a backslash and no text fails to compile");
   end Text_Command_Without_Operand_Fails;

   overriding procedure Register_Tests (Test : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (Test,
         Text_Operand_Limit_Fails_Compile'Access,
         "text operand limit fails compile");
      Register_Routine
        (Test,
         Insert_Text_Emits_Immediately'Access,
         "i emits immediately");
      Register_Routine
        (Test,
         Insert_Text_Ignores_Automatic_Output_Setting'Access,
         "i ignores automatic output setting");
      Register_Routine
        (Test,
         Insert_Text_Records_Structured_Event'Access,
         "i records structured inserted event");
      Register_Routine
        (Test,
         Numeric_Address_Selects_Insert_Text'Access,
         "numeric address selects i");
      Register_Routine
        (Test,
         Regexp_Address_Selects_Insert_Text'Access,
         "regexp address selects i");
      Register_Routine
        (Test,
         Negated_Numeric_Address_Selects_Insert_Text'Access,
         "negated numeric address selects i");
      Register_Routine
        (Test,
         Insert_Text_Sink_Rejection_Fails'Access,
         "insert sink rejection fails");
      Register_Routine
        (Test,
         Insert_Text_After_Read_Next_Uses_New_Record_Metadata'Access,
         "i after n uses new record metadata");
      Register_Routine
        (Test,
         Insert_Text_After_Append_Next_Uses_Appended_Metadata'Access,
         "i after N uses appended metadata");
      Register_Routine
        (Test,
         Append_Text_Flushes_After_Automatic_Output'Access,
         "a flushes after automatic output");
      Register_Routine
        (Test,
         Append_Text_Records_Deferred_Structured_Event'Access,
         "a records structured appended event");
      Register_Routine
        (Test,
         Append_Text_Flushes_After_Delete'Access,
         "a flushes after d");
      Register_Routine
        (Test,
         Append_Text_Flushes_Before_N_Read'Access,
         "a flushes before n read");
      Register_Routine
        (Test,
         Append_Text_After_Read_Next_Uses_New_Record_Metadata'Access,
         "a after n uses new record metadata");
      Register_Routine
        (Test,
         Append_Text_After_Append_Next_Uses_Appended_Metadata'Access,
         "a after N uses appended metadata");
      Register_Routine
        (Test,
         Append_Text_Flushes_On_Quit'Access,
         "a flushes on q");
      Register_Routine
        (Test,
         Numeric_Address_Selects_Append_Text'Access,
         "numeric address selects a");
      Register_Routine
        (Test,
         Regexp_Address_Selects_Append_Text'Access,
         "regexp address selects a");
      Register_Routine
        (Test,
         Negated_Regexp_Address_Selects_Append_Text'Access,
         "negated regexp address selects a");
      Register_Routine
        (Test,
         Append_Text_Normal_Fallthrough_Sink_Rejection_Fails'Access,
         "append normal fallthrough sink rejection fails");
      Register_Routine
        (Test,
         Change_Text_Replaces_Selected_Cycle_Output'Access,
         "c emits changed text");
      Register_Routine
        (Test,
         Change_Text_Records_Structured_Event'Access,
         "c records structured changed event");
      Register_Routine
        (Test,
         Change_Text_After_Append_Next_Uses_Appended_Metadata'Access,
         "c after N uses appended metadata");
      Register_Routine
        (Test,
         Change_Text_After_Read_Next_Uses_New_Record_Metadata'Access,
         "c after n uses new record metadata");
      Register_Routine
        (Test,
         Numeric_Address_Selects_Change_Text'Access,
         "numeric address selects c");
      Register_Routine
        (Test,
         Regexp_Address_Selects_Change_Text'Access,
         "regexp address selects c");
      Register_Routine
        (Test,
         Negated_Numeric_Address_Selects_Change_Text'Access,
         "negated numeric address selects c");
      Register_Routine
        (Test,
         Change_Text_Sink_Rejection_Fails'Access,
         "change sink rejection fails");
      Register_Routine
        (Test,
         Change_Text_Flushes_Pending_Appends'Access,
         "c flushes pending appends");
      Register_Routine
        (Test,
         Change_Text_Range_Emits_Once_When_Range_Ends'Access,
         "range c emits once when range ends");
      Register_Routine
        (Test,
         Change_Text_Range_Sink_Rejection_Fails_When_Range_Ends'Access,
         "range c sink rejection fails when range ends");
      Register_Routine
        (Test,
         Change_Text_Regexp_Range_Emits_Once_When_Range_Ends'Access,
         "regexp range c emits once when range ends");
      Register_Routine
        (Test,
         Change_Text_Range_Emits_Once_At_End_Of_Input'Access,
         "range c emits once at end of input");
      Register_Routine
        (Test,
         Change_Text_Range_Sink_Rejection_Fails_At_End_Of_Input'Access,
         "range c sink rejection fails at end of input");
      Register_Routine
        (Test,
         Append_Text_Accepts_Posix_Multiline_Form'Access,
         "a accepts the POSIX multiline form");
      Register_Routine
        (Test,
         Insert_Text_Accepts_Posix_Multiline_Form'Access,
         "i accepts the POSIX multiline form");
      Register_Routine
        (Test,
         Change_Text_Accepts_Posix_Multiline_Form'Access,
         "c accepts the POSIX multiline form");
      Register_Routine
        (Test,
         Text_Operand_Keeps_Escaped_Newlines'Access,
         "multiline text operand keeps escaped newlines");
      Register_Routine
        (Test,
         Text_Operand_Removes_Other_Backslashes'Access,
         "multiline text operand takes escaped characters literally");
      Register_Routine
        (Test,
         Text_Command_Ends_At_Unescaped_Newline'Access,
         "multiline text ends at the first unescaped newline");
      Register_Routine
        (Test,
         Text_Command_Without_Operand_Fails'Access,
         "a with a backslash and no text fails to compile");
   end Register_Tests;
end Sedlib_Test_Suite.Text_Commands;
