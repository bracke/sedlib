with Ada.Strings.Unbounded;

package Sedlib.Text is
   type Text_Value is private;

   Empty_Text : constant Text_Value;

   function To_Text (Value : String) return Text_Value;
   function To_String (Value : Text_Value) return String;
   function Length (Value : Text_Value) return Natural;
   function Is_Empty (Value : Text_Value) return Boolean;
   function Is_Valid_UTF8 (Value : String) return Boolean;
   function First_Invalid_UTF8_Offset (Value : String) return Natural
     with Post => First_Invalid_UTF8_Offset'Result <= Value'Length;
   function UTF8_Sequence_Length
     (Value : String; Index : Positive) return Natural
     with Post =>
       UTF8_Sequence_Length'Result <= 4
       and then
         (if UTF8_Sequence_Length'Result > 0
          then
            Index in Value'Range
            and then UTF8_Sequence_Length'Result <= Value'Last - Index + 1);
   function UTF8_Scalar_Count (Value : String) return Natural
     with Post => UTF8_Scalar_Count'Result <= Value'Length;
   overriding function "=" (Left, Right : Text_Value) return Boolean;

private
   type Text_Value is record
      Data : Ada.Strings.Unbounded.Unbounded_String;
   end record;

   Empty_Text : constant Text_Value :=
     (Data => Ada.Strings.Unbounded.Null_Unbounded_String);
end Sedlib.Text;
