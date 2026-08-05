with Ada.Streams;

package Sedlib.Input.Streams is
   type Stream_Source is new Sedlib.Input.Record_Source with private;

   function From_Stream
     (Stream : not null access Ada.Streams.Root_Stream_Type'Class;
      Name   : String := "")
      return Stream_Source;

   overriding function Read
     (Source : in out Stream_Source) return Sedlib.Input.Read_Result;

private
   type Stream_Source is new Sedlib.Input.Record_Source with record
      Stream : access Ada.Streams.Root_Stream_Type'Class := null;
      Name   : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Done   : Boolean := False;
   end record;
end Sedlib.Input.Streams;
