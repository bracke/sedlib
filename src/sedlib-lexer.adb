package body Sedlib.Lexer is
   function Position_At
     (Script : String;
      Index  : Natural) return Sedlib.Diagnostics.Source_Position
   is
      Line   : Positive := 1;
      Column : Positive := 1;
      Stop   : constant Natural :=
        (if Index < Script'First then Script'First
         elsif Index > Script'Last and then Script'Last < Natural'Last
         then Script'Last + 1
         elsif Index > Script'Last
         then Natural'Last
         else Index);
   begin
      if Script'Length = 0 or else Stop <= Script'First then
         return (Offset => 0, Line => 1, Column => 1);
      end if;

      for Cursor in Script'First .. Stop - 1 loop
         if Script (Cursor) = ASCII.LF then
            Line := Line + 1;
            Column := 1;
         else
            Column := Column + 1;
         end if;
      end loop;

      return
        (Offset => Natural'Max (0, Stop - Script'First),
         Line   => Line,
         Column => Column);
   end Position_At;

   function Span_At
     (Script : String;
      First  : Natural;
      Last   : Natural) return Sedlib.Diagnostics.Source_Span
   is
      Span_Last : constant Natural :=
        (if Last < First then First
         elsif Last = Natural'Last then Natural'Last
         else Last + 1);
   begin
      return
        (First => Position_At (Script, First),
         Last  => Position_At (Script, Span_Last));
   end Span_At;
end Sedlib.Lexer;
