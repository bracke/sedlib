with Regexp;
with Sedlib.Programs;

private package Sedlib.Addresses is
   type Parsed_Address is record
      Kind       : Sedlib.Programs.Compiled_Address_Kind :=
        Sedlib.Programs.No_Address;
      Number     : Natural := 0;
      Step       : Natural := 0;
      Expression : Regexp.Regexp;
   end record;

   function Matches_Line
     (Current_Line : Natural;
      Address_Line : Natural;
      Use_Second   : Boolean) return Boolean
     with Post =>
       Matches_Line'Result =
         (if Use_Second
          then Current_Line >= Address_Line
          else Current_Line = Address_Line);

   function Matches_Periodic
     (Current_Line : Natural;
      First        : Natural;
      Step         : Positive) return Boolean
     with Post =>
       Matches_Periodic'Result =
         (Current_Line >= First
          and then (Current_Line - First) mod Step = 0);

   procedure Relative_End_Line
     (Start_Line : Natural;
      Offset     : Natural;
      End_Line   : out Natural;
      Overflowed : out Boolean)
     with Post =>
       Overflowed = (Offset > Natural'Last - Start_Line)
       and then
         (if Overflowed
          then End_Line = Start_Line
          else End_Line = Start_Line + Offset);

   procedure Matches_Relative_End
     (Current_Line : Natural;
      Start_Line   : Natural;
      Offset       : Natural;
      Matched      : out Boolean;
      Overflowed   : out Boolean)
     with Post =>
       Overflowed = (Offset > Natural'Last - Start_Line)
       and then
         (if Overflowed
          then not Matched
          else Matched = (Current_Line >= Start_Line + Offset));

   function Matches_Next_Multiple_End
     (Current_Line : Natural;
      Start_Line   : Natural;
      Step         : Natural) return Boolean
     with Pre => Step > 0,
          Post =>
            Matches_Next_Multiple_End'Result =
              (Current_Line > Start_Line and then Current_Line mod Step = 0);
end Sedlib.Addresses;
