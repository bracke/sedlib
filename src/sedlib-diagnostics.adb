with Ada.Characters.Handling;

package body Sedlib.Diagnostics is
   function Identifier (Code : Diagnostic_Code) return String is
      Raw : constant String := Diagnostic_Code'Image (Code);
      Outp : String (Raw'Range);
   begin
      for I in Raw'Range loop
         if Raw (I) = '_' then
            Outp (I) := '-';
         else
            Outp (I) := Ada.Characters.Handling.To_Lower (Raw (I));
         end if;
      end loop;
      return "sedlib." & Outp;
   end Identifier;

   function Make
     (Code       : Diagnostic_Code;
      Severity   : Diagnostics.Severity;
      Domain     : Diagnostics.Domain;
      Span       : Source_Span := No_Source_Span;
      Detail     : String := "";
      Limit      : Limit_Kind := No_Limit;
      Actual     : Natural := 0;
      Allowed    : Natural := 0)
      return Diagnostic is
   begin
      return
        (Severity          => Severity,
         Domain            => Domain,
         Code              => Code,
         Identifier        => Sedlib.Text.To_Text (Identifier (Code)),
         Span              => Span,
         Source_Name       => Sedlib.Text.Empty_Text,
         Instruction_Index => 0,
         Input_Line        => 0,
         Related_Value     => Sedlib.Text.Empty_Text,
         Detail            => Sedlib.Text.To_Text (Detail),
         Limit             => Limit,
         Actual            => Actual,
         Allowed           => Allowed);
   end Make;

   function Span_Byte_Length (Span : Source_Span) return Natural is
   begin
      return Span.Last.Offset - Span.First.Offset;
   end Span_Byte_Length;

   procedure Append (List : in out Diagnostic_List; Item : Diagnostic) is
   begin
      List.Items.Append (Item);
   end Append;

   function "<" (Left, Right : Diagnostic) return Boolean is
   begin
      if Left.Span.First.Offset /= Right.Span.First.Offset then
         return Left.Span.First.Offset < Right.Span.First.Offset;
      elsif Left.Span.First.Line /= Right.Span.First.Line then
         return Left.Span.First.Line < Right.Span.First.Line;
      elsif Left.Span.First.Column /= Right.Span.First.Column then
         return Left.Span.First.Column < Right.Span.First.Column;
      elsif Severity'Pos (Left.Severity) /= Severity'Pos (Right.Severity) then
         return Severity'Pos (Left.Severity) < Severity'Pos (Right.Severity);
      else
         return Diagnostic_Code'Pos (Left.Code) < Diagnostic_Code'Pos (Right.Code);
      end if;
   end "<";

   package Diagnostic_Sorting is new Diagnostic_Vectors.Generic_Sorting;

   procedure Sort_By_Source (List : in out Diagnostic_List) is
   begin
      Diagnostic_Sorting.Sort (List.Items);
   end Sort_By_Source;

   function Length (List : Diagnostic_List) return Natural is
   begin
      return Natural (List.Items.Length);
   end Length;

   function Element (List : Diagnostic_List; Index : Positive) return Diagnostic is
   begin
      return List.Items.Element (Index);
   end Element;

   function Has_Errors (List : Diagnostic_List) return Boolean is
   begin
      return Error_Count (List) > 0;
   end Has_Errors;

   function Error_Count (List : Diagnostic_List) return Natural is
      Count : Natural := 0;
   begin
      for Item of List.Items loop
         if Item.Severity = Error then
            Count := Count + 1;
         end if;
      end loop;
      return Count;
   end Error_Count;

   function Warning_Count (List : Diagnostic_List) return Natural is
      Count : Natural := 0;
   begin
      for Item of List.Items loop
         if Item.Severity = Warning then
            Count := Count + 1;
         end if;
      end loop;
      return Count;
   end Warning_Count;
end Sedlib.Diagnostics;
