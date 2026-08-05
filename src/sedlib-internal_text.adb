package body Sedlib.Internal_Text is
   function Continuation_Byte (Value : Natural) return Boolean is
   begin
      return Value >= 16#80# and then Value <= 16#BF#;
   end Continuation_Byte;

   function UTF8_Sequence_Length
     (Value : String;
      Index : Positive) return Natural
   is
      B1   : Natural;
      Need : Natural := 0;
   begin
      if Index not in Value'Range then
         return 0;
      end if;

      B1 := Character'Pos (Value (Index));
      if B1 <= 16#7F# then
         return 1;
      elsif B1 >= 16#C2# and then B1 <= 16#DF# then
         Need := 1;
      elsif B1 >= 16#E0# and then B1 <= 16#EF# then
         Need := 2;
      elsif B1 >= 16#F0# and then B1 <= 16#F4# then
         Need := 3;
      else
         return 0;
      end if;

      if Index > Value'Last - Need then
         return 0;
      end if;

      declare
         B2 : constant Natural := Character'Pos (Value (Index + 1));
      begin
         if not Continuation_Byte (B2) then
            return 0;
         end if;

         if B1 = 16#E0# and then B2 < 16#A0# then
            return 0;
         elsif B1 = 16#ED# and then B2 > 16#9F# then
            return 0;
         elsif B1 = 16#F0# and then B2 < 16#90# then
            return 0;
         elsif B1 = 16#F4# and then B2 > 16#8F# then
            return 0;
         end if;
      end;

      if Need >= 2
        and then not Continuation_Byte
          (Character'Pos (Value (Index + 2)))
      then
         return 0;
      end if;

      if Need = 3
        and then not Continuation_Byte
          (Character'Pos (Value (Index + 3)))
      then
         return 0;
      end if;

      return Need + 1;
   end UTF8_Sequence_Length;

   function First_Invalid_UTF8_Offset (Value : String) return Natural is
      I : Natural := Value'First;
   begin
      while I <= Value'Last loop
         declare
            Length : constant Natural := UTF8_Sequence_Length (Value, I);
         begin
            if Length = 0 then
               return I - Value'First;
            end if;

            I := I + Length;
         end;
      end loop;

      return Value'Length;
   end First_Invalid_UTF8_Offset;

   function UTF8_Scalar_Count (Value : String) return Natural is
      I     : Natural := Value'First;
      Count : Natural := 0;
   begin
      while I <= Value'Last loop
         declare
            Length : constant Natural := UTF8_Sequence_Length (Value, I);
         begin
            if Length = 0 then
               return 0;
            end if;

            Count := Count + 1;
            I := I + Length;
         end;
      end loop;

      return Count;
   end UTF8_Scalar_Count;

   function Decimal_Text (Value : Natural) return Sedlib.Text.Text_Value is
      Image : constant String := Natural'Image (Value);
   begin
      return Sedlib.Text.To_Text (Image (Image'First + 1 .. Image'Last));
   end Decimal_Text;
end Sedlib.Internal_Text;
