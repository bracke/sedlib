with Sedlib.Diagnostics;
use type Sedlib.Diagnostics.Source_Position;

private package Sedlib.Lexer is
   function Position_At
     (Script : String;
      Index  : Natural) return Sedlib.Diagnostics.Source_Position
     with Post =>
       (if Script'Length = 0 or else Index <= Script'First
        then Position_At'Result.Offset = 0
          and then Position_At'Result.Line = 1
          and then Position_At'Result.Column = 1
        elsif Index > Script'Last
        then Position_At'Result.Offset = Script'Length
        else Position_At'Result.Offset = Index - Script'First);

   function Span_At
     (Script : String;
      First  : Natural;
      Last   : Natural) return Sedlib.Diagnostics.Source_Span
     with Post =>
       Span_At'Result.First = Position_At (Script, First)
       and then Span_At'Result.First.Offset <= Span_At'Result.Last.Offset
       and then
         (if Last < First
          then Span_At'Result.Last = Position_At (Script, First)
          elsif Last = Natural'Last
          then Span_At'Result.Last = Position_At (Script, Natural'Last)
          else Span_At'Result.Last = Position_At (Script, Last + 1));
end Sedlib.Lexer;
