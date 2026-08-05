with Ada.Streams;
with Ada.Text_IO;
with Sedlib.Compilation;
with Sedlib.Execution;
with Sedlib.Input.Streams;
with Sedlib.Output.Strings;
with Sedlib.Text;

procedure Stream_Transform is
   use type Ada.Streams.Stream_Element_Offset;

   type Memory_Stream is new Ada.Streams.Root_Stream_Type with record
      Data   : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Cursor : Natural := 1;
   end record;

   overriding procedure Read
     (Stream : in out Memory_Stream;
      Item   : out Ada.Streams.Stream_Element_Array;
      Last   : out Ada.Streams.Stream_Element_Offset);

   overriding procedure Write
     (Stream : in out Memory_Stream;
      Item   : Ada.Streams.Stream_Element_Array);

   overriding procedure Read
     (Stream : in out Memory_Stream;
      Item   : out Ada.Streams.Stream_Element_Array;
      Last   : out Ada.Streams.Stream_Element_Offset)
   is
      Data : constant String := Sedlib.Text.To_String (Stream.Data);
   begin
      if Stream.Cursor > Data'Last then
         Last := Item'First - Ada.Streams.Stream_Element_Offset'(1);
         return;
      end if;

      Item (Item'First) :=
        Ada.Streams.Stream_Element (Character'Pos (Data (Stream.Cursor)));
      Last := Item'First;
      Stream.Cursor := Stream.Cursor + 1;
   end Read;

   overriding procedure Write
     (Stream : in out Memory_Stream;
      Item   : Ada.Streams.Stream_Element_Array)
   is
      pragma Unreferenced (Stream, Item);
   begin
      null;
   end Write;

   Stream : aliased Memory_Stream :=
     (Ada.Streams.Root_Stream_Type with
      Data   => Sedlib.Text.To_Text ("one" & ASCII.LF & "two"),
      Cursor => 1);
   Source : Sedlib.Input.Streams.Stream_Source :=
     Sedlib.Input.Streams.From_Stream (Stream'Access, "memory");
   Compiled : constant Sedlib.Compilation.Compilation_Result :=
     Sedlib.Compilation.Compile ("s/o/O/g");
   Sink   : Sedlib.Output.Strings.String_Sink;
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
      Ada.Text_IO.Put (Sedlib.Output.Strings.Output_String (Sink));
   else
      Ada.Text_IO.Put_Line ("execution failed");
   end if;
end Stream_Transform;
