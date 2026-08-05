package body Sedlib.Parser is
   procedure Read_Operand
     (Script : String;
      Start  : Positive;
      First  : out Natural;
      Last   : out Natural;
      Next   : out Natural)
   is
   begin
      First := Start + 1;
      while First <= Script'Last
        and then (Script (First) = ' ' or else Script (First) = ASCII.HT)
      loop
         First := First + 1;
      end loop;

      Last := First;
      while Last <= Script'Last
        and then Script (Last) /= ';'
        and then Script (Last) /= ASCII.LF
        and then Script (Last) /= '}'
      loop
         Last := Last + 1;
      end loop;

      Next := Last;
      Last := Last - 1;

      while Last >= First
        and then (Script (Last) = ' ' or else Script (Last) = ASCII.HT)
      loop
         Last := Last - 1;
      end loop;
   end Read_Operand;
end Sedlib.Parser;
