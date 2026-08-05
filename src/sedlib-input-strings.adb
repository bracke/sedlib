with Sedlib.Text;

package body Sedlib.Input.Strings is
   function To_Source (Value : String; Name : String := "") return String_Source is
   begin
      return
        (Data   => new String'(Value),
         Cursor => 1,
         Name   => Sedlib.Text.To_Text (Name));
   end To_Source;

   overriding function Read
     (Source : in out String_Source) return Sedlib.Input.Read_Result
   is
      LF     : Natural := 0;
      First  : Natural;
      Last   : Natural;
      Has_LF : Boolean := False;
   begin
      if Source.Data = null or else Source.Cursor > Source.Data'Length then
         return (Status => Sedlib.Input.End_Of_Input, others => <>);
      end if;

      First := Source.Cursor;
      for I in First .. Source.Data'Length loop
         if Source.Data (I) = ASCII.LF then
            LF := I;
            Has_LF := True;
            exit;
         end if;
      end loop;

      if Has_LF then
         Last := LF - 1;
         Source.Cursor := LF + 1;
      else
         Last := Source.Data'Length;
         Source.Cursor := Source.Data'Length + 1;
      end if;

      if Last < First then
         return
           (Status => Sedlib.Input.Record_Available,
            Item =>
              (Text           => Sedlib.Text.Empty_Text,
               Has_Terminator => Has_LF,
               Source_Name    => Source.Name),
            Diagnostic => <>);
      else
         return
           (Status => Sedlib.Input.Record_Available,
            Item =>
              (Text           => Sedlib.Text.To_Text (Source.Data (First .. Last)),
               Has_Terminator => Has_LF,
               Source_Name    => Source.Name),
            Diagnostic => <>);
      end if;
   end Read;
end Sedlib.Input.Strings;
