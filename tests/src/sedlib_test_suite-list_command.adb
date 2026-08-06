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

package body Sedlib_Test_Suite.List_Command is
   use AUnit.Assertions;
   use type Sedlib.Diagnostics.Diagnostic_Code;
   use type Sedlib.Diagnostics.Domain;
   use type Sedlib.Diagnostics.Limit_Kind;
   use type Sedlib.Diagnostics.Severity;
   use type Sedlib.Execution.Termination_Reason;
   use type Sedlib.Output.Event_Kind;
   use type Sedlib.Text.Text_Value;
   use Sedlib_Test_Suite.Support;

   overriding function Name (Test : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (Test);
   begin
      return AUnit.Format ("sedlib list command");
   end Name;

   procedure List_Pattern_Escapes_Visible_Bytes
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("l", "a" & ASCII.HT & "\" & ASCII.LF) =
           "a\t\\$" & ASCII.LF & "a" & ASCII.HT & "\" & ASCII.LF,
         "l escapes tab and backslash and appends marker");
   end List_Pattern_Escapes_Visible_Bytes;

   procedure List_Pattern_Escapes_Internal_LF
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("N;l", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a\nb$" & ASCII.LF & "a" & ASCII.LF & "b" & ASCII.LF,
         "l represents internal LF as backslash-n");
   end List_Pattern_Escapes_Internal_LF;

   procedure UTF8_List_Pattern_Keeps_Valid_Non_ASCII_Visible
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      E_Acute : constant String :=
        String'(1 => Character'Val (16#C3#), 2 => Character'Val (16#A9#));
   begin
      Assert
        (Run_UTF8 ("l", "caf" & E_Acute & ASCII.LF) =
           "caf" & E_Acute & "$" & ASCII.LF
           & "caf" & E_Acute & ASCII.LF,
         "UTF-8 l keeps valid non-ASCII scalar bytes visible");
   end UTF8_List_Pattern_Keeps_Valid_Non_ASCII_Visible;

   procedure UTF8_List_Pattern_Escapes_Invalid_Bytes
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compile_Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Run_Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Invalid_Input : constant String :=
        "a" & String'(1 => Character'Val (16#C0#)) & ASCII.LF;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source (Invalid_Input);
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Text_Mode
        (Compile_Options, Sedlib.Options.UTF8_Mode);
      Sedlib.Options.Set_UTF8_Policy
        (Compile_Options, Sedlib.Options.Treat_Invalid_As_Bytes);
      Sedlib.Options.Set_Text_Mode
        (Run_Options, Sedlib.Options.UTF8_Mode);
      Sedlib.Options.Set_UTF8_Policy
        (Run_Options, Sedlib.Options.Treat_Invalid_As_Bytes);
      Compiled := Sedlib.Compilation.Compile ("l", Compile_Options);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Run_Options,
         Result  => Result);
      Assert (Result.Succeeded, "UTF-8 l with treat-invalid policy executes");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) =
           "a\300$" & ASCII.LF & Invalid_Input,
         "UTF-8 l escapes invalid bytes deterministically");
   end UTF8_List_Pattern_Escapes_Invalid_Bytes;

   procedure List_Pattern_Output_Limit_Fails_Before_Emission
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("l");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("ab" & ASCII.LF);
      Sink : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Limits : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Options);
      Result : Sedlib.Execution.Execution_Result;
      Diag   : Sedlib.Diagnostics.Diagnostic;
   begin
      Limits.Output_Bytes := 2;
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Options.Set_Limits (Options, Limits);

      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);

      Assert
        (not Result.Succeeded,
         "bounded list-pattern construction fails at the output limit");
      Assert
        (Result.Termination = Sedlib.Execution.Limit_Exceeded,
         "bounded list-pattern construction reports limit exceeded");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Output_Limit_Exceeded,
         "list-pattern output limit reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Output_Limit_Exceeded)),
         "list-pattern output limit reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Limit_Enforcement,
         "list-pattern output limit reports limit domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "list-pattern output limit reports error severity");
      Assert
        (Diag.Limit = Sedlib.Diagnostics.Output_Bytes,
         "list-pattern output limit reports byte limit kind");
      Assert (Diag.Actual = 3, "list-pattern output limit reports actual bytes");
      Assert (Diag.Allowed = 2, "list-pattern output limit reports allowed bytes");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "bounded list-pattern failure emits no partial output");
   end List_Pattern_Output_Limit_Fails_Before_Emission;

   procedure List_Pattern_Output_Limit_Succeeds_At_Exact_Boundary
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("l");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("ab" & ASCII.LF);
      Sink : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Limits : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Options);
      Result : Sedlib.Execution.Execution_Result;
   begin
      Limits.Output_Bytes := 4;
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Options.Set_Limits (Options, Limits);

      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);

      Assert
        (Result.Succeeded,
         "bounded list-pattern construction succeeds at exact limit");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "ab$" & ASCII.LF,
         "bounded list-pattern exact limit emits complete output");
   end List_Pattern_Output_Limit_Succeeds_At_Exact_Boundary;

   procedure List_Pattern_Sink_Rejection_Fails
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("l");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("ab" & ASCII.LF);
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
         "list-pattern sink rejection fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Output_Failure,
         "list-pattern sink rejection is output failure");
      Assert (Sink.Calls = 1, "list-pattern attempts one event");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Output_Write_Failed,
         "list-pattern rejection reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Output_Write_Failed)),
         "list-pattern rejection reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Output_Processing,
         "list-pattern rejection reports output domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "list-pattern rejection reports error severity");
      Assert
        (Diag.Input_Line = 1,
         "list-pattern rejection reports input line");
      Assert
        (Diag.Instruction_Index = 0,
         "list-pattern rejection reports failing instruction index");
   end List_Pattern_Sink_Rejection_Fails;

   procedure Numeric_Address_Selects_List_Pattern
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2l", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "b$" & ASCII.LF & "b" & ASCII.LF,
         "numeric address selects l");
   end Numeric_Address_Selects_List_Pattern;

   procedure Regexp_Address_Selects_List_Pattern
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("/b/l", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "b$" & ASCII.LF & "b" & ASCII.LF,
         "regexp address selects l");
   end Regexp_Address_Selects_List_Pattern;

   procedure Regexp_Range_Selects_List_Pattern
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("/b/,/c/l",
              "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "a" & ASCII.LF
           & "b$" & ASCII.LF & "b" & ASCII.LF
           & "c$" & ASCII.LF & "c" & ASCII.LF,
         "regexp range selects l for every selected record");
   end Regexp_Range_Selects_List_Pattern;

   procedure Negated_Numeric_Address_Selects_List_Pattern
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2!l", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a$" & ASCII.LF & "a" & ASCII.LF & "b" & ASCII.LF,
         "negated numeric address selects l on other records");
   end Negated_Numeric_Address_Selects_List_Pattern;

   procedure List_Pattern_Records_Structured_Event
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("l");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.HT & "\" & ASCII.LF);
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

      Assert (Result.Succeeded, "l event recording execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "l emits one structured event when automatic output is disabled");
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Listed_Pattern,
         "l event kind is Listed_Pattern");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("a\t\\$"),
         "l event contains deterministic visible text");
      Assert (Event.Has_Terminator, "l event is terminated");
   end List_Pattern_Records_Structured_Event;

   procedure List_Pattern_After_Append_Next_Uses_Appended_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("N;l");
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

      Assert (Result.Succeeded, "N then l event recording succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "N then l records only the listed-pattern event");
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Listed_Pattern,
         "event kind is Listed_Pattern after N");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("a\nb$"),
         "listed-pattern payload includes visible internal newline");
      Assert (Event.Has_Terminator, "listed-pattern event is terminated");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         "listed-pattern event keeps source name after N");
      Assert
        (Event.Input_Line = 2,
         "listed-pattern event uses the appended logical line");
   end List_Pattern_After_Append_Next_Uses_Appended_Metadata;

   procedure List_Pattern_After_Read_Next_Uses_New_Record_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("n;l");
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

      Assert (Result.Succeeded, "n then l event recording succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "n then l records only the listed-pattern event");
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Listed_Pattern,
         "event kind is Listed_Pattern after n");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("b$"),
         "listed-pattern payload uses the record read by n");
      Assert (Event.Has_Terminator, "listed-pattern after n is terminated");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         "listed-pattern event keeps source name after n");
      Assert
        (Event.Input_Line = 2,
         "listed-pattern event uses the line read by n");
   end List_Pattern_After_Read_Next_Uses_New_Record_Metadata;

   --  POSIX has l fold long lines and show the fold as a backslash ending the
   --  line. Every figure below was taken from the reference implementation,
   --  whose output this matches byte for byte.
   procedure List_Pattern_Folds_Long_Lines
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      --  Sedlib.Pattern_Spaces is a private child, so its
      --  Default_List_Fold_Width cannot be named here. Seventy is that
      --  default, and it is what the reference implementation uses.
      Width : constant := 70;

      --  Sixty-nine columns of content fill the line, and the terminator
      --  takes the seventieth. Folding for the terminator would strand a lone
      --  $ on a line of its own.
      Exactly : constant String (1 .. Width - 1) := [others => 'x'];

      --  One more, so the content has to fold.
      Over    : constant String (1 .. Width) := [others => 'x'];

      --  An escape is one piece: with sixty-eight columns used, the two
      --  columns of \t do not fit in the one that is left, so the fold comes
      --  early rather than through the middle of the escape.
      Tight   : constant String (1 .. Width - 2) := [others => 'x'];
   begin
      Assert
        (Run ("l", Exactly & ASCII.LF) =
           Exactly & "$" & ASCII.LF & Exactly & ASCII.LF,
         "content filling the line leaves the terminator in the last column");

      Assert
        (Run ("l", Over & ASCII.LF) =
           Over (1 .. Width - 1) & "\" & ASCII.LF
           & "x$" & ASCII.LF
           & Over & ASCII.LF,
         "content past the width folds with a backslash");

      Assert
        (Run ("l", Tight & ASCII.HT & ASCII.LF) =
           Tight & "\" & ASCII.LF
           & "\t$" & ASCII.LF
           & Tight & ASCII.HT & ASCII.LF,
         "a fold never lands inside an escape");

      Assert
        (Run ("l", "a" & ASCII.NUL & Character'Val (255) & ASCII.LF) =
           "a\000\377$" & ASCII.LF
           & "a" & ASCII.NUL & Character'Val (255) & ASCII.LF,
         "a byte with no escape of its own is three octal digits");

      Assert
        (Run ("l", "a" & ASCII.BEL & ASCII.BS & ASCII.VT & ASCII.FF
                     & ASCII.CR & '\' & ASCII.LF) =
           "a\a\b\v\f\r\\$" & ASCII.LF
           & "a" & ASCII.BEL & ASCII.BS & ASCII.VT & ASCII.FF
           & ASCII.CR & '\' & ASCII.LF,
         "the escapes POSIX names are used where it names them");
   end List_Pattern_Folds_Long_Lines;

   overriding procedure Register_Tests (Test : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (Test,
         List_Pattern_Escapes_Visible_Bytes'Access,
         "l escapes visible bytes");
      Register_Routine
        (Test,
         List_Pattern_Escapes_Internal_LF'Access,
         "l escapes internal LF");
      Register_Routine
        (Test,
         UTF8_List_Pattern_Keeps_Valid_Non_ASCII_Visible'Access,
         "UTF-8 l keeps valid non-ASCII visible");
      Register_Routine
        (Test,
         UTF8_List_Pattern_Escapes_Invalid_Bytes'Access,
         "UTF-8 l escapes invalid bytes");
      Register_Routine
        (Test,
         List_Pattern_Output_Limit_Fails_Before_Emission'Access,
         "l output limit fails before emission");
      Register_Routine
        (Test,
         List_Pattern_Output_Limit_Succeeds_At_Exact_Boundary'Access,
         "l output limit succeeds at exact boundary");
      Register_Routine
        (Test,
         List_Pattern_Sink_Rejection_Fails'Access,
         "l sink rejection fails");
      Register_Routine
        (Test,
         Numeric_Address_Selects_List_Pattern'Access,
         "numeric address selects l");
      Register_Routine
        (Test,
         Regexp_Address_Selects_List_Pattern'Access,
         "regexp address selects l");
      Register_Routine
        (Test,
         Regexp_Range_Selects_List_Pattern'Access,
         "regexp range selects l");
      Register_Routine
        (Test,
         Negated_Numeric_Address_Selects_List_Pattern'Access,
         "negated numeric address selects l");
      Register_Routine
        (Test,
         List_Pattern_Records_Structured_Event'Access,
         "l records structured listed event");
      Register_Routine
        (Test,
         List_Pattern_After_Append_Next_Uses_Appended_Metadata'Access,
         "l after N uses appended metadata");
      Register_Routine
        (Test,
         List_Pattern_After_Read_Next_Uses_New_Record_Metadata'Access,
         "l after n uses new record metadata");
      Register_Routine
        (Test,
         List_Pattern_Folds_Long_Lines'Access,
         "l folds long lines and uses POSIX escapes");
   end Register_Tests;
end Sedlib_Test_Suite.List_Command;
