with AUnit.Assertions;
with Sedlib.Compilation;
with Sedlib.Diagnostics;
with Sedlib.Execution;
with Sedlib.Input.Strings;
with Sedlib.Options;
with Sedlib.Output;
with Sedlib.Output.Strings;
with Sedlib.Resources;
with Sedlib.Text;
with Sedlib_Test_Suite.Support;

package body Sedlib_Test_Suite.Substitution is
   use AUnit.Assertions;
   use type Sedlib.Diagnostics.Diagnostic_Code;
   use type Sedlib.Diagnostics.Domain;
   use type Sedlib.Diagnostics.Limit_Kind;
   use type Sedlib.Diagnostics.Severity;
   use type Sedlib.Execution.Termination_Reason;
   use type Sedlib.Output.Event_Kind;
   use type Sedlib.Resources.Provider_Status;
   use type Sedlib.Text.Text_Value;
   use Sedlib_Test_Suite.Support;

   type Write_Status_Provider is new Sedlib.Resources.Resource_Provider with record
      Status : Sedlib.Resources.Provider_Status :=
        Sedlib.Resources.Resource_Success;
   end record;

   overriding function Read_All
     (Provider : in out Write_Status_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result;

   overriding function Read_Record
     (Provider : in out Write_Status_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result;

   overriding function Write_All
     (Provider       : in out Write_Status_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result;

   overriding function Write_First_Line
     (Provider       : in out Write_Status_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result;

   overriding function Read_All
     (Provider : in out Write_Status_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result
   is
      pragma Unreferenced (Provider, Name);
   begin
      return
        (Status         => Sedlib.Resources.Resource_Success,
         Text           => Sedlib.Text.Empty_Text,
         Has_Terminator => False,
         Diagnostic     => <>);
   end Read_All;

   overriding function Read_Record
     (Provider : in out Write_Status_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result is
   begin
      return Read_All (Provider, Name);
   end Read_Record;

   overriding function Write_All
     (Provider       : in out Write_Status_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result
   is
      pragma Unreferenced (Name, Text, Has_Terminator);
   begin
      if Provider.Status = Sedlib.Resources.Resource_Success then
         return (Status => Sedlib.Resources.Resource_Success, others => <>);
      end if;

      return
        (Status     => Provider.Status,
         Diagnostic =>
           Sedlib.Diagnostics.Make
             (Sedlib.Diagnostics.Resource_Write_Failed,
              Sedlib.Diagnostics.Error,
              Sedlib.Diagnostics.Resource_Access),
         others => <>);
   end Write_All;

   overriding function Write_First_Line
     (Provider       : in out Write_Status_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result is
   begin
      return Write_All (Provider, Name, Text, Has_Terminator);
   end Write_First_Line;

   overriding function Name (Test : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (Test);
   begin
      return AUnit.Format ("sedlib substitution");
   end Name;

   procedure Substitution_Replaces_First_Match
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/two/2/", "one two two" & ASCII.LF) =
           "one 2 two" & ASCII.LF,
         "s replaces first match");
   end Substitution_Replaces_First_Match;

   procedure Substitution_Global_And_Print_Flag
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/two/2/gp", "one two two" & ASCII.LF) =
           "one 2 2" & ASCII.LF & "one 2 2" & ASCII.LF,
         "s///gp prints changed pattern then automatic output");
   end Substitution_Global_And_Print_Flag;

   procedure Substitution_Print_Flag_Uses_Selected_Source_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("s/a/A/p");
      Source   : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF, "records");
      Sink     : Sedlib.Output.Strings.String_Sink;
      Options  : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result   : Sedlib.Execution.Execution_Result;
      Event    : Sedlib.Output.Output_Event;
   begin
      Assert (Compiled.Succeeded, "substitution p metadata program compiles");
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);

      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);

      Assert (Result.Succeeded, "substitution p metadata execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "substitution p emits one explicit event");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Explicit_Print,
         "substitution p event kind is explicit print");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("A"),
         "substitution p event contains replaced text");
      Assert
        (Event.Has_Terminator,
         "substitution p preserves selected terminator metadata");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         "substitution p uses selected source metadata");
      Assert
        (Event.Input_Line = 1,
         "substitution p uses selected input line");
   end Substitution_Print_Flag_Uses_Selected_Source_Metadata;

   procedure Substitution_Print_Flag_After_Read_Next_Uses_New_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("n;s/b/B/p");
      Source   : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          ("a" & ASCII.LF & "b" & ASCII.LF, "records");
      Sink     : Sedlib.Output.Strings.String_Sink;
      Options  : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result   : Sedlib.Execution.Execution_Result;
      Event    : Sedlib.Output.Output_Event;
   begin
      Assert (Compiled.Succeeded, "substitution p after n program compiles");
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);

      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);

      Assert (Result.Succeeded, "substitution p after n execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "substitution p after n emits one explicit event");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Explicit_Print,
         "substitution p after n event kind is explicit print");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("B"),
         "substitution p after n contains replaced text");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         "substitution p after n uses newly read source metadata");
      Assert
        (Event.Input_Line = 2,
         "substitution p after n uses newly read input line");
   end Substitution_Print_Flag_After_Read_Next_Uses_New_Metadata;

   procedure Substitution_Print_Flag_After_Append_Next_Uses_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("N;s/b/B/p");
      Source   : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          ("a" & ASCII.LF & "b" & ASCII.LF, "records");
      Sink     : Sedlib.Output.Strings.String_Sink;
      Options  : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result   : Sedlib.Execution.Execution_Result;
      Event    : Sedlib.Output.Output_Event;
   begin
      Assert (Compiled.Succeeded, "substitution p after N program compiles");
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);

      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);

      Assert (Result.Succeeded, "substitution p after N execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "substitution p after N emits one explicit event");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Explicit_Print,
         "substitution p after N event kind is explicit print");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("a" & ASCII.LF & "B"),
         "substitution p after N contains multiline replaced text");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         "substitution p after N uses appended source metadata");
      Assert
        (Event.Input_Line = 2,
         "substitution p after N uses appended input line");
   end Substitution_Print_Flag_After_Append_Next_Uses_Metadata;

   procedure Substitution_Whole_Match_Ampersand
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/two/[&]/", "one two" & ASCII.LF) =
           "one [two]" & ASCII.LF,
         "& maps to regexp whole-match replacement");
   end Substitution_Whole_Match_Ampersand;

   procedure Substitution_Escaped_Ampersand_Is_Literal
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/a/\&/", "a" & ASCII.LF) = "&" & ASCII.LF,
         "escaped ampersand remains a literal replacement byte");
   end Substitution_Escaped_Ampersand_Is_Literal;

   procedure Substitution_Escaped_Delimiter_In_Expression_And_Replacement
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s|a\|b|x\|y|", "a|b" & ASCII.LF) = "x|y" & ASCII.LF,
         "escaped delimiters are literal in expression and replacement");
   end Substitution_Escaped_Delimiter_In_Expression_And_Replacement;

   procedure Substitution_Escaped_Backslash_Is_Literal
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Backslash : constant String := String'(1 => Character'Val (16#5C#));
   begin
      Assert
        (Run ("s/a/\\/", "a" & ASCII.LF) = Backslash & ASCII.LF,
         "escaped backslash remains one literal replacement byte");
   end Substitution_Escaped_Backslash_Is_Literal;

   procedure Substitution_Numbered_Captures_Are_Expanded
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/([a-z]+)([0-9]+)/\2-\1/", "ab42" & ASCII.LF) =
           "42-ab" & ASCII.LF,
         "numbered capture references are expanded by the regexp adapter");
   end Substitution_Numbered_Captures_Are_Expanded;

   procedure Substitution_Case_Conversion_Upper_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/([a-z]+)/\U\1\E/", "abc" & ASCII.LF) =
           "ABC" & ASCII.LF,
         "replacement inherits regexp uppercase span conversion");
   end Substitution_Case_Conversion_Upper_Span;

   procedure Substitution_Case_Conversion_Lower_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/([A-Z]+)/\L\1\E/", "ABC" & ASCII.LF) =
           "abc" & ASCII.LF,
         "replacement inherits regexp lowercase span conversion");
   end Substitution_Case_Conversion_Lower_Span;

   procedure Substitution_Case_Conversion_Single_Characters
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/([a-z]+) ([A-Z]+)/\u\1 \l\2/", "abc DEF" & ASCII.LF) =
           "Abc dEF" & ASCII.LF,
         "replacement inherits regexp single-character case conversions");
   end Substitution_Case_Conversion_Single_Characters;

   procedure Substitution_Replaces_Exact_Occurrence
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/a/A/2", "aaa" & ASCII.LF) = "aAa" & ASCII.LF,
         "numeric substitution flag replaces only the selected occurrence");
   end Substitution_Replaces_Exact_Occurrence;

   procedure Substitution_Replaces_Occurrence_And_Later_Global
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/a/A/2g", "aaaa" & ASCII.LF) = "aAAA" & ASCII.LF,
         "numeric plus g replaces the selected occurrence and later matches");
   end Substitution_Replaces_Occurrence_And_Later_Global;

   procedure Substitution_Numbered_No_Selected_Match_Does_Not_Enable_T
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/a/A/3;t hit;s/a/b/g;:hit", "aa" & ASCII.LF) =
           "bb" & ASCII.LF,
         "unreached occurrence number does not set substitution-success state");
   end Substitution_Numbered_No_Selected_Match_Does_Not_Enable_T;

   procedure Substitution_Zero_Length_Empty_Pattern_Space
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/^/X/g", String'(1 => ASCII.LF)) = "X" & ASCII.LF,
         "zero-length substitution handles an empty pattern space");
   end Substitution_Zero_Length_Empty_Pattern_Space;

   procedure Substitution_Zero_Length_Start_Of_String
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/^/X/", "ab" & ASCII.LF) = "Xab" & ASCII.LF,
         "zero-length substitution handles start-of-string matches");
   end Substitution_Zero_Length_Start_Of_String;

   procedure Substitution_Zero_Length_End_Of_String
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/$/X/", "ab" & ASCII.LF) = "abX" & ASCII.LF,
         "zero-length substitution handles end-of-string matches");
   end Substitution_Zero_Length_End_Of_String;

   procedure Substitution_Zero_Length_Global_Adjacent_Positions
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/(?=.)/X/g", "ab" & ASCII.LF) = "XaXb" & ASCII.LF,
         "global zero-length substitution handles adjacent positions");
   end Substitution_Zero_Length_Global_Adjacent_Positions;

   procedure Substitution_Zero_Length_Numbered_Plus_Global
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/(?=.)/X/2g", "abc" & ASCII.LF) = "aXbXc" & ASCII.LF,
         "numbered plus global zero-length substitution starts at occurrence N");
   end Substitution_Zero_Length_Numbered_Plus_Global;

   procedure UTF8_Substitution_Zero_Length_Global_Adjacent_Scalars
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      E_Acute : constant String :=
        String'(1 => Character'Val (16#C3#), 2 => Character'Val (16#A9#));
   begin
      Assert
        (Run_UTF8 ("s/(?=.)/X/g", E_Acute & "a" & ASCII.LF) =
           "X" & E_Acute & "Xa" & ASCII.LF,
         "UTF-8 global zero-length substitution advances by scalar");
   end UTF8_Substitution_Zero_Length_Global_Adjacent_Scalars;

   procedure Substitution_Default_Is_Case_Sensitive
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/a/X/", "A" & ASCII.LF) = "A" & ASCII.LF,
         "ordinary substitution matching is case-sensitive");
   end Substitution_Default_Is_Case_Sensitive;

   procedure Substitution_Extended_I_Flag_Is_Case_Insensitive
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run_Extended ("s/a/X/I", "A" & ASCII.LF) = "X" & ASCII.LF,
         "extended I flag enables case-insensitive matching");
   end Substitution_Extended_I_Flag_Is_Case_Insensitive;

   procedure Substitution_Extended_Lowercase_I_Flag_Case_Insensitive
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run_Extended ("s/a/X/i", "A" & ASCII.LF) = "X" & ASCII.LF,
         "extended i flag enables case-insensitive matching");
   end Substitution_Extended_Lowercase_I_Flag_Case_Insensitive;

   procedure Substitution_Case_Insensitive_Flag_Portable_Fails
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (not Compile_Succeeds ("s/a/X/i"),
         "case-insensitive substitution flags are rejected in portable mode");
   end Substitution_Case_Insensitive_Flag_Portable_Fails;

   procedure Substitution_Extended_Named_Capture_Replacement
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run_Extended
           ("s/(?<word>[a-z]+)/[\k<word>]/",
            "abc" & ASCII.LF) =
         "[abc]" & ASCII.LF,
         "extended substitution replacement supports regexp named captures");
   end Substitution_Extended_Named_Capture_Replacement;

   procedure Substitution_Named_Capture_Replacement_Portable_Fails
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (not Compile_Succeeds ("s/(?<word>[a-z]+)/\k<word>/"),
         "named capture replacement syntax is rejected in portable mode");
   end Substitution_Named_Capture_Replacement_Portable_Fails;

   procedure UTF8_Substitution_Numbered_Zero_Length_Advances_By_Scalar
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      E_Acute : constant String :=
        String'(1 => Character'Val (16#C3#), 2 => Character'Val (16#A9#));
   begin
      Assert
        (Run_UTF8 ("s/(?=.)/X/2g", E_Acute & "a" & ASCII.LF) =
           E_Acute & "Xa" & ASCII.LF,
         "numbered UTF-8 zero-length substitution advances by scalar");
   end UTF8_Substitution_Numbered_Zero_Length_Advances_By_Scalar;

   procedure Substitution_Regexp_Step_Limit_Fails
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("s/a/A/");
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
      Limits.Regexp_Steps := 0;
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (not Result.Succeeded, "regexp step limit fails substitution");
      Assert
        (Result.Termination = Sedlib.Execution.Limit_Exceeded,
         "regexp step limit terminates with limit exceeded");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Regexp_Match_Limit_Exceeded,
         "regexp step limit reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Regexp_Match_Limit_Exceeded)),
         "regexp step limit reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Limit_Enforcement,
         "regexp step limit reports limit domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "regexp step limit reports error severity");
      Assert
        (Diag.Limit = Sedlib.Diagnostics.Regexp_Execution,
         "regexp step limit reports regexp execution limit kind");
   end Substitution_Regexp_Step_Limit_Fails;

   procedure Cancellation_During_Numbered_Substitution_Iteration
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Calls : constant Natural_Access := new Natural'(0);
      Cancellation : aliased Counting_Cancellation :=
        (Calls => Calls, Cancel_After => 4);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("s/(?=.)/X/99");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("aaaaaaaaaa" & ASCII.LF);
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program      => Sedlib.Compilation.Compiled_Program (Compiled),
         Source       => Source,
         Sink         => Sink,
         Result       => Result,
         Cancellation => Cancellation'Access);
      Assert
        (not Result.Succeeded
         and then Result.Termination = Sedlib.Execution.Cancelled,
         "numbered substitution iteration observes cancellation");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "cancelled substitution emits no output from the failing command");
   end Cancellation_During_Numbered_Substitution_Iteration;

   procedure Substitution_Invalid_Zero_Occurrence_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (not Compile_Succeeds ("s/a/A/0"),
         "zero occurrence number is rejected");
   end Substitution_Invalid_Zero_Occurrence_Fails_Compile;

   procedure Substitution_Write_Flag_Writes_After_Success
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("s/a/A/w out");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);
      Assert (Result.Succeeded, "substitution w succeeds with provider");
      Assert (Provider.Write_Count = 1, "substitution w writes once");
      Assert
        (Provider.Last_Write_Name = Sedlib.Text.To_Text ("out"),
         "substitution w passes opaque resource name");
      Assert
        (Provider.Last_Write_Text = Sedlib.Text.To_Text ("A"),
         "substitution w writes the resulting pattern space");
      Assert
        (Provider.Last_Terminated,
         "substitution w preserves pattern-space terminator state");
   end Substitution_Write_Flag_Writes_After_Success;

   procedure Substitution_Write_Flag_After_Append_Next_Writes_Multiline_Result
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("N;s/two/TWO/w joined");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("one" & ASCII.LF & "two" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert (Result.Succeeded, "substitution w after N succeeds");
      Assert (Provider.Write_Count = 1, "substitution w after N writes once");
      Assert
        (Provider.Last_Write_Name = Sedlib.Text.To_Text ("joined"),
         "substitution w after N passes opaque resource name");
      Assert
        (Provider.Last_Write_Text =
           Sedlib.Text.To_Text ("one" & ASCII.LF & "TWO"),
         "substitution w after N writes the complete changed pattern");
      Assert
        (Provider.Last_Terminated,
         "substitution w after N preserves appended terminator state");
   end Substitution_Write_Flag_After_Append_Next_Writes_Multiline_Result;

   procedure Substitution_Write_Flag_After_Read_Next_Writes_New_Record
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("n;s/two/TWO/w second");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("one" & ASCII.LF & "two" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider;
      Options  : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Options   => Options,
         Result    => Result,
         Resources => Provider'Access);

      Assert (Result.Succeeded, "substitution w after n succeeds");
      Assert (Provider.Write_Count = 1, "substitution w after n writes once");
      Assert
        (Provider.Last_Write_Name = Sedlib.Text.To_Text ("second"),
         "substitution w after n passes opaque resource name");
      Assert
        (Provider.Last_Write_Text = Sedlib.Text.To_Text ("TWO"),
         "substitution w after n writes the changed new record");
      Assert
        (Provider.Last_Terminated,
         "substitution w after n preserves newly read terminator state");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "substitution w after n does not require automatic output");
   end Substitution_Write_Flag_After_Read_Next_Writes_New_Record;

   procedure Substitution_Write_Flag_After_D_Restart_Writes_Remaining_Result
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("1N;/one/D;s/two/TWO/w out");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("one" & ASCII.LF & "two" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert (Result.Succeeded, "substitution w after D restart succeeds");
      Assert
        (Provider.Write_Count = 1,
         "substitution w after D restart writes once");
      Assert
        (Provider.Last_Write_Name = Sedlib.Text.To_Text ("out"),
         "substitution w after D restart passes opaque resource name");
      Assert
        (Provider.Last_Write_Text = Sedlib.Text.To_Text ("TWO"),
         "substitution w after D restart writes remaining changed pattern");
      Assert
        (Provider.Last_Terminated,
         "substitution w after D restart preserves remaining terminator state");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "TWO" & ASCII.LF,
         "substitution w after D restart preserves automatic output");
   end Substitution_Write_Flag_After_D_Restart_Writes_Remaining_Result;

   procedure Substitution_Write_Flag_Skips_No_Match
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("s/z/Z/w out");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);
      Assert (Result.Succeeded, "no-match substitution w still succeeds");
      Assert (Provider.Write_Count = 0, "substitution w skips no-match");
   end Substitution_Write_Flag_Skips_No_Match;

   procedure Assert_Substitution_Write_Missing_Provider
     (Result : Sedlib.Execution.Execution_Result;
      Label  : String)
   is
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Assert (not Result.Succeeded, Label & " fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         Label & " terminates as resource failure");
      Assert
        (Sedlib.Diagnostics.Length (Result.Diagnostics) = 1,
         Label & " reports one diagnostic");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Resource_Provider_Missing,
         Label & " diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Resource_Provider_Missing)),
         Label & " diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Resource_Access,
         Label & " diagnostic domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         Label & " diagnostic severity");
      Assert
        (Diag.Detail =
           Sedlib.Text.To_Text ("resource command selected without provider"),
         Label & " diagnostic detail");
   end Assert_Substitution_Write_Missing_Provider;

   procedure Substitution_Write_Flag_Missing_Provider_Fails
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("s/a/A/w out");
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
      Assert_Substitution_Write_Missing_Provider
        (Result, "missing substitution w provider");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "missing substitution w provider stops before automatic output");
   end Substitution_Write_Flag_Missing_Provider_Fails;

   procedure Substitution_Write_Flag_Preflight_Fails_Before_No_Match
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("s/z/Z/w out");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Resource_Preflight
        (Options, Sedlib.Options.Fail_At_Preflight);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);

      Assert
        (not Result.Succeeded,
         "substitution w preflight fails even when the regexp would not match");
      Assert_Substitution_Write_Missing_Provider
        (Result, "substitution w preflight missing provider");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "substitution w preflight stops before automatic output");
      Assert
        (Result.Statistics.Input_Records_Read = 0,
         "substitution w preflight reads no records");
   end Substitution_Write_Flag_Preflight_Fails_Before_No_Match;

   procedure Substitution_Write_Flag_Default_Allows_No_Match_Without_Provider
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("s/z/Z/w out");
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

      Assert
        (Result.Succeeded,
         "default policy allows no-match substitution w without provider");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "a" & ASCII.LF,
         "no-match substitution w preserves automatic output");
      Assert
        (Result.Statistics.Input_Records_Read = 1,
         "no-match substitution w reads input normally");
      Assert
        (Result.Statistics.Output_Events_Emitted = 1,
         "no-match substitution w emits automatic output");
   end Substitution_Write_Flag_Default_Allows_No_Match_Without_Provider;

   procedure Substitution_Write_Flag_Preflight_Fails_Before_Unselected_Address
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("2s/a/A/w out");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Resource_Preflight
        (Options, Sedlib.Options.Fail_At_Preflight);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);

      Assert
        (not Result.Succeeded,
         "substitution w preflight fails before unselected address evaluation");
      Assert_Substitution_Write_Missing_Provider
        (Result, "unselected substitution w preflight");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "unselected substitution w preflight emits no output");
      Assert
        (Result.Statistics.Input_Records_Read = 0,
         "unselected substitution w preflight reads no records");
   end Substitution_Write_Flag_Preflight_Fails_Before_Unselected_Address;

   procedure Substitution_Write_Flag_Default_Allows_Unselected_Address
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("2s/a/A/w out");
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

      Assert
        (Result.Succeeded,
         "default policy allows unselected substitution w without provider");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "a" & ASCII.LF,
         "unselected substitution w preserves automatic output");
      Assert
        (Result.Statistics.Input_Records_Read = 1,
         "unselected substitution w reads input normally");
      Assert
        (Result.Statistics.Output_Events_Emitted = 1,
         "unselected substitution w emits automatic output");
   end Substitution_Write_Flag_Default_Allows_Unselected_Address;

   procedure Assert_Substitution_Write_Status_Failure
     (Result : Sedlib.Execution.Execution_Result;
      Label  : String);

   procedure Substitution_Write_Flag_Provider_Failure_Fails
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("s/a/A/w out");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider := (Fail_Write => True, others => <>);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);
      Assert (not Result.Succeeded, "substitution w propagates provider failure");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         "substitution w provider failure is a resource failure");
      Assert_Substitution_Write_Status_Failure
        (Result, "substitution w provider failure reports stable diagnostic code");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "substitution w provider failure stops before automatic output");
   end Substitution_Write_Flag_Provider_Failure_Fails;

   procedure Assert_Substitution_Write_Status_Failure
     (Result : Sedlib.Execution.Execution_Result;
      Label  : String)
   is
   begin
      Assert (not Result.Succeeded, Label & " fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         Label & " terminates as resource failure");
      Assert
        (Sedlib.Diagnostics.Length (Result.Diagnostics) = 1,
         Label & " reports one diagnostic");
      Assert
        (Sedlib.Diagnostics.Element (Result.Diagnostics, 1).Code =
           Sedlib.Diagnostics.Resource_Write_Failed,
         Label & " diagnostic code");
      Assert
        (Sedlib.Diagnostics.Element (Result.Diagnostics, 1).Domain =
           Sedlib.Diagnostics.Resource_Access,
         Label & " diagnostic domain");
      Assert
        (Sedlib.Diagnostics.Element (Result.Diagnostics, 1).Severity =
           Sedlib.Diagnostics.Error,
         Label & " diagnostic severity");
      Assert
        (Sedlib.Diagnostics.Element (Result.Diagnostics, 1).Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Resource_Write_Failed)),
         Label & " diagnostic identifier");
   end Assert_Substitution_Write_Status_Failure;

   procedure Substitution_Write_Flag_Unknown_Status_Fails
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("s/a/A/w missing");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Write_Status_Provider :=
        (Status => Sedlib.Resources.Unknown_Resource);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert_Substitution_Write_Status_Failure
        (Result, "substitution w unknown status");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "substitution w unknown status stops before automatic output");
   end Substitution_Write_Flag_Unknown_Status_Fails;

   procedure Substitution_Write_Flag_Access_Denied_Status_Fails
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("s/a/A/w denied");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Write_Status_Provider :=
        (Status => Sedlib.Resources.Access_Denied);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert_Substitution_Write_Status_Failure
        (Result, "substitution w access denied status");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "substitution w access denied status stops before automatic output");
   end Substitution_Write_Flag_Access_Denied_Status_Fails;

   procedure Substitution_Write_Flag_Exception_Becomes_Resource_Failure
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p;s/a/A/w out");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider := (Raise_Write => True, others => <>);
      Options  : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Options   => Options,
         Result    => Result,
         Resources => Provider'Access);
      Assert (not Result.Succeeded, "substitution w exception fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         "substitution w exception maps to resource failure");
      Assert_Substitution_Write_Status_Failure
        (Result, "substitution w exception reports stable diagnostic code");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "a" & ASCII.LF,
         "already accepted output is preserved after substitution w failure");
      Assert
        (Result.Statistics.Output_Events_Emitted = 1,
         "statistics count only accepted output before substitution w failure");
   end Substitution_Write_Flag_Exception_Becomes_Resource_Failure;

   procedure Empty_Substitution_Regexp_Reuses_Previous_Address
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("/a/s//A/", "a" & ASCII.LF & "b" & ASCII.LF) =
           "A" & ASCII.LF & "b" & ASCII.LF,
         "empty substitution regexp reuses the previous non-empty address regexp");
   end Empty_Substitution_Regexp_Reuses_Previous_Address;

   procedure Empty_Address_Regexp_Reuses_Previous_Substitution
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/a/a/;//p", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "a" & ASCII.LF & "b" & ASCII.LF,
         "empty address regexp reuses the previous non-empty substitution regexp");
   end Empty_Address_Regexp_Reuses_Previous_Substitution;

   --  Basic-dialect scripts are POSIX sed: \( \) group and \{ \} bound, while
   --  ( ) { } + ? | are ordinary characters, and * ^ $ are literal outside
   --  the positions in which they quantify or anchor.

   function Run_Basic (Script, Input : String) return String;

   ---------------
   -- Run_Basic --
   ---------------

   function Run_Basic (Script, Input : String) return String is
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
   begin
      Sedlib.Options.Set_Regexp_Dialect
        (Options, Sedlib.Options.Basic_Dialect);

      declare
         Compiled : constant Sedlib.Compilation.Compilation_Result :=
           Sedlib.Compilation.Compile (Script, Options);
         Source : Sedlib.Input.Strings.String_Source :=
           Sedlib.Input.Strings.To_Source (Input);
         Sink : Sedlib.Output.Strings.String_Sink;
         Result : Sedlib.Execution.Execution_Result;
      begin
         Assert
           (Sedlib.Compilation.Succeeded (Compiled),
            "basic dialect script compiles: " & Script);
         Sedlib.Execution.Execute
           (Program => Sedlib.Compilation.Compiled_Program (Compiled),
            Source  => Source,
            Sink    => Sink,
            Result  => Result);
         Assert (Result.Succeeded, "basic dialect execution succeeds: " & Script);
         return Sedlib.Output.Strings.Output_String (Sink);
      end;
   end Run_Basic;

   procedure Basic_Dialect_Reads_Posix_Expressions
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run_Basic ("s/\(a\)\(b\)/\2\1/", "ab" & ASCII.LF) =
           "ba" & ASCII.LF,
         "escaped parentheses group in the basic dialect");
      Assert
        (Run_Basic ("s/(x)/Y/", "(x)" & ASCII.LF) = "Y" & ASCII.LF,
         "bare parentheses are ordinary characters in the basic dialect");
      Assert
        (Run_Basic ("s/a+/Y/", "a+" & ASCII.LF) = "Y" & ASCII.LF,
         "plus is an ordinary character in the basic dialect");
      Assert
        (Run_Basic ("s/a|b/Y/", "a|b" & ASCII.LF) = "Y" & ASCII.LF,
         "vertical bar is an ordinary character in the basic dialect");
      Assert
        (Run_Basic ("s/a\{2\}/Y/", "aaa" & ASCII.LF) = "Ya" & ASCII.LF,
         "escaped braces bound a repetition in the basic dialect");
      Assert
        (Run_Basic ("s/a{2}/Y/", "a{2}" & ASCII.LF) = "Y" & ASCII.LF,
         "bare braces are ordinary characters in the basic dialect");
      Assert
        (Run_Basic ("s/*a/Y/", "*a" & ASCII.LF) = "Y" & ASCII.LF,
         "a leading star is an ordinary character in the basic dialect");
      Assert
        (Run_Basic ("s/a^b/Y/", "a^b" & ASCII.LF) = "Y" & ASCII.LF,
         "a caret away from the start is an ordinary character");
      Assert
        (Run_Basic ("s/a$b/Y/", "a$b" & ASCII.LF) = "Y" & ASCII.LF,
         "a dollar away from the end is an ordinary character");
      Assert
        (Run_Basic ("N;s/\n/+/", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a+b" & ASCII.LF,
         "the escape n matches the newline in a multiline pattern space");
   end Basic_Dialect_Reads_Posix_Expressions;

   procedure Engine_Dialect_Is_Unchanged
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      --  The default dialect keeps the historical behaviour, so selecting the
      --  basic dialect is an opt-in and breaks no existing caller.
      Assert
        (Run ("s/(a)(b)/\2\1/", "ab" & ASCII.LF) = "ba" & ASCII.LF,
         "the engine dialect still reads bare parentheses as a group");
   end Engine_Dialect_Is_Unchanged;

   --  A backslash before an ordinary character in a replacement yields that
   --  character. POSIX leaves the case undefined, but every sed takes it
   --  literally and scripts depend on it: mac-mf.sed from the GNU sed suite
   --  writes \. to emit a full stop. What must not happen is the backslash
   --  reaching the regexp engine, where the character might mean something
   --  else entirely.
   procedure Replacement_Escapes_Ordinary_Character
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/a/\./", "a" & ASCII.LF) = "." & ASCII.LF,
         "an escaped full stop is a literal full stop");
      Assert
        (Run ("s/a/\q/", "a" & ASCII.LF) = "q" & ASCII.LF,
         "an escaped ordinary letter is that letter");
      Assert
        (Run ("s/a/x\&y/", "a" & ASCII.LF) = "x&y" & ASCII.LF,
         "an escaped ampersand is a literal ampersand, not the match");
      Assert
        (Run ("s/a/x\\y/", "a" & ASCII.LF) = "x\y" & ASCII.LF,
         "an escaped backslash is a literal backslash");
      Assert
        (Run ("s,a,\,,", "a" & ASCII.LF) = "," & ASCII.LF,
         "an escaped delimiter is a literal delimiter");
   end Replacement_Escapes_Ordinary_Character;

   overriding procedure Register_Tests (Test : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (Test,
         Substitution_Replaces_First_Match'Access,
         "s replaces first match");
      Register_Routine
        (Test,
         Substitution_Global_And_Print_Flag'Access,
         "s supports global and p flag");
      Register_Routine
        (Test,
         Substitution_Print_Flag_Uses_Selected_Source_Metadata'Access,
         "s p uses selected source metadata");
      Register_Routine
        (Test,
         Substitution_Print_Flag_After_Read_Next_Uses_New_Metadata'Access,
         "s p after n uses new source metadata");
      Register_Routine
        (Test,
         Substitution_Print_Flag_After_Append_Next_Uses_Metadata'Access,
         "s p after N uses appended source metadata");
      Register_Routine
        (Test,
         Substitution_Whole_Match_Ampersand'Access,
         "s maps ampersand replacement");
      Register_Routine
        (Test,
         Substitution_Escaped_Ampersand_Is_Literal'Access,
         "s maps escaped ampersand as literal");
      Register_Routine
        (Test,
         Substitution_Escaped_Delimiter_In_Expression_And_Replacement'Access,
         "s maps escaped delimiter as literal");
      Register_Routine
        (Test,
         Substitution_Escaped_Backslash_Is_Literal'Access,
         "s maps escaped backslash as literal");
      Register_Routine
        (Test,
         Substitution_Numbered_Captures_Are_Expanded'Access,
         "s maps numbered capture replacement");
      Register_Routine
        (Test,
         Substitution_Case_Conversion_Upper_Span'Access,
         "s replacement uppercases captured span");
      Register_Routine
        (Test,
         Substitution_Case_Conversion_Lower_Span'Access,
         "s replacement lowercases captured span");
      Register_Routine
        (Test,
         Substitution_Case_Conversion_Single_Characters'Access,
         "s replacement converts single characters");
      Register_Routine
        (Test,
         Substitution_Replaces_Exact_Occurrence'Access,
         "s replaces exact occurrence");
      Register_Routine
        (Test,
         Substitution_Replaces_Occurrence_And_Later_Global'Access,
         "s replaces occurrence and later matches");
      Register_Routine
        (Test,
         Substitution_Numbered_No_Selected_Match_Does_Not_Enable_T'Access,
         "s unreached occurrence does not enable t");
      Register_Routine
        (Test,
         Substitution_Zero_Length_Empty_Pattern_Space'Access,
         "s zero-length empty pattern space");
      Register_Routine
        (Test,
         Substitution_Zero_Length_Start_Of_String'Access,
         "s zero-length start-of-string");
      Register_Routine
        (Test,
         Substitution_Zero_Length_End_Of_String'Access,
         "s zero-length end-of-string");
      Register_Routine
        (Test,
         Substitution_Zero_Length_Global_Adjacent_Positions'Access,
         "s zero-length global adjacent positions");
      Register_Routine
        (Test,
         Substitution_Zero_Length_Numbered_Plus_Global'Access,
         "s zero-length numbered plus global");
      Register_Routine
        (Test,
         UTF8_Substitution_Zero_Length_Global_Adjacent_Scalars'Access,
         "UTF-8 s zero-length global adjacent scalars");
      Register_Routine
        (Test,
         Substitution_Default_Is_Case_Sensitive'Access,
         "s defaults to case-sensitive matching");
      Register_Routine
        (Test,
         Substitution_Extended_I_Flag_Is_Case_Insensitive'Access,
         "s I flag is case-insensitive in extended mode");
      Register_Routine
        (Test,
         Substitution_Extended_Lowercase_I_Flag_Case_Insensitive'Access,
         "s i flag is case-insensitive in extended mode");
      Register_Routine
        (Test,
         Substitution_Case_Insensitive_Flag_Portable_Fails'Access,
         "s i flag fails in portable mode");
      Register_Routine
        (Test,
         Substitution_Extended_Named_Capture_Replacement'Access,
         "s supports named capture replacement in extended mode");
      Register_Routine
        (Test,
         Substitution_Named_Capture_Replacement_Portable_Fails'Access,
         "s named capture replacement fails in portable mode");
      Register_Routine
        (Test,
         UTF8_Substitution_Numbered_Zero_Length_Advances_By_Scalar'Access,
         "UTF-8 numbered zero-length substitution advances by scalar");
      Register_Routine
        (Test,
         Substitution_Regexp_Step_Limit_Fails'Access,
         "s regexp step limit fails execution");
      Register_Routine
        (Test,
         Cancellation_During_Numbered_Substitution_Iteration'Access,
         "cancellation during numbered substitution iteration");
      Register_Routine
        (Test,
         Substitution_Invalid_Zero_Occurrence_Fails_Compile'Access,
         "s rejects zero occurrence");
      Register_Routine
        (Test,
         Substitution_Write_Flag_Writes_After_Success'Access,
         "s w writes after success");
      Register_Routine
        (Test,
         Substitution_Write_Flag_After_Append_Next_Writes_Multiline_Result'Access,
         "s w after N writes multiline result");
      Register_Routine
        (Test,
         Substitution_Write_Flag_After_Read_Next_Writes_New_Record'Access,
         "s w after n writes new record");
      Register_Routine
        (Test,
         Substitution_Write_Flag_After_D_Restart_Writes_Remaining_Result'Access,
         "s w after D restart writes remaining result");
      Register_Routine
        (Test,
         Substitution_Write_Flag_Skips_No_Match'Access,
         "s w skips no-match");
      Register_Routine
        (Test,
         Substitution_Write_Flag_Missing_Provider_Fails'Access,
         "s w missing provider fails");
      Register_Routine
        (Test,
         Substitution_Write_Flag_Preflight_Fails_Before_No_Match'Access,
         "s w preflight fails before no-match execution");
      Register_Routine
        (Test,
         Substitution_Write_Flag_Default_Allows_No_Match_Without_Provider'Access,
         "s w default policy allows no-match without provider");
      Register_Routine
        (Test,
         Substitution_Write_Flag_Preflight_Fails_Before_Unselected_Address'Access,
         "s w preflight fails before unselected address");
      Register_Routine
        (Test,
         Substitution_Write_Flag_Default_Allows_Unselected_Address'Access,
         "s w default policy allows unselected address");
      Register_Routine
        (Test,
         Substitution_Write_Flag_Provider_Failure_Fails'Access,
         "s w provider failure fails");
      Register_Routine
        (Test,
         Substitution_Write_Flag_Unknown_Status_Fails'Access,
         "s w unknown status fails");
      Register_Routine
        (Test,
         Substitution_Write_Flag_Access_Denied_Status_Fails'Access,
         "s w access denied status fails");
      Register_Routine
        (Test,
         Substitution_Write_Flag_Exception_Becomes_Resource_Failure'Access,
         "s w exception becomes resource failure");
      Register_Routine
        (Test,
         Empty_Substitution_Regexp_Reuses_Previous_Address'Access,
         "empty substitution regexp reuses previous address");
      Register_Routine
        (Test,
         Empty_Address_Regexp_Reuses_Previous_Substitution'Access,
         "empty address regexp reuses previous substitution");
      Register_Routine
        (Test,
         Basic_Dialect_Reads_Posix_Expressions'Access,
         "basic dialect reads POSIX basic regular expressions");
      Register_Routine
        (Test,
         Engine_Dialect_Is_Unchanged'Access,
         "engine dialect is unchanged");
      Register_Routine
        (Test,
         Replacement_Escapes_Ordinary_Character'Access,
         "s replacement escapes an ordinary character to itself");
   end Register_Tests;
end Sedlib_Test_Suite.Substitution;
