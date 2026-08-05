with Sedlib.Input.Strings;
with Sedlib.Output.Strings;

package body Sedlib.Convenience is
   function Transform
     (Program : Sedlib.Programs.Program;
      Input   : String;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options)
      return Transform_Result
   is
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source (Input);
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program => Program,
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      return Sedlib.Execution.To_Transform_Result (Result, Sink);
   end Transform;

   function Transform
     (Script          : String;
      Input           : String;
      Compile_Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Run_Options     : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options)
      return Transform_Result
   is
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile (Script, Compile_Options);
   begin
      if not Sedlib.Compilation.Succeeded (Compiled) then
         return Sedlib.Execution.From_Compilation_Failure (Compiled);
      end if;

      return Transform
        (Sedlib.Compilation.Compiled_Program (Compiled), Input, Run_Options);
   end Transform;
end Sedlib.Convenience;
