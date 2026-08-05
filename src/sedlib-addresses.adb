package body Sedlib.Addresses is
   function Matches_Line
     (Current_Line : Natural;
      Address_Line : Natural;
      Use_Second   : Boolean) return Boolean
   is
   begin
      if Use_Second then
         return Current_Line >= Address_Line;
      else
         return Current_Line = Address_Line;
      end if;
   end Matches_Line;

   function Matches_Periodic
     (Current_Line : Natural;
      First        : Natural;
      Step         : Positive) return Boolean
   is
   begin
      return
        Current_Line >= First
        and then (Current_Line - First) mod Step = 0;
   end Matches_Periodic;

   procedure Relative_End_Line
     (Start_Line : Natural;
      Offset     : Natural;
      End_Line   : out Natural;
      Overflowed : out Boolean)
   is
   begin
      if Offset > Natural'Last - Start_Line then
         End_Line := Start_Line;
         Overflowed := True;
      else
         End_Line := Start_Line + Offset;
         Overflowed := False;
      end if;
   end Relative_End_Line;

   procedure Matches_Relative_End
     (Current_Line : Natural;
      Start_Line   : Natural;
      Offset       : Natural;
      Matched      : out Boolean;
      Overflowed   : out Boolean)
   is
      End_Line : Natural := Start_Line;
   begin
      Relative_End_Line (Start_Line, Offset, End_Line, Overflowed);
      if Overflowed then
         Matched := False;
      else
         Matched := Current_Line >= End_Line;
      end if;
   end Matches_Relative_End;

   function Matches_Next_Multiple_End
     (Current_Line : Natural;
      Start_Line   : Natural;
      Step         : Natural) return Boolean
   is
   begin
      return Current_Line > Start_Line and then Current_Line mod Step = 0;
   end Matches_Next_Multiple_End;
end Sedlib.Addresses;
