with Ada.Text_IO;
with Sedlib.Compilation;
with Sedlib.Execution;
with Sedlib.Input.Strings;
with Sedlib.Output.Strings;
with Sedlib.Resources;
with Sedlib.Text;

procedure Resource_Provider is
   type Memory_Provider is new Sedlib.Resources.Resource_Provider with record
      Written : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
   end record;

   overriding function Read_All
     (Provider : in out Memory_Provider; Name : String)
      return Sedlib.Resources.Resource_Result;

   overriding function Read_Record
     (Provider : in out Memory_Provider; Name : String)
      return Sedlib.Resources.Resource_Result;

   overriding function Write_All
     (Provider       : in out Memory_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result;

   overriding function Write_First_Line
     (Provider       : in out Memory_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result;

   overriding function Read_All
     (Provider : in out Memory_Provider; Name : String)
      return Sedlib.Resources.Resource_Result
   is
      pragma Unreferenced (Provider);
   begin
      if Name = "extra" then
         return
           (Status         => Sedlib.Resources.Resource_Success,
            Text           => Sedlib.Text.To_Text ("from resource"),
            Has_Terminator => True,
            Diagnostic     => <>);
      end if;

      return (Status => Sedlib.Resources.Unknown_Resource, others => <>);
   end Read_All;

   overriding function Read_Record
     (Provider : in out Memory_Provider; Name : String)
      return Sedlib.Resources.Resource_Result
   is
   begin
      return Read_All (Provider, Name);
   end Read_Record;

   overriding function Write_All
     (Provider       : in out Memory_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result
   is
      pragma Unreferenced (Name, Has_Terminator);
   begin
      Provider.Written := Text;
      return (Status => Sedlib.Resources.Resource_Success, others => <>);
   end Write_All;

   overriding function Write_First_Line
     (Provider       : in out Memory_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result
   is
   begin
      return Write_All (Provider, Name, Text, Has_Terminator);
   end Write_First_Line;

   Compiled : constant Sedlib.Compilation.Compilation_Result :=
     Sedlib.Compilation.Compile ("r extra");
   Source : Sedlib.Input.Strings.String_Source :=
     Sedlib.Input.Strings.To_Source ("input" & ASCII.LF);
   Sink      : Sedlib.Output.Strings.String_Sink;
   Provider  : aliased Memory_Provider;
   Result    : Sedlib.Execution.Execution_Result;
begin
   if Sedlib.Compilation.Succeeded (Compiled) then
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);
   end if;

   if Result.Succeeded then
      Ada.Text_IO.Put (Sedlib.Output.Strings.Output_String (Sink));
   else
      Ada.Text_IO.Put_Line ("execution failed");
   end if;
end Resource_Provider;
