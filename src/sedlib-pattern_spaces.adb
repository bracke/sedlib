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
     (Value         : Sedlib.Text.Text_Value;
      Maximum_Bytes : Natural;
      UTF8          : Boolean := False;
      Fold_Width    : Natural := Default_List_Fold_Width) return Append_Result
   is
      Source : constant String := Sedlib.Text.To_String (Value);
      Result : Sedlib.Bounded_Buffers.Buffer :=
        Sedlib.Bounded_Buffers.Create (Maximum_Bytes);
      Index  : Natural := Source'First;

      --  Columns written on the line being built. A fold costs the last
      --  column, so a line holds Fold_Width - 1 columns of content.
      Column : Natural := 0;

      Overflowed     : Boolean := False;
      Overflow_Bytes : Natural := 0;

      --  Append one indivisible piece of the listed form, folding first if it
      --  would not fit. POSIX has long lines folded with the fold shown as a
      --  backslash and a newline, and an escape sequence is one piece, so a
      --  fold never lands in the middle of one.
      procedure Emit (Piece : String);

      procedure Emit (Piece : String) is
      begin
         if Overflowed then
            return;
         end if;

         if Fold_Width > 1
           and then Column + Piece'Length > Fold_Width - 1
           and then Column > 0
         then
            if not Sedlib.Bounded_Buffers.Append
              (Result, "\" & ASCII.LF)
            then
               Overflowed := True;
               Overflow_Bytes :=
                 Sedlib.Bounded_Buffers.Length (Result) + 2;
               return;
            end if;

            Column := 0;
         end if;

         if not Sedlib.Bounded_Buffers.Append (Result, Piece) then
            Overflowed := True;
            Overflow_Bytes :=
              Sedlib.Bounded_Buffers.Length (Result) + Piece'Length;
            return;
         end if;

         Column := Column + Piece'Length;
      end Emit;

      --  The three-digit octal form POSIX names for every byte that has no
      --  escape of its own and is not printable.
      function Octal (Byte : Natural) return String
        is ("\"
            & Character'Val (Character'Pos ('0') + Byte / 64)
            & Character'Val (Character'Pos ('0') + (Byte / 8) mod 8)
            & Character'Val (Character'Pos ('0') + Byte mod 8));

   begin
      while Index <= Source'Last loop
         declare
            Ch  : constant Character := Source (Index);
            Len : constant Natural :=
              (if UTF8 then Sedlib.Text.UTF8_Sequence_Length (Source, Index)
               else 0);
         begin
            case Ch is
               when ASCII.LF  => Emit ("\n"); Index := Index + 1;
               when ASCII.BEL => Emit ("\a"); Index := Index + 1;
               when ASCII.BS  => Emit ("\b"); Index := Index + 1;
               when ASCII.HT  => Emit ("\t"); Index := Index + 1;
               when ASCII.VT  => Emit ("\v"); Index := Index + 1;
               when ASCII.FF  => Emit ("\f"); Index := Index + 1;
               when ASCII.CR  => Emit ("\r"); Index := Index + 1;
               when '\'       => Emit ("\\"); Index := Index + 1;

               --  The printable range, less the backslash handled above.
               when ' ' .. '[' | ']' .. '~' =>
                  Emit ([1 => Ch]);
                  Index := Index + 1;

               when others =>
                  if UTF8 and then Len > 1 then
                     Emit (Source (Index .. Index + Len - 1));
                     Index := Index + Len;
                  else
                     Emit (Octal (Character'Pos (Ch)));
                     Index := Index + 1;
                  end if;
            end case;
         end;

         if Overflowed then
            return (Succeeded => False, Actual_Bytes => Overflow_Bytes);
         end if;
      end loop;

      --  The terminator is appended without consulting the fold, so it may
      --  take the column a fold would have used. Folding for it would leave a
      --  lone $ on a line of its own whenever the content happened to end
      --  exactly at the fold, which is not what implementations write.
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
