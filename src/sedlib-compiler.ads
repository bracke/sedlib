with Sedlib.Diagnostics;
with Sedlib.Options;
with Sedlib.Programs;
with Sedlib.Text;

private package Sedlib.Compiler is
   function Create_Program
     (Script      : String;
      Options     : Sedlib.Options.Compile_Options;
      Diagnostics : Sedlib.Diagnostics.Diagnostic_List)
      return Sedlib.Programs.Program;
end Sedlib.Compiler;
