package body Sedlib.Transliteration is
   function Identity_Table return Sedlib.Programs.Byte_Translation_Table is
      Table : Sedlib.Programs.Byte_Translation_Table;
   begin
      for Byte in Sedlib.Programs.Byte_Value loop
         Table (Byte) := Byte;
      end loop;

      return Table;
   end Identity_Table;
end Sedlib.Transliteration;
