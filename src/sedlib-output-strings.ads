with Ada.Strings.Unbounded;
with Ada.Containers.Vectors;
with Sedlib.Text;

package Sedlib.Output.Strings is
   type String_Sink is new Sedlib.Output.Event_Sink with private;

   overriding function Emit
     (Sink : in out String_Sink; Event : Sedlib.Output.Output_Event)
      return Sedlib.Output.Sink_Result;

   function Output_Text (Sink : String_Sink) return Sedlib.Text.Text_Value;
   function Output_String (Sink : String_Sink) return String;

   procedure Set_Event_Recording (Sink : in out String_Sink; Enabled : Boolean);
   function Event_Recording_Enabled (Sink : String_Sink) return Boolean;
   function Recorded_Event_Count (Sink : String_Sink) return Natural;
   function Recorded_Event
     (Sink : String_Sink; Index : Positive) return Sedlib.Output.Output_Event;
   procedure Clear (Sink : in out String_Sink);

private
   package Event_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Sedlib.Output.Output_Event);

   type String_Sink is new Sedlib.Output.Event_Sink with record
      Data          : Ada.Strings.Unbounded.Unbounded_String;
      Record_Events : Boolean := False;
      Events        : Event_Vectors.Vector;
   end record;
end Sedlib.Output.Strings;
