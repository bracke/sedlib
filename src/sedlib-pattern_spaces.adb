with Sedlib.Bounded_Buffers;

package body Sedlib.Pattern_Spaces is
   function Hex_Digit (Value : Natural) return Character is
   begin
      if Value < 10 then
         return Character'Val (Character'Pos ('0') + Value);
      else
         return Character'Val (Character'Pos ('A') + Value - 10);
      end if;
   end Hex_Digit;

   function Saturating_Add (Left : Natural; Right : Natural) return Natural is
   begin
      if Right > Natural'Last - Left then
         return Natural'Last;
      else
         return Left + Right;
      end if;
   end Saturating_Add;

   function Append_Internal_LF
     (Prefix : Sedlib.Text.Text_Value;
      Suffix : Sedlib.Text.Text_Value;
      Suffix_Has_Terminator : Boolean;
      Maximum_Bytes : Natural) return Append_Result
   is
      Prefix_Length : constant Natural := Sedlib.Text.Length (Prefix);
      Suffix_Length : constant Natural := Sedlib.Text.Length (Suffix);
   begin
      if Prefix_Length > Maximum_Bytes then
         return
           (Succeeded    => False,
            Actual_Bytes => Prefix_Length);
      end if;

      if 1 > Maximum_Bytes - Prefix_Length then
         return
           (Succeeded    => False,
            Actual_Bytes => Saturating_Add (Prefix_Length, 1));
      end if;

      if Suffix_Length > Maximum_Bytes - Prefix_Length - 1 then
         return
           (Succeeded    => False,
            Actual_Bytes =>
              Saturating_Add
                (Saturating_Add (Prefix_Length, 1), Suffix_Length));
      end if;

      declare
         Result : Sedlib.Bounded_Buffers.Buffer :=
           Sedlib.Bounded_Buffers.Create (Maximum_Bytes);
      begin
         if Sedlib.Bounded_Buffers.Append
           (Result, Sedlib.Text.To_String (Prefix))
           and then Sedlib.Bounded_Buffers.Append_Character
             (Result, ASCII.LF)
           and then Sedlib.Bounded_Buffers.Append
             (Result, Sedlib.Text.To_String (Suffix))
         then
            return
              (Succeeded      => True,
               Text           => Sedlib.Bounded_Buffers.To_Text (Result),
               Has_Terminator => Suffix_Has_Terminator);
         else
            return
              (Succeeded    => False,
               Actual_Bytes =>
                 Saturating_Add
                   (Saturating_Add (Prefix_Length, 1), Suffix_Length));
         end if;
      end;
   end Append_Internal_LF;

   procedure First_Logical_Line
     (Value          : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean;
      Text           : out Sedlib.Text.Text_Value;
      Terminator     : out Boolean)
   is
      Source : constant String := Sedlib.Text.To_String (Value);
      LF     : Natural := 0;
   begin
      for Index in Source'Range loop
         if Source (Index) = ASCII.LF then
            LF := Index;
            exit;
         end if;
      end loop;

      if LF = 0 then
         Text := Value;
         Terminator := Has_Terminator;
      elsif LF = Source'First then
         Text := Sedlib.Text.Empty_Text;
         Terminator := True;
      else
         Text := Sedlib.Text.To_Text (Source (Source'First .. LF - 1));
         Terminator := True;
      end if;
   end First_Logical_Line;

   function Has_Internal_LF (Value : Sedlib.Text.Text_Value) return Boolean is
      Source : constant String := Sedlib.Text.To_String (Value);
   begin
      for Ch of Source loop
         if Ch = ASCII.LF then
            return True;
         end if;
      end loop;

      return False;
   end Has_Internal_LF;

   function Delete_Through_First_LF
     (Value : Sedlib.Text.Text_Value) return Sedlib.Text.Text_Value
   is
      Source : constant String := Sedlib.Text.To_String (Value);
   begin
      for Index in Source'Range loop
         if Source (Index) = ASCII.LF then
            if Index = Source'Last then
               return Sedlib.Text.Empty_Text;
            else
               return Sedlib.Text.To_Text (Source (Index + 1 .. Source'Last));
            end if;
         end if;
      end loop;

      return Value;
   end Delete_Through_First_LF;

   function Listed_Text
     (Value : Sedlib.Text.Text_Value;
      Maximum_Bytes : Natural;
      UTF8  : Boolean := False) return Append_Result
   is
      Source : constant String := Sedlib.Text.To_String (Value);
      Result : Sedlib.Bounded_Buffers.Buffer :=
        Sedlib.Bounded_Buffers.Create (Maximum_Bytes);
      Index  : Natural := Source'First;
   begin
      while Index <= Source'Last loop
         declare
            Ch : constant Character := Source (Index);
            Len : constant Natural :=
              (if UTF8 then Sedlib.Text.UTF8_Sequence_Length (Source, Index)
               else 0);
         begin
            if Ch = ASCII.LF then
               if not Sedlib.Bounded_Buffers.Append (Result, "\n") then
                  return
                    (Succeeded    => False,
                     Actual_Bytes =>
                       Sedlib.Bounded_Buffers.Length (Result) + 2);
               end if;
               Index := Index + 1;
            elsif Ch = ASCII.HT then
               if not Sedlib.Bounded_Buffers.Append (Result, "\t") then
                  return
                    (Succeeded    => False,
                     Actual_Bytes =>
                       Sedlib.Bounded_Buffers.Length (Result) + 2);
               end if;
               Index := Index + 1;
            elsif Ch = '\' then
               if not Sedlib.Bounded_Buffers.Append (Result, "\\") then
                  return
                    (Succeeded    => False,
                     Actual_Bytes =>
                       Sedlib.Bounded_Buffers.Length (Result) + 2);
               end if;
               Index := Index + 1;
            elsif Ch in ' ' .. '~' then
               if not Sedlib.Bounded_Buffers.Append_Character
                 (Result, Ch)
               then
                  return
                    (Succeeded    => False,
                     Actual_Bytes =>
                       Sedlib.Bounded_Buffers.Length (Result) + 1);
               end if;
               Index := Index + 1;
            elsif UTF8 and then Len > 1 then
               if not Sedlib.Bounded_Buffers.Append
                 (Result, Source (Index .. Index + Len - 1))
               then
                  return
                    (Succeeded    => False,
                     Actual_Bytes =>
                       Sedlib.Bounded_Buffers.Length (Result) + Len);
               end if;
               Index := Index + Len;
            else
               declare
                  Byte : constant Natural := Character'Pos (Ch);
                  Escaped : constant String :=
                    "\x"
                    & String'(1 => Hex_Digit (Byte / 16))
                    & String'(1 => Hex_Digit (Byte mod 16));
               begin
                  if not Sedlib.Bounded_Buffers.Append (Result, Escaped) then
                     return
                       (Succeeded    => False,
                        Actual_Bytes =>
                          Sedlib.Bounded_Buffers.Length (Result)
                          + Escaped'Length);
                  end if;
                  Index := Index + 1;
               end;
            end if;
         end;
      end loop;

      if not Sedlib.Bounded_Buffers.Append_Character (Result, '$') then
         return
           (Succeeded    => False,
            Actual_Bytes => Sedlib.Bounded_Buffers.Length (Result) + 1);
      end if;

      return
        (Succeeded      => True,
         Text           => Sedlib.Bounded_Buffers.To_Text (Result),
         Has_Terminator => True);
   end Listed_Text;
end Sedlib.Pattern_Spaces;
