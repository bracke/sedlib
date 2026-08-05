with Ada.Text_IO;
with Sedlib.Compilation;
with Sedlib.Execution;
with Sedlib.Input.Strings;
with Sedlib.Output;
with Sedlib.Text;

procedure Custom_Sink is
   type Counting_Sink is new Sedlib.Output.Event_Sink with record
      Events : Natural := 0;
      Bytes  : Natural := 0;
   end record;

   overriding function Emit
     (Sink  : in out Counting_Sink;
      Event : Sedlib.Output.Output_Event) return Sedlib.Output.Sink_Result;

   overriding function Emit
     (Sink  : in out Counting_Sink;
      Event : Sedlib.Output.Output_Event) return Sedlib.Output.Sink_Result
   is
   begin
      Sink.Events := Sink.Events + 1;
      Sink.Bytes := Sink.Bytes + Sedlib.Text.Length (Event.Text);
      if Event.Has_Terminator then
         Sink.Bytes := Sink.Bytes + 1;
      end if;
      return (Status => Sedlib.Output.Accepted, others => <>);
   end Emit;

   Compiled : constant Sedlib.Compilation.Compilation_Result :=
     Sedlib.Compilation.Compile ("p");
   Source : Sedlib.Input.Strings.String_Source :=
     Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
   Sink   : Counting_Sink;
   Result : Sedlib.Execution.Execution_Result;
begin
   if Sedlib.Compilation.Succeeded (Compiled) then
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
   end if;

   if Result.Succeeded then
      Ada.Text_IO.Put_Line ("events:" & Natural'Image (Sink.Events));
      Ada.Text_IO.Put_Line ("bytes:" & Natural'Image (Sink.Bytes));
   else
      Ada.Text_IO.Put_Line ("execution failed");
   end if;
end Custom_Sink;
