with AUnit.Assertions;
with Sedlib.Diagnostics;
with Sedlib.Lexer;

package body Sedlib.Lexer_Test_Access is
   use AUnit.Assertions;
   use type Sedlib.Diagnostics.Source_Position;

   procedure Assert_Position_At_Multiline_Bytes is
      Script : constant String := "a" & ASCII.LF & "bc";
      Pos    : Sedlib.Diagnostics.Source_Position;
   begin
      Pos := Sedlib.Lexer.Position_At (Script, Script'First);
      Assert (Pos.Offset = 0, "first byte has zero offset");
      Assert (Pos.Line = 1, "first byte is on line one");
      Assert (Pos.Column = 1, "first byte is in column one");

      Pos := Sedlib.Lexer.Position_At (Script, Script'First + 2);
      Assert (Pos.Offset = 2, "position after LF has byte offset two");
      Assert (Pos.Line = 2, "position after LF is on line two");
      Assert (Pos.Column = 1, "position after LF resets column");
   end Assert_Position_At_Multiline_Bytes;

   procedure Assert_Span_At_Is_Half_Open is
      Script : constant String := "a" & ASCII.LF & "bc";
      Span   : constant Sedlib.Diagnostics.Source_Span :=
        Sedlib.Lexer.Span_At (Script, Script'First + 2, Script'First + 3);
      Empty  : constant Sedlib.Diagnostics.Source_Span :=
        Sedlib.Lexer.Span_At (Script, Script'First + 2, Script'First + 1);
   begin
      Assert (Span.First.Offset = 2, "span starts at first covered byte");
      Assert (Span.Last.Offset = 4, "span last is first byte after covered text");
      Assert
        (Sedlib.Diagnostics.Span_Byte_Length (Span) = 2,
         "span byte length is half-open difference");
      Assert (Empty.First = Empty.Last, "empty span has identical endpoints");
      Assert
        (Sedlib.Diagnostics.Span_Byte_Length (Empty) = 0,
         "empty span has zero byte length");
   end Assert_Span_At_Is_Half_Open;

   procedure Assert_Sentinel_Position_Clamps_To_End is
      Script : constant String := "a" & ASCII.LF & "bc";
      Pos    : constant Sedlib.Diagnostics.Source_Position :=
        Sedlib.Lexer.Position_At (Script, Natural'Last);
      Span   : constant Sedlib.Diagnostics.Source_Span :=
        Sedlib.Lexer.Span_At (Script, Script'First, Natural'Last);
   begin
      Assert
        (Pos.Offset = Script'Length,
         "sentinel position clamps to script length");
      Assert (Pos.Line = 2, "sentinel position keeps final line");
      Assert (Pos.Column = 3, "sentinel position keeps final byte column");
      Assert
        (Span.Last.Offset = Script'Length,
         "sentinel span endpoint clamps to script length");
   end Assert_Sentinel_Position_Clamps_To_End;
end Sedlib.Lexer_Test_Access;
