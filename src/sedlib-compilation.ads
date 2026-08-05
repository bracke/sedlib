with Sedlib.Diagnostics;
with Sedlib.Options;
with Sedlib.Programs;

package Sedlib.Compilation is
   type Compilation_Result is private;

   function Compile
     (Script  : String;
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options)
      return Compilation_Result;

   function Succeeded (Result : Compilation_Result) return Boolean;
   function Diagnostics (Result : Compilation_Result)
      return Sedlib.Diagnostics.Diagnostic_List;
   function Compiled_Program (Result : Compilation_Result)
      return Sedlib.Programs.Program
      with Pre => Succeeded (Result);

private
   type Compilation_Result is record
      Success : Boolean := False;
      Program : Sedlib.Programs.Program := Sedlib.Programs.Invalid_Program;
      Diags   : Sedlib.Diagnostics.Diagnostic_List :=
        Sedlib.Diagnostics.Empty_List;
   end record;
end Sedlib.Compilation;
