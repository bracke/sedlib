with Sedlib.Compilation;
with Sedlib.Execution;
with Sedlib.Options;
with Sedlib.Programs;

package Sedlib.Convenience is
   subtype Compilation_Result is Sedlib.Compilation.Compilation_Result;
   subtype Program is Sedlib.Programs.Program;
   subtype Transform_Result is Sedlib.Execution.Transform_Result;

   function Compile
     (Script  : String;
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options)
      return Compilation_Result renames Sedlib.Compilation.Compile;

   function Transform
     (Program : Sedlib.Programs.Program;
      Input   : String;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options)
      return Transform_Result;

   function Transform
     (Script          : String;
      Input           : String;
      Compile_Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Run_Options     : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options)
      return Transform_Result;
end Sedlib.Convenience;
