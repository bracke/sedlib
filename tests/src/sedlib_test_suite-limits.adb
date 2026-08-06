with AUnit.Assertions;
with Sedlib.Compilation;
with Sedlib.Diagnostics;
with Sedlib.Event_Queues_Test_Access;
with Sedlib.Execution;
with Sedlib.Input.Strings;
with Sedlib.Options;
with Sedlib.Output.Strings;
with Sedlib.Programs;
with Sedlib.Text;
with Sedlib_Test_Suite.Support;

package body Sedlib_Test_Suite.Limits is
   use AUnit.Assertions;
   use type Sedlib.Diagnostics.Diagnostic_Code;
   use type Sedlib.Diagnostics.Domain;
   use type Sedlib.Diagnostics.Limit_Kind;
   use type Sedlib.Diagnostics.Severity;
   use type Sedlib.Execution.Execution_Statistics;
   use type Sedlib.Execution.Termination_Reason;
   use type Sedlib.Options.Callback_Exception_Policy;
   use type Sedlib.Options.Resource_Command_Policy;
   use type Sedlib.Options.Resource_Preflight_Policy;
   use type Sedlib.Text.Text_Value;
   use Sedlib_Test_Suite.Support;

   overriding function Name (Test : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (Test);
   begin
      return AUnit.Format ("sedlib limits and options");
   end Name;

   procedure Resource_Command_Policy_Rejects_Read_Command
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
   begin
      Sedlib.Options.Set_Resource_Policy
        (Options, Sedlib.Options.Reject_Resource_Commands);
      Assert
        (not Sedlib.Compilation.Succeeded
           (Sedlib.Compilation.Compile ("r data", Options)),
         "compile resource policy rejects r");
   end Resource_Command_Policy_Rejects_Read_Command;

   procedure Resource_Command_Policy_Rejects_Substitution_Write
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
   begin
      Sedlib.Options.Set_Resource_Policy
        (Options, Sedlib.Options.Reject_Resource_Commands);
      Assert
        (not Sedlib.Compilation.Succeeded
           (Sedlib.Compilation.Compile ("s/a/A/w out", Options)),
         "compile resource policy rejects substitution w");
   end Resource_Command_Policy_Rejects_Substitution_Write;

   procedure Script_Byte_Limit_Succeeds_At_Exact_Boundary
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Compile_Options);
   begin
      Limits.Script_Bytes := 1;
      Assert
        (Compile_Succeeds ("p", Limits),
         "script byte limit succeeds at exact boundary");
   end Script_Byte_Limit_Succeeds_At_Exact_Boundary;

   procedure Regexp_Address_Expression_Limit_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Compile_Options);
   begin
      Limits.Expression_Bytes := 1;
      Assert
        (not Compile_Succeeds ("/ab/p", Limits),
         "regexp address expression limit is enforced");
   end Regexp_Address_Expression_Limit_Fails_Compile;

   procedure Regexp_Address_Expression_Limit_Succeeds_At_Exact_Boundary
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Compile_Options);
   begin
      Limits.Expression_Bytes := 2;
      Assert
        (Compile_Succeeds ("/ab/p", Limits),
         "regexp address expression limit succeeds at exact boundary");
   end Regexp_Address_Expression_Limit_Succeeds_At_Exact_Boundary;

   procedure Substitution_Expression_Limit_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Compile_Options);
   begin
      Limits.Expression_Bytes := 1;
      Assert
        (not Compile_Succeeds ("s/ab/A/", Limits),
         "substitution expression limit is enforced");
   end Substitution_Expression_Limit_Fails_Compile;

   procedure Substitution_Expression_Limit_Succeeds_At_Exact_Boundary
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Compile_Options);
   begin
      Limits.Expression_Bytes := 2;
      Assert
        (Compile_Succeeds ("s/ab/A/", Limits),
         "substitution expression limit succeeds at exact boundary");
   end Substitution_Expression_Limit_Succeeds_At_Exact_Boundary;

   procedure Substitution_Replacement_Limit_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Compile_Options);
   begin
      Limits.Replacement_Bytes := 1;
      Assert
        (not Compile_Succeeds ("s/a/AB/", Limits),
         "substitution replacement limit is enforced");
   end Substitution_Replacement_Limit_Fails_Compile;

   procedure Substitution_Replacement_Limit_Succeeds_At_Exact_Boundary
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Compile_Options);
   begin
      Limits.Replacement_Bytes := 2;
      Assert
        (Compile_Succeeds ("s/a/AB/", Limits),
         "substitution replacement limit succeeds at exact boundary");
   end Substitution_Replacement_Limit_Succeeds_At_Exact_Boundary;

   procedure Text_Operand_Limit_Succeeds_At_Exact_Boundary
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Compile_Options);
   begin
      Limits.Text_Operand_Bytes := 2;
      Assert
        (Compile_Succeeds ("a ab", Limits),
         "text operand limit succeeds at exact boundary");
   end Text_Operand_Limit_Succeeds_At_Exact_Boundary;

   procedure Input_Record_Byte_Limit_Fails_Execution
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("ab" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Limits  : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Options);
      Result  : Sedlib.Execution.Execution_Result;
      Diag    : Sedlib.Diagnostics.Diagnostic;
   begin
      Limits.Input_Record_Bytes := 1;
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (not Result.Succeeded, "oversized input record fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Limit_Exceeded,
         "oversized input record terminates with limit exceeded");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Input_Record_Limit_Exceeded,
         "oversized input record reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Input_Record_Limit_Exceeded)),
         "oversized input record reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Limit_Enforcement,
         "oversized input record reports limit domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "oversized input record reports error severity");
      Assert
        (Diag.Limit = Sedlib.Diagnostics.Input_Record_Bytes,
         "oversized input record reports byte limit kind");
      Assert (Diag.Actual = 2, "oversized input record reports actual bytes");
      Assert (Diag.Allowed = 1, "oversized input record reports allowed bytes");
   end Input_Record_Byte_Limit_Fails_Execution;

   procedure Input_Record_Byte_Limit_Succeeds_At_Exact_Boundary
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("ab" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Limits  : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Options);
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Limits.Input_Record_Bytes := 2;
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);

      Assert (Result.Succeeded, "exact input record byte limit succeeds");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "ab" & ASCII.LF,
         "exact input record byte limit preserves output");
   end Input_Record_Byte_Limit_Succeeds_At_Exact_Boundary;

   procedure Pattern_Space_Limit_Fails_With_Stable_Diagnostic
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("N");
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
      Limits.Pattern_Space_Bytes := 2;
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (not Result.Succeeded, "oversized pattern space fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Limit_Exceeded,
         "oversized pattern space terminates with limit exceeded");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Pattern_Space_Limit_Exceeded,
         "pattern space limit reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Pattern_Space_Limit_Exceeded)),
         "pattern space limit reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Limit_Enforcement,
         "pattern space limit reports limit domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "pattern space limit reports error severity");
      Assert
        (Diag.Limit = Sedlib.Diagnostics.Pattern_Space_Bytes,
         "pattern space limit reports byte limit kind");
      Assert (Diag.Actual = 3, "pattern space limit reports actual bytes");
      Assert (Diag.Allowed = 2, "pattern space limit reports allowed bytes");
   end Pattern_Space_Limit_Fails_With_Stable_Diagnostic;

   procedure Hold_Space_Limit_Fails_With_Stable_Diagnostic
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("H");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("ab" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Limits  : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Options);
      Result  : Sedlib.Execution.Execution_Result;
      Diag    : Sedlib.Diagnostics.Diagnostic;
   begin
      Limits.Hold_Space_Bytes := 2;
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (not Result.Succeeded, "oversized hold space fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Limit_Exceeded,
         "oversized hold space terminates with limit exceeded");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Hold_Space_Limit_Exceeded,
         "hold space limit reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Hold_Space_Limit_Exceeded)),
         "hold space limit reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Limit_Enforcement,
         "hold space limit reports limit domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "hold space limit reports error severity");
      Assert
        (Diag.Limit = Sedlib.Diagnostics.Hold_Space_Bytes,
         "hold space limit reports byte limit kind");
      Assert (Diag.Actual = 3, "hold space limit reports actual bytes");
      Assert (Diag.Allowed = 2, "hold space limit reports allowed bytes");
   end Hold_Space_Limit_Fails_With_Stable_Diagnostic;

   procedure Execution_Text_Mode_Mismatch_Fails
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compile_Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Run_Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
      Diag   : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Options.Set_Text_Mode
        (Compile_Options, Sedlib.Options.UTF8_Mode);
      Sedlib.Options.Set_Text_Mode
        (Run_Options, Sedlib.Options.Byte_Mode);
      Compiled := Sedlib.Compilation.Compile ("", Compile_Options);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Run_Options,
         Result  => Result);
      Assert (not Result.Succeeded, "execution rejects text mode mismatch");
      Assert
        (Result.Termination = Sedlib.Execution.Invalid_Program,
         "text mode mismatch reports invalid program");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Program_Not_Executable,
         "text mode mismatch reports program-not-executable code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Program_Not_Executable)),
         "text mode mismatch reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Program_Validation,
         "text mode mismatch reports program-validation domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "text mode mismatch reports error severity");
   end Execution_Text_Mode_Mismatch_Fails;

   procedure UTF8_Mode_Invalid_Script_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Invalid_Script : constant String :=
        "#" & String'(1 => Character'Val (16#C0#));
      Compiled : Sedlib.Compilation.Compilation_Result;
      Diag     : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Options.Set_Text_Mode (Options, Sedlib.Options.UTF8_Mode);
      Compiled := Sedlib.Compilation.Compile (Invalid_Script, Options);
      Assert (not Sedlib.Compilation.Succeeded (Compiled), "compile fails");
      Diag :=
        Sedlib.Diagnostics.Element
          (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Invalid_UTF_8,
         "invalid UTF-8 script reports stable diagnostic code");
   end UTF8_Mode_Invalid_Script_Fails_Compile;

   procedure UTF8_Mode_Invalid_Script_Span_Is_Byte_Based
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      E_Acute : constant String :=
        String'(1 => Character'Val (16#C3#), 2 => Character'Val (16#A9#));
      Invalid_Script : constant String :=
        E_Acute & String'(1 => Character'Val (16#C0#));
      Compiled : Sedlib.Compilation.Compilation_Result;
      Diag     : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Options.Set_Text_Mode (Options, Sedlib.Options.UTF8_Mode);
      Compiled := Sedlib.Compilation.Compile (Invalid_Script, Options);
      Assert (not Sedlib.Compilation.Succeeded (Compiled), "compile fails");
      Diag :=
        Sedlib.Diagnostics.Element
          (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Invalid_UTF_8,
         "invalid UTF-8 script reports code");
      Assert (Diag.Span.First.Offset = 2, "invalid byte offset is byte-based");
      Assert (Diag.Span.First.Column = 3, "invalid byte column is byte-based");
   end UTF8_Mode_Invalid_Script_Span_Is_Byte_Based;

   procedure UTF8_Mode_Treat_Invalid_Script_As_Bytes_Compiles
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Invalid_Comment : constant String :=
        "#" & String'(1 => Character'Val (16#C0#));
   begin
      Sedlib.Options.Set_Text_Mode (Options, Sedlib.Options.UTF8_Mode);
      Sedlib.Options.Set_UTF8_Policy
        (Options, Sedlib.Options.Treat_Invalid_As_Bytes);
      Assert
        (Compile_Succeeds (Invalid_Comment, Options),
         "treat-invalid policy permits malformed script bytes");
   end UTF8_Mode_Treat_Invalid_Script_As_Bytes_Compiles;

   procedure UTF8_Mode_Invalid_Input_Fails_Execution
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compile_Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Run_Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Invalid_Input : constant String :=
         String'(1 => Character'Val (16#C0#)) & ASCII.LF;
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source (Invalid_Input, "bad-input");
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
      Diag   : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Options.Set_Text_Mode
        (Compile_Options, Sedlib.Options.UTF8_Mode);
      Sedlib.Options.Set_Text_Mode
        (Run_Options, Sedlib.Options.UTF8_Mode);
      Compiled := Sedlib.Compilation.Compile ("", Compile_Options);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Run_Options,
         Result  => Result);
      Assert (not Result.Succeeded, "invalid UTF-8 input fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Input_Failure,
         "invalid UTF-8 input terminates as input failure");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Invalid_UTF_8,
         "invalid UTF-8 input reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Invalid_UTF_8)),
         "invalid UTF-8 input reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Input_Processing,
         "invalid UTF-8 input reports input domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "invalid UTF-8 input reports error severity");
      Assert (Diag.Actual = 0, "invalid UTF-8 input reports byte offset");
      Assert (Diag.Input_Line = 1, "invalid UTF-8 input reports input line");
      Assert
        (Diag.Source_Name = Sedlib.Text.To_Text ("bad-input"),
         "invalid UTF-8 input reports source name");
   end UTF8_Mode_Invalid_Input_Fails_Execution;

   procedure UTF8_Mode_Treat_Invalid_Input_As_Bytes_Executes
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compile_Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Run_Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Invalid_Input : constant String :=
        String'(1 => Character'Val (16#C0#)) & ASCII.LF;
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
      Compiled := Sedlib.Compilation.Compile ("", Compile_Options);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Run_Options,
         Result  => Result);
      Assert (Result.Succeeded, "treat-invalid input policy executes");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = Invalid_Input,
         "treat-invalid input policy preserves bytes");
   end UTF8_Mode_Treat_Invalid_Input_As_Bytes_Executes;

   procedure Option_Setters_Round_Trip_Policies
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compile_Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Run_Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
   begin
      Sedlib.Options.Set_Resource_Policy
        (Compile_Options, Sedlib.Options.Reject_Resource_Commands);
      Sedlib.Options.Set_Resource_Preflight
        (Run_Options, Sedlib.Options.Fail_At_Preflight);
      Sedlib.Options.Set_Callback_Policy
        (Run_Options, Sedlib.Options.Propagate_Callback_Exceptions);
      Sedlib.Options.Set_Multiline_Anchors (Run_Options, True);
      Sedlib.Options.Set_Dot_Matches_Newline (Run_Options, True);

      Assert
        (Sedlib.Options.Resource_Policy (Compile_Options) =
           Sedlib.Options.Reject_Resource_Commands,
         "compile resource policy getter returns configured value");
      Assert
        (Sedlib.Options.Resource_Preflight (Run_Options) =
           Sedlib.Options.Fail_At_Preflight,
         "execution resource preflight getter returns configured value");
      Assert
        (Sedlib.Options.Callback_Policy (Run_Options) =
           Sedlib.Options.Propagate_Callback_Exceptions,
         "callback policy getter returns configured value");
      Assert
        (Sedlib.Options.Multiline_Anchors (Run_Options),
         "multiline anchors getter returns configured value");
      Assert
        (Sedlib.Options.Dot_Matches_Newline (Run_Options),
         "dot-matches-newline getter returns configured value");
   end Option_Setters_Round_Trip_Policies;

   procedure Output_Event_Limit_Fails_As_Limit_Exceeded
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p");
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
      Limits.Output_Events := 0;
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (not Result.Succeeded, "output event limit fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Limit_Exceeded,
         "output event limit terminates with limit exceeded");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Output_Limit_Exceeded,
         "output event limit reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Output_Limit_Exceeded)),
         "output event limit reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Limit_Enforcement,
         "output event limit reports limit domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "output event limit reports error severity");
      Assert
        (Diag.Limit = Sedlib.Diagnostics.Output_Event_Count,
         "output event limit reports event-count limit kind");
      Assert (Diag.Actual = 1, "output event limit reports attempted event");
      Assert (Diag.Allowed = 0, "output event limit reports allowed events");
   end Output_Event_Limit_Fails_As_Limit_Exceeded;

   procedure Output_Event_Limit_Succeeds_At_Exact_Boundary
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Limits  : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Options);
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Limits.Output_Events := 1;
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);

      Assert (Result.Succeeded, "exact output event limit succeeds");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "a" & ASCII.LF,
         "exact output event limit emits one complete event");
      Assert
        (Result.Statistics.Output_Events_Emitted = 1,
         "exact output event limit counts accepted event");
   end Output_Event_Limit_Succeeds_At_Exact_Boundary;

   procedure Output_Byte_Limit_Fails_As_Limit_Exceeded
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("ab" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Limits  : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Options);
      Result  : Sedlib.Execution.Execution_Result;
      Diag    : Sedlib.Diagnostics.Diagnostic;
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
      Assert (not Result.Succeeded, "output byte limit fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Limit_Exceeded,
         "output byte limit terminates with limit exceeded");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Output_Limit_Exceeded,
         "output byte limit reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Output_Limit_Exceeded)),
         "output byte limit reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Limit_Enforcement,
         "output byte limit reports limit domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "output byte limit reports error severity");
      Assert
        (Diag.Limit = Sedlib.Diagnostics.Output_Bytes,
         "output byte limit reports byte limit kind");
      Assert (Diag.Allowed = 2, "output byte limit reports allowed bytes");
   end Output_Byte_Limit_Fails_As_Limit_Exceeded;

   procedure Output_Byte_Limit_Succeeds_At_Exact_Boundary
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("ab" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Limits  : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Options);
      Result  : Sedlib.Execution.Execution_Result;
      Diag    : Sedlib.Diagnostics.Diagnostic;
   begin
      Limits.Output_Bytes := 3;
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (Result.Succeeded, "exact output byte limit succeeds");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "ab" & ASCII.LF,
         "exact output byte limit emits the complete event");
   end Output_Byte_Limit_Succeeds_At_Exact_Boundary;

   procedure Pending_Append_Event_Limit_Fails_Execution
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("a one;a two");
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
      Limits.Pending_Append_Events := 1;
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (not Result.Succeeded, "pending append event limit fails");
      Assert
        (Result.Termination = Sedlib.Execution.Limit_Exceeded,
         "pending append event limit terminates with limit exceeded");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Pending_Output_Limit_Exceeded,
         "pending append event limit reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Pending_Output_Limit_Exceeded)),
         "pending append event limit reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Limit_Enforcement,
         "pending append event limit reports limit domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "pending append event limit reports error severity");
      Assert
        (Diag.Limit = Sedlib.Diagnostics.Pending_Append_Event_Count,
         "pending append event limit reports event-count limit kind");
   end Pending_Append_Event_Limit_Fails_Execution;

   procedure Pending_Append_Event_Limit_Succeeds_At_Exact_Boundary
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("a one");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Limits  : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Options);
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Limits.Pending_Append_Events := 1;
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);

      Assert (Result.Succeeded, "exact pending append event limit succeeds");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) =
           "a" & ASCII.LF & "one" & ASCII.LF,
         "exact pending append event limit flushes the one pending event");
   end Pending_Append_Event_Limit_Succeeds_At_Exact_Boundary;

   procedure Pending_Append_Byte_Limit_Fails_Execution
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("a ab");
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
      Limits.Pending_Append_Bytes := 2;
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (not Result.Succeeded, "pending append byte limit fails");
      Assert
        (Result.Termination = Sedlib.Execution.Limit_Exceeded,
         "pending append byte limit terminates with limit exceeded");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Pending_Output_Limit_Exceeded,
         "pending append byte limit reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Pending_Output_Limit_Exceeded)),
         "pending append byte limit reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Limit_Enforcement,
         "pending append byte limit reports limit domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "pending append byte limit reports error severity");
      Assert
        (Diag.Limit = Sedlib.Diagnostics.Pending_Append_Bytes,
         "pending append byte limit reports byte limit kind");
   end Pending_Append_Byte_Limit_Fails_Execution;

   procedure Pending_Append_Byte_Limit_Succeeds_At_Exact_Boundary
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("a ab");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Limits  : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Options);
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Limits.Pending_Append_Bytes := 3;
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (Result.Succeeded, "exact pending append byte limit succeeds");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) =
           "a" & ASCII.LF & "ab" & ASCII.LF,
         "exact pending append byte limit preserves output ordering");
   end Pending_Append_Byte_Limit_Succeeds_At_Exact_Boundary;

   procedure Event_Queue_Size_Accounting_Is_Bounded
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Sedlib.Event_Queues_Test_Access.Assert_Event_Size_Accounting;
   end Event_Queue_Size_Accounting_Is_Bounded;

   procedure Event_Queue_Accepts_Exact_Pending_Boundary
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Sedlib.Event_Queues_Test_Access.Assert_Pending_Queue_Exact_Boundary;
   end Event_Queue_Accepts_Exact_Pending_Boundary;

   procedure Event_Queue_Rejects_Overflow_Atomically
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Sedlib.Event_Queues_Test_Access.Assert_Pending_Queue_Failure_Is_Atomic;
   end Event_Queue_Rejects_Overflow_Atomically;

   procedure Invalid_Program_Execution_Fails_Structurally
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
      Diag   : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Programs.Invalid_Program,
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (not Result.Succeeded, "invalid program execution fails");
      Assert
        (Result.Termination = Sedlib.Execution.Invalid_Program,
         "invalid program reports invalid program termination");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Program_Not_Executable,
         "invalid program reports program-not-executable code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Program_Not_Executable)),
         "invalid program reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Program_Validation,
         "invalid program reports program-validation domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "invalid program reports error severity");
   end Invalid_Program_Execution_Fails_Structurally;

   procedure Execution_Statistics_Count_Input_Output_And_Hold
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("H;p");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("abc" & ASCII.LF);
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
      Assert (Result.Succeeded, "statistics execution succeeds");
      Assert
        (Result.Statistics.Input_Records_Read = 1,
         "statistics count input records");
      Assert
        (Result.Statistics.Output_Events_Emitted = 1,
         "statistics count accepted output events");
      Assert
        (Result.Statistics.Output_Bytes_Emitted = 4,
         "statistics count output bytes including terminator");
      Assert
        (Result.Statistics.Max_Hold_Space_Bytes = 4,
         "statistics track maximum hold space");
   end Execution_Statistics_Count_Input_Output_And_Hold;

   procedure Substitution_Succeeds_With_Large_Pattern_Space_Limit
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);

      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("s/a/b/g");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("aaa" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Limits  : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Options);
      Result  : Sedlib.Execution.Execution_Result;
   begin
      --  A caller embedding the engine in a stream editor legitimately raises
      --  the pattern-space bound far above the default. Substitution output
      --  storage must scale with the data rather than with the bound, so that
      --  a large bound stays a limit instead of becoming a stack overflow.
      Limits.Pattern_Space_Bytes := 2 ** 30;
      Limits.Hold_Space_Bytes := 2 ** 30;
      Sedlib.Options.Set_Limits (Options, Limits);

      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);

      Assert (Result.Succeeded, "substitution succeeds with a large limit");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "bbb" & ASCII.LF,
         "substitution output is correct with a large limit");
   end Substitution_Succeeds_With_Large_Pattern_Space_Limit;

   --  The regexp engine bounds pattern length itself, well below what
   --  Compile_Limits declares. Unless sedlib passes its own figure down, the
   --  engine's default is the one that binds and Expression_Bytes is a
   --  declared limit that does nothing -- which is how a 300-byte expression
   --  came to be refused while the record said 8192 were allowed.
   procedure Expression_Bytes_Limit_Reaches_The_Engine
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      --  Past the engine's own default length bound of 256 bytes, which is
      --  what this is about, and still inside its state ceiling.
      Long_Literal : constant String (1 .. 300) := [others => 'a'];
      Input        : constant String := Long_Literal & ASCII.LF;
   begin
      --  Far longer than the engine's own default bound, and well inside the
      --  limit sedlib declares.
      Assert
        (Run ("s/" & Long_Literal & "/matched/", Input) =
           "matched" & ASCII.LF,
         "an expression within Expression_Bytes compiles and matches");

      declare
         Options : Sedlib.Options.Compile_Options :=
           Sedlib.Options.Default_Compile_Options;
         Limits  : Sedlib.Options.Compile_Limits :=
           Sedlib.Options.Limits (Options);
      begin
         --  Lowering the declared limit must refuse the same expression, so
         --  the figure is shown to be doing the work rather than the engine
         --  simply having room.
         Limits.Expression_Bytes := 100;
         Sedlib.Options.Set_Limits (Options, Limits);
         Assert
           (not Sedlib.Compilation.Succeeded
              (Sedlib.Compilation.Compile
                 ("s/" & Long_Literal & "/matched/", Options)),
            "lowering Expression_Bytes refuses a long expression");
      end;
   end Expression_Bytes_Limit_Reaches_The_Engine;

   overriding procedure Register_Tests (Test : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (Test,
         Resource_Command_Policy_Rejects_Read_Command'Access,
         "resource command policy rejects r");
      Register_Routine
        (Test,
         Resource_Command_Policy_Rejects_Substitution_Write'Access,
         "resource command policy rejects substitution w");
      Register_Routine
        (Test,
         Script_Byte_Limit_Succeeds_At_Exact_Boundary'Access,
         "script byte limit succeeds at exact boundary");
      Register_Routine
        (Test,
         Regexp_Address_Expression_Limit_Fails_Compile'Access,
         "regexp address expression limit fails compile");
      Register_Routine
        (Test,
         Regexp_Address_Expression_Limit_Succeeds_At_Exact_Boundary'Access,
         "regexp address expression limit succeeds at exact boundary");
      Register_Routine
        (Test,
         Substitution_Expression_Limit_Fails_Compile'Access,
         "substitution expression limit fails compile");
      Register_Routine
        (Test,
         Substitution_Expression_Limit_Succeeds_At_Exact_Boundary'Access,
         "substitution expression limit succeeds at exact boundary");
      Register_Routine
        (Test,
         Substitution_Replacement_Limit_Fails_Compile'Access,
         "substitution replacement limit fails compile");
      Register_Routine
        (Test,
         Substitution_Replacement_Limit_Succeeds_At_Exact_Boundary'Access,
         "substitution replacement limit succeeds at exact boundary");
      Register_Routine
        (Test,
         Text_Operand_Limit_Succeeds_At_Exact_Boundary'Access,
         "text operand limit succeeds at exact boundary");
      Register_Routine
        (Test,
         Input_Record_Byte_Limit_Fails_Execution'Access,
         "input record byte limit fails execution");
      Register_Routine
        (Test,
         Input_Record_Byte_Limit_Succeeds_At_Exact_Boundary'Access,
         "input record byte limit succeeds at exact boundary");
      Register_Routine
        (Test,
         Pattern_Space_Limit_Fails_With_Stable_Diagnostic'Access,
         "pattern space limit fails with stable diagnostic");
      Register_Routine
        (Test,
         Hold_Space_Limit_Fails_With_Stable_Diagnostic'Access,
         "hold space limit fails with stable diagnostic");
      Register_Routine
        (Test,
         Execution_Text_Mode_Mismatch_Fails'Access,
         "execution text mode mismatch fails");
      Register_Routine
        (Test,
         UTF8_Mode_Invalid_Script_Fails_Compile'Access,
         "UTF-8 mode invalid script fails compile");
      Register_Routine
        (Test,
         UTF8_Mode_Invalid_Script_Span_Is_Byte_Based'Access,
         "UTF-8 mode invalid script span is byte based");
      Register_Routine
        (Test,
         UTF8_Mode_Treat_Invalid_Script_As_Bytes_Compiles'Access,
         "UTF-8 mode can treat invalid script bytes as bytes");
      Register_Routine
        (Test,
         UTF8_Mode_Invalid_Input_Fails_Execution'Access,
         "UTF-8 mode invalid input fails execution");
      Register_Routine
        (Test,
         UTF8_Mode_Treat_Invalid_Input_As_Bytes_Executes'Access,
         "UTF-8 mode can treat invalid input bytes as bytes");
      Register_Routine
        (Test,
         Option_Setters_Round_Trip_Policies'Access,
         "option setters round trip policies");
      Register_Routine
        (Test,
         Output_Event_Limit_Fails_As_Limit_Exceeded'Access,
         "output event limit fails as limit exceeded");
      Register_Routine
        (Test,
         Output_Event_Limit_Succeeds_At_Exact_Boundary'Access,
         "output event limit succeeds at exact boundary");
      Register_Routine
        (Test,
         Output_Byte_Limit_Fails_As_Limit_Exceeded'Access,
         "output byte limit fails as limit exceeded");
      Register_Routine
        (Test,
         Output_Byte_Limit_Succeeds_At_Exact_Boundary'Access,
         "output byte limit succeeds at exact boundary");
      Register_Routine
        (Test,
         Pending_Append_Event_Limit_Fails_Execution'Access,
         "pending append event limit fails execution");
      Register_Routine
        (Test,
         Pending_Append_Event_Limit_Succeeds_At_Exact_Boundary'Access,
         "pending append event limit succeeds at exact boundary");
      Register_Routine
        (Test,
         Pending_Append_Byte_Limit_Fails_Execution'Access,
         "pending append byte limit fails execution");
      Register_Routine
        (Test,
         Pending_Append_Byte_Limit_Succeeds_At_Exact_Boundary'Access,
         "pending append byte limit succeeds at exact boundary");
      Register_Routine
        (Test,
         Event_Queue_Size_Accounting_Is_Bounded'Access,
         "event queue size accounting is bounded");
      Register_Routine
        (Test,
         Event_Queue_Accepts_Exact_Pending_Boundary'Access,
         "event queue accepts exact pending boundary");
      Register_Routine
        (Test,
         Event_Queue_Rejects_Overflow_Atomically'Access,
         "event queue rejects overflow atomically");
      Register_Routine
        (Test,
         Invalid_Program_Execution_Fails_Structurally'Access,
         "invalid program execution fails structurally");
      Register_Routine
        (Test,
         Execution_Statistics_Count_Input_Output_And_Hold'Access,
         "execution statistics count input output and hold");
      Register_Routine
        (Test,
         Substitution_Succeeds_With_Large_Pattern_Space_Limit'Access,
         "substitution succeeds with a large pattern space limit");
      Register_Routine
        (Test,
         Expression_Bytes_Limit_Reaches_The_Engine'Access,
         "expression bytes limit reaches the regexp engine");
   end Register_Tests;
end Sedlib_Test_Suite.Limits;
