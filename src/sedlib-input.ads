with Sedlib.Diagnostics;
with Sedlib.Text;

package Sedlib.Input is
   type Read_Status is (Record_Available, End_Of_Input, Read_Failed);

   type Input_Record is record
      Text           : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Has_Terminator : Boolean := False;
      Source_Name    : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
   end record;

   type Read_Result is record
      Status     : Read_Status := End_Of_Input;
      Item       : Input_Record;
      Diagnostic : Sedlib.Diagnostics.Diagnostic :=
        Sedlib.Diagnostics.Make
          (Sedlib.Diagnostics.Input_Read_Failed,
           Sedlib.Diagnostics.Error,
           Sedlib.Diagnostics.Input_Processing);
   end record;

   type Record_Source is limited interface;
   function Read (Source : in out Record_Source) return Read_Result is abstract;
end Sedlib.Input;
