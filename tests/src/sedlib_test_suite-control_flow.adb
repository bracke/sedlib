with AUnit.Assertions;
with Sedlib.Compilation;
with Sedlib.Diagnostics;
with Sedlib.Execution;
with Sedlib.Input.Strings;
with Sedlib.Options;
with Sedlib.Output.Strings;
with Sedlib.Text;
with Sedlib_Test_Suite.Support;

package body Sedlib_Test_Suite.Control_Flow is
   use AUnit.Assertions;
   use type Sedlib.Diagnostics.Diagnostic_Code;
   use type Sedlib.Diagnostics.Domain;
   use type Sedlib.Diagnostics.Limit_Kind;
   use type Sedlib.Diagnostics.Severity;
   use type Sedlib.Execution.Termination_Reason;
   use type Sedlib.Text.Text_Value;
   use Sedlib_Test_Suite.Support;

   overriding function Name (Test : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (Test);
   begin
      return AUnit.Format ("sedlib control flow");
   end Name;

   procedure Extended_Periodic_Addressed_Group_Selects_Commands
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run_Extended
           ("2~2{p;s/[0-9]/x/}",
            "1" & ASCII.LF & "2" & ASCII.LF & "3" & ASCII.LF
            & "4" & ASCII.LF) =
           "1" & ASCII.LF & "2" & ASCII.LF & "x" & ASCII.LF
           & "3" & ASCII.LF & "4" & ASCII.LF & "x" & ASCII.LF,
         "periodic addressed groups guard all contained commands");
   end Extended_Periodic_Addressed_Group_Selects_Commands;

   procedure Extended_Zero_Regexp_Addressed_Group_Deletes_Range
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run_Extended
           ("0,/b/{d}", "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "c" & ASCII.LF,
         "0,/regexp/ addressed group starts active before first input");
   end Extended_Zero_Regexp_Addressed_Group_Deletes_Range;

   procedure Addressed_Group_Selects_Contained_Commands
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2{p;s/b/B/}", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "b" & ASCII.LF & "B" & ASCII.LF,
         "addressed group selects all contained commands together");
   end Addressed_Group_Selects_Contained_Commands;

   procedure Unselected_Group_Skips_Contained_Delete
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2{d};p", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "a" & ASCII.LF,
         "unselected group jumps over contained commands");
   end Unselected_Group_Skips_Contained_Delete;

   procedure Nested_Group_Uses_Independent_Guards
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2{/b/{p}}", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "b" & ASCII.LF & "b" & ASCII.LF,
         "nested groups lower to independent linear guards");
   end Nested_Group_Uses_Independent_Guards;

   procedure Branch_Can_Enter_Group_After_Guard
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("b inside;2{:inside;p}", "a" & ASCII.LF) =
           "a" & ASCII.LF & "a" & ASCII.LF,
         "branching to a label inside a group bypasses the group guard");
   end Branch_Can_Enter_Group_After_Guard;

   procedure Branch_Can_Enter_Nested_Group_After_Guards
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("b inside;2{/x/{:inside;p;s/a/A/}}", "a" & ASCII.LF) =
           "a" & ASCII.LF & "A" & ASCII.LF,
         "branching to a nested label bypasses outer and inner group guards");
   end Branch_Can_Enter_Nested_Group_After_Guards;

   procedure Branch_Into_Nested_Group_Continues_After_Inner_Group
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("b inside;2{/x/{:inside;p};s/a/A/}", "a" & ASCII.LF) =
           "a" & ASCII.LF & "A" & ASCII.LF,
         "branching into a nested group continues in the linear stream");
   end Branch_Into_Nested_Group_Continues_After_Inner_Group;

   procedure Branch_To_End_From_Inside_Nested_Group
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("b inside;2{/x/{:inside;b};s/a/A/};s/a/z/", "a" & ASCII.LF) =
           "a" & ASCII.LF,
         "bare b from inside a nested group branches to script end");
   end Branch_To_End_From_Inside_Nested_Group;

   procedure Unclosed_Group_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert (not Compile_Succeeds ("{p"), "unclosed group fails compile");
   end Unclosed_Group_Fails_Compile;

   procedure Unexpected_Group_End_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert (not Compile_Succeeds ("}"), "unexpected group end fails compile");
   end Unexpected_Group_End_Fails_Compile;

   procedure Command_Count_Limit_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Compile_Options);
   begin
      Limits.Command_Count := 1;
      Assert
        (not Compile_Succeeds ("p;p", Limits),
         "command count limit rejects one command beyond the limit");
   end Command_Count_Limit_Fails_Compile;

   procedure Command_Count_Limit_Succeeds_At_Exact_Boundary
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Compile_Options);
   begin
      Limits.Command_Count := 2;
      Assert
        (Compile_Succeeds ("p;p", Limits),
         "command count limit accepts exactly the configured maximum");
   end Command_Count_Limit_Succeeds_At_Exact_Boundary;

   procedure Label_Length_Limit_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Compile_Options);
   begin
      Limits.Label_Length := 1;
      Assert
        (not Compile_Succeeds (":ab", Limits),
         "label length limit rejects overlong labels");
   end Label_Length_Limit_Fails_Compile;

   procedure Label_Length_Limit_Succeeds_At_Exact_Boundary
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Compile_Options);
   begin
      Limits.Label_Length := 2;
      Assert
        (Compile_Succeeds (":ab", Limits),
         "label length limit accepts exactly the configured maximum");
   end Label_Length_Limit_Succeeds_At_Exact_Boundary;

   procedure Label_Count_Limit_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Compile_Options);
   begin
      Limits.Label_Count := 1;
      Assert
        (not Compile_Succeeds (":a;:b", Limits),
         "label count limit rejects one label beyond the limit");
   end Label_Count_Limit_Fails_Compile;

   procedure Label_Count_Limit_Succeeds_At_Exact_Boundary
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Compile_Options);
   begin
      Limits.Label_Count := 2;
      Assert
        (Compile_Succeeds (":a;:b", Limits),
         "label count limit accepts exactly the configured maximum");
   end Label_Count_Limit_Succeeds_At_Exact_Boundary;

   procedure Group_Depth_Limit_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Compile_Options);
   begin
      Limits.Group_Depth := 1;
      Assert
        (not Compile_Succeeds ("{{p}}", Limits),
         "group depth limit rejects nested group beyond the limit");
   end Group_Depth_Limit_Fails_Compile;

   procedure Group_Depth_Limit_Succeeds_At_Exact_Boundary
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Compile_Options);
   begin
      Limits.Group_Depth := 2;
      Assert
        (Compile_Succeeds ("{{p}}", Limits),
         "group depth limit accepts exactly the configured maximum");
   end Group_Depth_Limit_Succeeds_At_Exact_Boundary;

   procedure Branch_Skips_To_Label
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("b skip;p;:skip;s/a/A/", "a" & ASCII.LF) = "A" & ASCII.LF,
         "b branches to a resolved label");
   end Branch_Skips_To_Label;

   procedure Branch_To_End_Falls_Through_Cycle
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("b;p", "a" & ASCII.LF) = "a" & ASCII.LF,
         "bare b branches to end of script");
   end Branch_To_End_Falls_Through_Cycle;

   procedure Duplicate_Label_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (not Compile_Succeeds (":x;:x"),
         "duplicate labels are compilation errors");
   end Duplicate_Label_Fails_Compile;

   procedure Undefined_Label_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (not Compile_Succeeds ("b missing"),
         "undefined branch labels are compilation errors");
   end Undefined_Label_Fails_Compile;

   procedure Test_Branch_Taken_After_Substitution
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/a/A/;t end;p;:end", "a" & ASCII.LF) = "A" & ASCII.LF,
         "t branches when a substitution has succeeded");
   end Test_Branch_Taken_After_Substitution;

   procedure Test_Branch_Not_Taken_Without_Substitution
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/z/Z/;t end;p;:end", "a" & ASCII.LF) =
           "a" & ASCII.LF & "a" & ASCII.LF,
         "t does not branch without a successful substitution");
   end Test_Branch_Not_Taken_Without_Substitution;

   procedure Test_Branch_Resets_Substitution_State
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/a/A/;t after;:after;t end;p;:end", "a" & ASCII.LF) =
           "A" & ASCII.LF & "A" & ASCII.LF,
         "executed t resets substitution-success state");
   end Test_Branch_Resets_Substitution_State;

   procedure Addressed_Test_Branch_Unselected_Does_Not_Reset
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("s/a/A/;2t end;t end;p;:end", "a" & ASCII.LF) = "A" & ASCII.LF,
         "unselected addressed t does not reset substitution-success state");
   end Addressed_Test_Branch_Unselected_Does_Not_Reset;

   procedure Extended_T_Fails_In_Portable_Mode
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (not Compile_Succeeds ("T end;:end"),
         "T is rejected in portable mode");
   end Extended_T_Fails_In_Portable_Mode;

   procedure Extended_Q_R_W_Fail_In_Portable_Mode
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert (not Compile_Succeeds ("Q"), "Q is rejected in portable mode");
      Assert (not Compile_Succeeds ("R res"), "R is rejected in portable mode");
      Assert (not Compile_Succeeds ("W out"), "W is rejected in portable mode");
   end Extended_Q_R_W_Fail_In_Portable_Mode;

   procedure Extended_T_Branches_Without_Substitution
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run_Extended ("T end;p;:end", "a" & ASCII.LF) = "a" & ASCII.LF,
         "T branches when no substitution succeeded");
   end Extended_T_Branches_Without_Substitution;

   procedure Extended_T_Does_Not_Branch_After_Substitution
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run_Extended ("s/a/A/;T end;p;:end", "a" & ASCII.LF) =
           "A" & ASCII.LF & "A" & ASCII.LF,
         "T does not branch after successful substitution");
   end Extended_T_Does_Not_Branch_After_Substitution;

   procedure Extended_T_Resets_Substitution_State
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run_Extended ("s/a/A/;T after;t end;p;:after;p;:end", "a" & ASCII.LF) =
           "A" & ASCII.LF & "A" & ASCII.LF & "A" & ASCII.LF,
         "selected T resets substitution-success state");
   end Extended_T_Resets_Substitution_State;

   procedure Extended_Q_Suppresses_Automatic_Output
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run_Extended ("a after;Q", "a" & ASCII.LF & "b" & ASCII.LF) =
           "after" & ASCII.LF,
         "Q suppresses pattern output but flushes pending append events");
   end Extended_Q_Suppresses_Automatic_Output;

   procedure Branch_Limit_Fails_Execution
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile (":again;b again");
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
      Assert (Sedlib.Compilation.Succeeded (Compiled), "loop script compiles");
      Limits.Branches_Per_Cycle := 3;
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (not Result.Succeeded, "branch loop fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Limit_Exceeded,
         "branch loop terminates with limit exceeded");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Branch_Limit_Exceeded,
         "branch limit reports stable diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Branch_Limit_Exceeded)),
         "branch limit reports stable diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Limit_Enforcement,
         "branch limit reports limit domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "branch limit reports error severity");
      Assert
        (Diag.Limit = Sedlib.Diagnostics.Branches_Per_Cycle,
         "branch limit reports branches-per-cycle limit kind");
      Assert
        (Diag.Actual = 4,
         "branch limit reports attempted branch");
      Assert
        (Diag.Allowed = 3,
         "branch limit reports allowed branches");
   end Branch_Limit_Fails_Execution;

   overriding procedure Register_Tests (Test : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (Test,
         Extended_Periodic_Addressed_Group_Selects_Commands'Access,
         "periodic addressed group selects commands");
      Register_Routine
        (Test,
         Extended_Zero_Regexp_Addressed_Group_Deletes_Range'Access,
         "0 regexp addressed group deletes range");
      Register_Routine
        (Test,
         Addressed_Group_Selects_Contained_Commands'Access,
         "addressed group selects contained commands");
      Register_Routine
        (Test,
         Unselected_Group_Skips_Contained_Delete'Access,
         "unselected group skips contained delete");
      Register_Routine
        (Test,
         Nested_Group_Uses_Independent_Guards'Access,
         "nested group uses independent guards");
      Register_Routine
        (Test,
         Branch_Can_Enter_Group_After_Guard'Access,
         "branch can enter group after guard");
      Register_Routine
        (Test,
         Branch_Can_Enter_Nested_Group_After_Guards'Access,
         "branch can enter nested group after guards");
      Register_Routine
        (Test,
         Branch_Into_Nested_Group_Continues_After_Inner_Group'Access,
         "branch into nested group continues linearly");
      Register_Routine
        (Test,
         Branch_To_End_From_Inside_Nested_Group'Access,
         "branch to end from inside nested group");
      Register_Routine
        (Test,
         Unclosed_Group_Fails_Compile'Access,
         "unclosed group fails compile");
      Register_Routine
        (Test,
         Unexpected_Group_End_Fails_Compile'Access,
         "unexpected group end fails compile");
      Register_Routine
        (Test,
         Command_Count_Limit_Fails_Compile'Access,
         "command count limit fails compile");
      Register_Routine
        (Test,
         Command_Count_Limit_Succeeds_At_Exact_Boundary'Access,
         "command count limit succeeds at exact boundary");
      Register_Routine
        (Test,
         Label_Length_Limit_Fails_Compile'Access,
         "label length limit fails compile");
      Register_Routine
        (Test,
         Label_Length_Limit_Succeeds_At_Exact_Boundary'Access,
         "label length limit succeeds at exact boundary");
      Register_Routine
        (Test,
         Label_Count_Limit_Fails_Compile'Access,
         "label count limit fails compile");
      Register_Routine
        (Test,
         Label_Count_Limit_Succeeds_At_Exact_Boundary'Access,
         "label count limit succeeds at exact boundary");
      Register_Routine
        (Test,
         Group_Depth_Limit_Fails_Compile'Access,
         "group depth limit fails compile");
      Register_Routine
        (Test,
         Group_Depth_Limit_Succeeds_At_Exact_Boundary'Access,
         "group depth limit succeeds at exact boundary");
      Register_Routine
        (Test,
         Branch_Skips_To_Label'Access,
         "b branches to label");
      Register_Routine
        (Test,
         Branch_To_End_Falls_Through_Cycle'Access,
         "bare b branches to end");
      Register_Routine
        (Test,
         Duplicate_Label_Fails_Compile'Access,
         "duplicate label fails compile");
      Register_Routine
        (Test,
         Undefined_Label_Fails_Compile'Access,
         "undefined label fails compile");
      Register_Routine
        (Test,
         Test_Branch_Taken_After_Substitution'Access,
         "t branches after substitution");
      Register_Routine
        (Test,
         Test_Branch_Not_Taken_Without_Substitution'Access,
         "t does not branch without substitution");
      Register_Routine
        (Test,
         Test_Branch_Resets_Substitution_State'Access,
         "t resets substitution state");
      Register_Routine
        (Test,
         Addressed_Test_Branch_Unselected_Does_Not_Reset'Access,
         "unselected addressed t does not reset");
      Register_Routine
        (Test,
         Extended_T_Fails_In_Portable_Mode'Access,
         "T fails in portable mode");
      Register_Routine
        (Test,
         Extended_Q_R_W_Fail_In_Portable_Mode'Access,
         "Q R W fail in portable mode");
      Register_Routine
        (Test,
         Extended_T_Branches_Without_Substitution'Access,
         "T branches without substitution");
      Register_Routine
        (Test,
         Extended_T_Does_Not_Branch_After_Substitution'Access,
         "T does not branch after substitution");
      Register_Routine
        (Test,
         Extended_T_Resets_Substitution_State'Access,
         "T resets substitution state");
      Register_Routine
        (Test,
         Extended_Q_Suppresses_Automatic_Output'Access,
         "Q suppresses automatic output");
      Register_Routine
        (Test,
         Branch_Limit_Fails_Execution'Access,
         "branch limit fails execution");
   end Register_Tests;
end Sedlib_Test_Suite.Control_Flow;
