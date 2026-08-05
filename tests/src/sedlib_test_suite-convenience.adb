with AUnit.Assertions;
with Sedlib.Compilation;
with Sedlib.Convenience;
with Sedlib.Diagnostics;
with Sedlib.Execution;
with Sedlib.Input.Strings;
with Sedlib.Options;
with Sedlib.Output.Strings;
with Sedlib.Programs;
with Sedlib.Text;
with Sedlib_Test_Suite.Support;

package body Sedlib_Test_Suite.Convenience is
   use AUnit.Assertions;
   use type Sedlib.Execution.Execution_Statistics;
   use type Sedlib.Execution.Termination_Reason;
   use type Sedlib.Text.Text_Value;
   use Sedlib_Test_Suite.Support;

   overriding function Name (Test : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (Test);
   begin
      return AUnit.Format ("sedlib convenience");
   end Name;

   procedure Root_Transform_Script_Executes_String_Input
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Result : constant Sedlib.Convenience.Transform_Result :=
        Sedlib.Convenience.Transform
          ("s/world/sedlib/", "hello world" & ASCII.LF);
   begin
      Assert (Result.Execution.Succeeded, "root transform succeeds");
      Assert
        (Sedlib.Text.To_String (Result.Output) = "hello sedlib" & ASCII.LF,
         "root transform returns flattened output");
   end Root_Transform_Script_Executes_String_Input;

   procedure Root_Transform_Compiled_Program_Reuses_Program
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Convenience.Compilation_Result :=
        Sedlib.Convenience.Compile ("s/a/A/g");
      Result : Sedlib.Convenience.Transform_Result;
   begin
      Assert (Sedlib.Compilation.Succeeded (Compiled), "root compile succeeds");
      Result :=
        Sedlib.Convenience.Transform
          (Sedlib.Compilation.Compiled_Program (Compiled),
           "alpha" & ASCII.LF);
      Assert (Result.Execution.Succeeded, "compiled transform succeeds");
      Assert
        (Sedlib.Text.To_String (Result.Output) = "AlphA" & ASCII.LF,
         "compiled root transform returns output");
   end Root_Transform_Compiled_Program_Reuses_Program;

   procedure Compiled_Program_Can_Run_Concurrently
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Script : constant String := "h;g";
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile (Script);
      Program : constant Sedlib.Programs.Program :=
        Sedlib.Compilation.Compiled_Program (Compiled);

      function Worker_Input (Id : Positive) return String is
      begin
         case Id is
            when 1 =>
               return "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF;
            when 2 =>
               return "aa" & ASCII.LF & "ca" & ASCII.LF;
            when 3 =>
               return "b" & ASCII.LF & "a" & ASCII.LF;
            when others =>
               return "a" & ASCII.LF;
         end case;
      end Worker_Input;

      task type Worker (Id : Positive; Cancel : Boolean) is
         entry Start;
         entry Collect
           (Output      : out Sedlib.Text.Text_Value;
            Succeeded   : out Boolean;
            Termination : out Sedlib.Execution.Termination_Reason;
            Statistics  : out Sedlib.Execution.Execution_Statistics);
         pragma Storage_Size (4 * 1024 * 1024);
      end Worker;

      task body Worker is
         Source : Sedlib.Input.Strings.String_Source :=
           Sedlib.Input.Strings.To_Source (Worker_Input (Id));
         Sink   : Sedlib.Output.Strings.String_Sink;
         Result : Sedlib.Execution.Execution_Result;
         Cancellation : aliased Always_Cancelled;
         Task_Output : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
         Task_Success : Boolean := False;
         Task_Termination : Sedlib.Execution.Termination_Reason :=
           Sedlib.Execution.Execution_Failure;
         Task_Statistics : Sedlib.Execution.Execution_Statistics :=
           (others => <>);
      begin
         accept Start;

         begin
            if Cancel then
               Sedlib.Execution.Execute
                 (Program      => Program,
                  Source       => Source,
                  Sink         => Sink,
                  Result       => Result,
                  Cancellation => Cancellation'Access);
            else
               Sedlib.Execution.Execute
                 (Program => Program,
                  Source  => Source,
                  Sink    => Sink,
                  Result  => Result);
            end if;

            Task_Output :=
              Sedlib.Text.To_Text (Sedlib.Output.Strings.Output_String (Sink));
            Task_Success := Result.Succeeded;
            Task_Termination := Result.Termination;
            Task_Statistics := Result.Statistics;
         exception
            when others =>
               null;
         end;

         accept Collect
           (Output      : out Sedlib.Text.Text_Value;
            Succeeded   : out Boolean;
            Termination : out Sedlib.Execution.Termination_Reason;
            Statistics  : out Sedlib.Execution.Execution_Statistics)
         do
            Output := Task_Output;
            Succeeded := Task_Success;
            Termination := Task_Termination;
            Statistics := Task_Statistics;
         end Collect;
      exception
         when others =>
            null;
      end Worker;

   begin
      Assert (Sedlib.Compilation.Succeeded (Compiled), "shared script compiles");

      declare
         Worker_1 : Worker (1, False);
         Worker_2 : Worker (2, False);
         Worker_3 : Worker (3, False);
         Worker_4 : Worker (4, True);
         Output_1 : Sedlib.Text.Text_Value;
         Output_2 : Sedlib.Text.Text_Value;
         Output_3 : Sedlib.Text.Text_Value;
         Output_4 : Sedlib.Text.Text_Value;
         Success_1 : Boolean;
         Success_2 : Boolean;
         Success_3 : Boolean;
         Success_4 : Boolean;
         Termination_1 : Sedlib.Execution.Termination_Reason;
         Termination_2 : Sedlib.Execution.Termination_Reason;
         Termination_3 : Sedlib.Execution.Termination_Reason;
         Termination_4 : Sedlib.Execution.Termination_Reason;
         Statistics_1 : Sedlib.Execution.Execution_Statistics;
         Statistics_2 : Sedlib.Execution.Execution_Statistics;
         Statistics_3 : Sedlib.Execution.Execution_Statistics;
         Statistics_4 : Sedlib.Execution.Execution_Statistics;
      begin
         Worker_1.Start;
         Worker_2.Start;
         Worker_3.Start;
         Worker_4.Start;
         Worker_1.Collect
           (Output_1, Success_1, Termination_1, Statistics_1);
         Worker_2.Collect
           (Output_2, Success_2, Termination_2, Statistics_2);
         Worker_3.Collect
           (Output_3, Success_3, Termination_3, Statistics_3);
         Worker_4.Collect
           (Output_4, Success_4, Termination_4, Statistics_4);

         Assert
           (Success_1 and then Success_2 and then Success_3,
            "noncancelled workers succeed");
         Assert
           (Termination_1 = Sedlib.Execution.Completed_Input,
            "worker 1 completes input");
         Assert
           (Termination_2 = Sedlib.Execution.Completed_Input,
            "worker 2 completes input");
         Assert
           (Termination_3 = Sedlib.Execution.Completed_Input,
            "worker 3 completes input");
         Assert
           (Sedlib.Text.To_String (Output_1) =
            Worker_Input (1),
            "worker 1 output matches source input");
         Assert
           (Sedlib.Text.To_String (Output_2) =
            Worker_Input (2),
            "worker 2 output matches source input");
         Assert
           (Sedlib.Text.To_String (Output_3) =
            Worker_Input (3),
            "worker 3 output matches source input");
         Assert
           (Statistics_1.Input_Records_Read = 3,
            "worker 1 statistics stay local");
         Assert
           (Statistics_2.Input_Records_Read = 2,
            "worker 2 statistics stay local");
         Assert
           (Statistics_3.Input_Records_Read = 2,
            "worker 3 statistics stay local");
         Assert
           ((not Success_4) and then Termination_4 = Sedlib.Execution.Cancelled,
            "one cancellation remains local");
         Assert
           (Sedlib.Text.Is_Empty (Output_4),
            "cancelled worker emits no output");
      end;
   end Compiled_Program_Can_Run_Concurrently;

   procedure Root_Transform_Honors_Run_Options
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result  : Sedlib.Convenience.Transform_Result;
   begin
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Result :=
        Sedlib.Convenience.Transform
          ("", "a" & ASCII.LF, Run_Options => Options);
      Assert (Result.Execution.Succeeded, "root transform succeeds");
      Assert
        (Sedlib.Text.To_String (Result.Output) = "",
         "root transform honors disabled automatic output");
   end Root_Transform_Honors_Run_Options;

   procedure Root_Transform_Invalid_Script_Returns_Diagnostics
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Result : constant Sedlib.Convenience.Transform_Result :=
        Sedlib.Convenience.Transform ("s/a", "a" & ASCII.LF);
   begin
      Assert (not Result.Execution.Succeeded, "invalid script fails structurally");
      Assert
        (Result.Execution.Termination = Sedlib.Execution.Invalid_Program,
         "invalid script maps to invalid program termination");
      Assert
        (Sedlib.Diagnostics.Length (Result.Execution.Diagnostics) > 0,
         "compilation diagnostics are preserved");
   end Root_Transform_Invalid_Script_Returns_Diagnostics;

   procedure Root_Transform_Runtime_Limit_Returns_Diagnostics
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Limits : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Options);
      Result : Sedlib.Convenience.Transform_Result;
   begin
      Limits.Output_Bytes := 1;
      Sedlib.Options.Set_Limits (Options, Limits);
      Result :=
        Sedlib.Convenience.Transform
          ("", "ab" & ASCII.LF, Run_Options => Options);
      Assert
        (not Result.Execution.Succeeded,
         "convenience transform reports runtime limit failure");
      Assert
        (Result.Execution.Termination = Sedlib.Execution.Limit_Exceeded,
         "convenience transform preserves limit termination");
      Assert
        (Sedlib.Diagnostics.Length (Result.Execution.Diagnostics) > 0,
         "convenience transform preserves runtime diagnostics");
   end Root_Transform_Runtime_Limit_Returns_Diagnostics;

   overriding procedure Register_Tests (Test : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (Test,
         Root_Transform_Script_Executes_String_Input'Access,
         "root transform script executes string input");
      Register_Routine
        (Test,
         Root_Transform_Compiled_Program_Reuses_Program'Access,
         "root transform compiled program reuses program");
      Register_Routine
        (Test,
         Compiled_Program_Can_Run_Concurrently'Access,
         "compiled program can run concurrently");
      Register_Routine
        (Test,
         Root_Transform_Honors_Run_Options'Access,
         "root transform honors run options");
      Register_Routine
        (Test,
         Root_Transform_Invalid_Script_Returns_Diagnostics'Access,
         "root transform invalid script returns diagnostics");
      Register_Routine
        (Test,
         Root_Transform_Runtime_Limit_Returns_Diagnostics'Access,
         "root transform runtime limit returns diagnostics");
   end Register_Tests;
end Sedlib_Test_Suite.Convenience;
