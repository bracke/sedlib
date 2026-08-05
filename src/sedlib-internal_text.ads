with Sedlib.Text;

private package Sedlib.Internal_Text is
   function Continuation_Byte (Value : Natural) return Boolean
     with Post =>
       Continuation_Byte'Result =
         (Value >= 16#80# and then Value <= 16#BF#);

   function UTF8_Sequence_Length
     (Value : String;
      Index : Positive) return Natural
     with Post =>
       UTF8_Sequence_Length'Result <= 4
       and then
         (if UTF8_Sequence_Length'Result > 0
          then
            Index in Value'Range
            and then UTF8_Sequence_Length'Result <= Value'Last - Index + 1);

   function First_Invalid_UTF8_Offset (Value : String) return Natural
     with Post =>
       First_Invalid_UTF8_Offset'Result <= Value'Length
       and then
         (if First_Invalid_UTF8_Offset'Result = Value'Length
          then UTF8_Scalar_Count (Value) <= Value'Length);

   function UTF8_Scalar_Count (Value : String) return Natural
     with Post =>
       UTF8_Scalar_Count'Result <= Value'Length
       and then
         (if Value'Length = 0
          then UTF8_Scalar_Count'Result = 0);

   function Decimal_Text (Value : Natural) return Sedlib.Text.Text_Value
     with Post => Sedlib.Text.Length (Decimal_Text'Result) >= 1;
end Sedlib.Internal_Text;
