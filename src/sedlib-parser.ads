private package Sedlib.Parser is
   procedure Read_Operand
     (Script : String;
      Start  : Positive;
      First  : out Natural;
      Last   : out Natural;
      Next   : out Natural);
end Sedlib.Parser;
