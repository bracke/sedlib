with Ada.Strings.Unbounded;
with Sedlib.Text;

private package Sedlib.Bounded_Buffers is
   type Buffer is private;

   function Create (Maximum_Bytes : Natural) return Buffer
     with Post =>
       Length (Create'Result) = 0
       and then Maximum (Create'Result) = Maximum_Bytes;

   function Length (Value : Buffer) return Natural
     with Post => Length'Result <= Maximum (Value);

   function Maximum (Value : Buffer) return Natural;

   function Can_Append (Value : Buffer; Byte_Count : Natural) return Boolean
     with Post =>
       Can_Append'Result =
         (Byte_Count <= Maximum (Value) - Length (Value));

   procedure Clear (Value : in out Buffer)
     with Post =>
       Length (Value) = 0
       and then Maximum (Value) = Maximum (Value'Old);

   function Assign (Value : in out Buffer; Text : String) return Boolean
     with Post =>
       Maximum (Value) = Maximum (Value'Old)
       and then
         (if Assign'Result
          then Length (Value) = Text'Length
          else Value = Value'Old);

   function Append (Value : in out Buffer; Text : String) return Boolean
     with Post =>
       Maximum (Value) = Maximum (Value'Old)
       and then
         Append'Result = Can_Append (Value'Old, Text'Length)
       and then
         (if Append'Result
          then Length (Value) = Length (Value'Old) + Text'Length
          else Value = Value'Old);

   function Append_Character
     (Value : in out Buffer;
      Item  : Character) return Boolean
     with Post =>
       Maximum (Value) = Maximum (Value'Old)
       and then
         Append_Character'Result = Can_Append (Value'Old, 1)
       and then
         (if Append_Character'Result
          then Length (Value) = Length (Value'Old) + 1
          else Value = Value'Old);

   function Replace (Value : in out Buffer; Text : String) return Boolean
     with Post =>
       Maximum (Value) = Maximum (Value'Old)
       and then
         (if Replace'Result
          then Length (Value) = Text'Length
          else Value = Value'Old);

   procedure Delete_Prefix (Value : in out Buffer; Count : Natural)
     with Post =>
       Maximum (Value) = Maximum (Value'Old)
       and then
         (if Count >= Length (Value'Old)
          then Length (Value) = 0
          else Length (Value) = Length (Value'Old) - Count);

   function Find_First_LF (Value : Buffer) return Natural
     with Post =>
       Find_First_LF'Result <= Length (Value)
       and then
         (Find_First_LF'Result = 0
          or else Find_First_LF'Result in 1 .. Length (Value));

   procedure Swap (Left, Right : in out Buffer)
     with Post =>
       Left = Right'Old
       and then Right = Left'Old;

   function Copy (Value : Buffer) return Buffer
     with Post => Copy'Result = Value;

   function To_Text (Value : Buffer) return Sedlib.Text.Text_Value
     with Post => Sedlib.Text.Length (To_Text'Result) = Length (Value);

private
   type Buffer is record
      Maximum_Bytes : Natural := 0;
      Current_Bytes : Natural := 0;
      Data          : Ada.Strings.Unbounded.Unbounded_String :=
        Ada.Strings.Unbounded.Null_Unbounded_String;
   end record
     with Type_Invariant =>
       Current_Bytes = Ada.Strings.Unbounded.Length (Data)
       and then Current_Bytes <= Maximum_Bytes;
end Sedlib.Bounded_Buffers;
