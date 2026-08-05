with AUnit.Assertions;
with Sedlib.Addresses;

package body Sedlib.Addresses_Test_Access is
   use AUnit.Assertions;

   procedure Assert_Periodic_Address_Arithmetic is
   begin
      Assert
        (Sedlib.Addresses.Matches_Periodic (6, 2, 2),
         "periodic address matches line on step");
      Assert
        (not Sedlib.Addresses.Matches_Periodic (5, 2, 2),
         "periodic address rejects off-step line");
      Assert
        (not Sedlib.Addresses.Matches_Periodic (1, 2, 2),
         "periodic address rejects line before first");
      Assert
        (Sedlib.Addresses.Matches_Periodic (4, 0, 2),
         "periodic address supports zero first line");
   end Assert_Periodic_Address_Arithmetic;

   procedure Assert_Relative_End_Arithmetic is
      End_Line   : Natural := 0;
      Matched    : Boolean := False;
      Overflowed : Boolean := False;
   begin
      Sedlib.Addresses.Relative_End_Line (10, 2, End_Line, Overflowed);
      Assert (not Overflowed, "relative end line fits");
      Assert (End_Line = 12, "relative end line adds offset");

      Sedlib.Addresses.Matches_Relative_End
        (12, 10, 2, Matched, Overflowed);
      Assert (Matched, "relative end matches endpoint");
      Assert (not Overflowed, "relative end match does not overflow");

      Sedlib.Addresses.Matches_Relative_End
        (11, 10, 2, Matched, Overflowed);
      Assert (not Matched, "relative end rejects line before endpoint");
      Assert (not Overflowed, "relative end before endpoint still fits");

      Sedlib.Addresses.Relative_End_Line
        (Natural'Last, 1, End_Line, Overflowed);
      Assert (Overflowed, "relative end reports endpoint overflow");
      Assert
        (End_Line = Natural'Last,
         "overflowed relative end leaves endpoint at start line");

      Sedlib.Addresses.Matches_Relative_End
        (Natural'Last, Natural'Last, 1, Matched, Overflowed);
      Assert (Overflowed, "relative end match reports overflow");
      Assert (not Matched, "overflowed relative end never matches");
   end Assert_Relative_End_Arithmetic;

   procedure Assert_Next_Multiple_End_Arithmetic is
   begin
      Assert
        (Sedlib.Addresses.Matches_Next_Multiple_End (6, 4, 3),
         "next-multiple end matches later divisible line");
      Assert
        (not Sedlib.Addresses.Matches_Next_Multiple_End (4, 4, 2),
         "next-multiple end does not match activation line");
      Assert
        (not Sedlib.Addresses.Matches_Next_Multiple_End (5, 4, 3),
         "next-multiple end rejects nondivisible later line");
   end Assert_Next_Multiple_End_Arithmetic;
end Sedlib.Addresses_Test_Access;
