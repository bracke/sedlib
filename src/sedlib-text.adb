with Sedlib.Internal_Text;

package body Sedlib.Text is
   function To_Text (Value : String) return Text_Value is
   begin
      return (Data => Ada.Strings.Unbounded.To_Unbounded_String (Value));
   end To_Text;

   function To_String (Value : Text_Value) return String is
   begin
      return Ada.Strings.Unbounded.To_String (Value.Data);
   end To_String;

   function Length (Value : Text_Value) return Natural is
   begin
      return Ada.Strings.Unbounded.Length (Value.Data);
   end Length;

   function Is_Empty (Value : Text_Value) return Boolean is
   begin
      return Length (Value) = 0;
   end Is_Empty;

   function UTF8_Sequence_Length
     (Value : String; Index : Positive) return Natural
   is
   begin
      return Sedlib.Internal_Text.UTF8_Sequence_Length (Value, Index);
   end UTF8_Sequence_Length;

   function First_Invalid_UTF8_Offset (Value : String) return Natural is
   begin
      return Sedlib.Internal_Text.First_Invalid_UTF8_Offset (Value);
   end First_Invalid_UTF8_Offset;

   function Is_Valid_UTF8 (Value : String) return Boolean is
   begin
      return First_Invalid_UTF8_Offset (Value) = Value'Length;
   end Is_Valid_UTF8;

   function UTF8_Scalar_Count (Value : String) return Natural is
   begin
      return Sedlib.Internal_Text.UTF8_Scalar_Count (Value);
   end UTF8_Scalar_Count;

   overriding function "=" (Left, Right : Text_Value) return Boolean is
   begin
      return Ada.Strings.Unbounded."=" (Left.Data, Right.Data);
   end "=";
end Sedlib.Text;
