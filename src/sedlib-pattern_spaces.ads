with Sedlib.Text;

private package Sedlib.Pattern_Spaces is
   type Append_Result (Succeeded : Boolean := False) is record
      case Succeeded is
         when True =>
            Text : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
            Has_Terminator : Boolean := False;
         when False =>
            Actual_Bytes : Natural := 0;
      end case;
   end record;

   function Append_Internal_LF
     (Prefix : Sedlib.Text.Text_Value;
      Suffix : Sedlib.Text.Text_Value;
      Suffix_Has_Terminator : Boolean;
      Maximum_Bytes : Natural) return Append_Result;

   procedure First_Logical_Line
     (Value          : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean;
      Text           : out Sedlib.Text.Text_Value;
      Terminator     : out Boolean);

   function Has_Internal_LF (Value : Sedlib.Text.Text_Value) return Boolean;

   function Delete_Through_First_LF
     (Value : Sedlib.Text.Text_Value) return Sedlib.Text.Text_Value;

   function Listed_Text
     (Value : Sedlib.Text.Text_Value;
      Maximum_Bytes : Natural;
      UTF8  : Boolean := False) return Append_Result;
end Sedlib.Pattern_Spaces;
