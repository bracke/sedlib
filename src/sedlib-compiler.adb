package body Sedlib.Compiler is
   function Create_Program
     (Script      : String;
      Options     : Sedlib.Options.Compile_Options;
      Diagnostics : Sedlib.Diagnostics.Diagnostic_List)
      return Sedlib.Programs.Program
   is
   begin
      return
        Sedlib.Programs.Create
          (Sedlib.Text.To_Text (Script),
           Sedlib.Options.Mode (Options),
           Sedlib.Options.Text (Options),
           Diagnostics);
   end Create_Program;
end Sedlib.Compiler;
