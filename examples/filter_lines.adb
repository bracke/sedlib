with Ada.Text_IO;
with Sedlib.Compilation;
with Sedlib.Execution;
with Sedlib.Input.Strings;
with Sedlib.Options;
with Sedlib.Output.Strings;

procedure Filter_Lines is
   Compiled : constant Sedlib.Compilation.Compilation_Result :=
     Sedlib.Compilation.Compile ("/keep/p");
   Source : Sedlib.Input.Strings.String_Source :=
     Sedlib.Input.Strings.To_Source
       ("keep one" & ASCII.LF & "drop" & ASCII.LF & "keep two" & ASCII.LF);
   Sink    : Sedlib.Output.Strings.String_Sink;
   Options : Sedlib.Options.Execution_Options :=
     Sedlib.Options.Default_Execution_Options;
   Result  : Sedlib.Execution.Execution_Result;
begin
   Sedlib.Options.Set_Automatic_Output (Options, False);
   if Sedlib.Compilation.Succeeded (Compiled) then
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
   end if;

   if Result.Succeeded then
      Ada.Text_IO.Put (Sedlib.Output.Strings.Output_String (Sink));
   else
      Ada.Text_IO.Put_Line ("execution failed");
   end if;
end Filter_Lines;
