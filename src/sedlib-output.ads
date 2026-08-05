with Sedlib.Diagnostics;
with Sedlib.Text;

package Sedlib.Output is
   type Event_Kind is
     (Automatic_Print,
      Explicit_Print,
      First_Line_Print,
      Inserted_Text,
      Appended_Text,
      Changed_Text,
      Line_Number,
      Listed_Pattern,
      Resource_Read_Output);

   type Output_Event is record
      Kind           : Event_Kind := Automatic_Print;
      Text           : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Has_Terminator : Boolean := False;
      Input_Line     : Natural := 0;
      Source_Name    : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
   end record;

   type Sink_Status is (Accepted, Rejected);

   type Sink_Result is record
      Status     : Sink_Status := Accepted;
      Diagnostic : Sedlib.Diagnostics.Diagnostic :=
        Sedlib.Diagnostics.Make
          (Sedlib.Diagnostics.Output_Write_Failed,
           Sedlib.Diagnostics.Error,
           Sedlib.Diagnostics.Output_Processing);
   end record;

   type Event_Sink is limited interface;
   function Emit
     (Sink : in out Event_Sink; Event : Output_Event) return Sink_Result is abstract;
end Sedlib.Output;
