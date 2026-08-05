with Sedlib.Checked_Arithmetic;

package body Sedlib.Bounded_Buffers is
   function Create (Maximum_Bytes : Natural) return Buffer is
   begin
      return
        (Maximum_Bytes => Maximum_Bytes,
         Current_Bytes => 0,
         Data          => Ada.Strings.Unbounded.Null_Unbounded_String);
   end Create;

   function Length (Value : Buffer) return Natural is
   begin
      return Value.Current_Bytes;
   end Length;

   function Maximum (Value : Buffer) return Natural is
   begin
      return Value.Maximum_Bytes;
   end Maximum;

   function Can_Append (Value : Buffer; Byte_Count : Natural) return Boolean is
   begin
      return Byte_Count <= Value.Maximum_Bytes - Value.Current_Bytes;
   end Can_Append;

   procedure Clear (Value : in out Buffer) is
   begin
      Value.Data := Ada.Strings.Unbounded.Null_Unbounded_String;
      Value.Current_Bytes := 0;
   end Clear;

   function Assign (Value : in out Buffer; Text : String) return Boolean is
   begin
      if Text'Length > Value.Maximum_Bytes then
         return False;
      end if;

      Ada.Strings.Unbounded.Set_Unbounded_String (Value.Data, Text);
      Value.Current_Bytes := Text'Length;
      return True;
   end Assign;

   function Append (Value : in out Buffer; Text : String) return Boolean is
      New_Length : Natural := Value.Current_Bytes;
   begin
      pragma Assert (Can_Append (Value, Text'Length) =
                       Sedlib.Checked_Arithmetic.Can_Add
                         (Value.Current_Bytes,
                          Text'Length,
                          Value.Maximum_Bytes));
      if not Sedlib.Checked_Arithmetic.Checked_Add
        (Value.Current_Bytes, Text'Length, Value.Maximum_Bytes, New_Length)
      then
         return False;
      end if;

      if Text'Length > 0 then
         Ada.Strings.Unbounded.Append (Value.Data, Text);
      end if;
      Value.Current_Bytes := New_Length;
      return True;
   end Append;

   function Append_Character
     (Value : in out Buffer;
      Item  : Character) return Boolean is
   begin
      return Append (Value, String'(1 => Item));
   end Append_Character;

   function Replace (Value : in out Buffer; Text : String) return Boolean is
   begin
      return Assign (Value, Text);
   end Replace;

   procedure Delete_Prefix (Value : in out Buffer; Count : Natural) is
      Source : constant String := Ada.Strings.Unbounded.To_String (Value.Data);
   begin
      if Count >= Source'Length then
         Clear (Value);
      elsif Count = 0 then
         null;
      else
         Ada.Strings.Unbounded.Set_Unbounded_String
           (Value.Data, Source (Source'First + Count .. Source'Last));
         Value.Current_Bytes := Source'Length - Count;
      end if;
   end Delete_Prefix;

   function Find_First_LF (Value : Buffer) return Natural is
      Source : constant String := Ada.Strings.Unbounded.To_String (Value.Data);
   begin
      for Index in Source'Range loop
         if Source (Index) = ASCII.LF then
            return Index - Source'First + 1;
         end if;
      end loop;

      return 0;
   end Find_First_LF;

   procedure Swap (Left, Right : in out Buffer) is
      Temp : constant Buffer := Left;
   begin
      Left := Right;
      Right := Temp;
   end Swap;

   function Copy (Value : Buffer) return Buffer is
   begin
      return Value;
   end Copy;

   function To_Text (Value : Buffer) return Sedlib.Text.Text_Value is
   begin
      return Sedlib.Text.To_Text (Ada.Strings.Unbounded.To_String (Value.Data));
   end To_Text;
end Sedlib.Bounded_Buffers;
