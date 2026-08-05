package body Sedlib.Labels is
   function Is_Start_Character (Ch : Character) return Boolean is
   begin
      return Ch in 'A' .. 'Z' or else Ch in 'a' .. 'z' or else Ch = '_';
   end Is_Start_Character;

   function Is_Body_Character (Ch : Character) return Boolean is
   begin
      return Is_Start_Character (Ch) or else Ch in '0' .. '9';
   end Is_Body_Character;

   function Is_Valid (Name : String) return Boolean is
   begin
      if Name'Length = 0
        or else not Is_Start_Character (Name (Name'First))
      then
         return False;
      end if;

      for Index in Name'First + 1 .. Name'Last loop
         if not Is_Body_Character (Name (Index)) then
            return False;
         end if;
      end loop;

      return True;
   end Is_Valid;
end Sedlib.Labels;
