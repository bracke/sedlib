with Ada.Text_IO;
with Sedlib.Compilation;
with Sedlib.Execution;
with Sedlib.Input.Strings;
with Sedlib.Output.Strings;

procedure Cancellation is
   use type Sedlib.Execution.Termination_Reason;

   type Always_Cancelled is new Sedlib.Execution.Cancellation_Source with null record;

   overriding function Is_Cancelled (Source : Always_Cancelled) return Boolean;

   overriding function Is_Cancelled (Source : Always_Cancelled) return Boolean is
      pragma Unreferenced (Source);
   begin
      return True;
   end Is_Cancelled;

   Cancel : aliased Always_Cancelled;
   Compiled : constant Sedlib.Compilation.Compilation_Result :=
     Sedlib.Compilation.Compile ("p");
   Source : Sedlib.Input.Strings.String_Source :=
     Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
   Sink   : Sedlib.Output.Strings.String_Sink;
   Result : Sedlib.Execution.Execution_Result;
begin
   if Sedlib.Compilation.Succeeded (Compiled) then
      Sedlib.Execution.Execute
        (Program      => Sedlib.Compilation.Compiled_Program (Compiled),
         Source       => Source,
         Sink         => Sink,
         Result       => Result,
         Cancellation => Cancel'Access);
   end if;

   if Result.Termination = Sedlib.Execution.Cancelled then
      Ada.Text_IO.Put_Line ("cancelled");
   else
      Ada.Text_IO.Put_Line ("not cancelled");
   end if;
end Cancellation;
