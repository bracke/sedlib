with Ada.Text_IO;
with Sedlib.Compilation;
with Sedlib.Execution;
with Sedlib.Input.Strings;
with Sedlib.Output.Strings;
with Sedlib.Programs;

procedure Compile_Once is
   Compiled : constant Sedlib.Compilation.Compilation_Result :=
     Sedlib.Compilation.Compile ("s/a/A/g");

   procedure Run_One (Program : Sedlib.Programs.Program; Input : String) is
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source (Input);
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program => Program,
         Source  => Source,
         Sink    => Sink,
         Result  => Result);

      if Result.Succeeded then
         Ada.Text_IO.Put (Sedlib.Output.Strings.Output_String (Sink));
      else
         Ada.Text_IO.Put_Line ("execution failed");
      end if;
   end Run_One;
begin
   if Sedlib.Compilation.Succeeded (Compiled) then
      declare
         Program : constant Sedlib.Programs.Program :=
           Sedlib.Compilation.Compiled_Program (Compiled);
      begin
         Run_One (Program, "alpha" & ASCII.LF);
         Run_One (Program, "beta" & ASCII.LF);
      end;
   else
      Ada.Text_IO.Put_Line ("compilation failed");
   end if;
end Compile_Once;
