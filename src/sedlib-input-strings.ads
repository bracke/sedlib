package Sedlib.Input.Strings is
   type String_Source is new Sedlib.Input.Record_Source with private;

   function To_Source (Value : String; Name : String := "") return String_Source;
   overriding function Read
     (Source : in out String_Source) return Sedlib.Input.Read_Result;

private
   type String_Access is access String;
   type String_Source is new Sedlib.Input.Record_Source with record
      Data   : String_Access := null;
      Cursor : Natural := 1;
      Name   : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
   end record;
end Sedlib.Input.Strings;
