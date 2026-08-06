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

   --  Column at which the listed form is folded. POSIX has long lines folded
   --  and leaves the length unspecified; seventy is what implementations
   --  settled on, and it suits a terminal. The fold is shown as a backslash
   --  ending the line, so it takes the last column.
   Default_List_Fold_Width : constant := 70;

   --  The unambiguous form of Value that the l command writes.
   --
   --  A byte with no printable form becomes the escape POSIX names for it, or
   --  a three-digit octal number where POSIX names none, and the text ends
   --  with a $. Lines longer than Fold_Width are folded, and a fold never
   --  lands inside an escape. A width below two turns folding off.
   function Listed_Text
     (Value         : Sedlib.Text.Text_Value;
      Maximum_Bytes : Natural;
      UTF8          : Boolean := False;
      Fold_Width    : Natural := Default_List_Fold_Width) return Append_Result;
end Sedlib.Pattern_Spaces;
