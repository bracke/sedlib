with AUnit.Assertions;
with Sedlib.Compilation;
with Sedlib.Execution;
with Sedlib.Input.Strings;
with Sedlib.Output.Strings;

package body Sedlib_Test_Suite.Smoke is
   use AUnit.Assertions;

   overriding function Name (Test : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (Test);
   begin
      return AUnit.Format ("sedlib smoke");
   end Name;

   procedure Empty_Script_Replays_Input (Test : in out AUnit.Test_Cases.Test_Case'Class) is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF & "b");
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
   begin
      Assert (Sedlib.Compilation.Succeeded (Compiled), "empty script compiles");
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (Result.Succeeded, "execution succeeds");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "a" & ASCII.LF & "b",
         "automatic output preserves final unterminated record");
   end Empty_Script_Replays_Input;

   overriding procedure Register_Tests (Test : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (Test,
         Empty_Script_Replays_Input'Access,
         "empty script replays input");
   end Register_Tests;
end Sedlib_Test_Suite.Smoke;
