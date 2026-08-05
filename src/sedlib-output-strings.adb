package body Sedlib.Output.Strings is
   overriding function Emit
     (Sink : in out String_Sink; Event : Sedlib.Output.Output_Event)
      return Sedlib.Output.Sink_Result is
   begin
      if Sink.Record_Events then
         Sink.Events.Append (Event);
      end if;

      Ada.Strings.Unbounded.Append
        (Sink.Data, Sedlib.Text.To_String (Event.Text));
      if Event.Has_Terminator then
         Ada.Strings.Unbounded.Append (Sink.Data, String'(1 => ASCII.LF));
      end if;
      return (Status => Sedlib.Output.Accepted, others => <>);
   end Emit;

   function Output_Text (Sink : String_Sink) return Sedlib.Text.Text_Value is
   begin
      return Sedlib.Text.To_Text (Ada.Strings.Unbounded.To_String (Sink.Data));
   end Output_Text;

   function Output_String (Sink : String_Sink) return String is
   begin
      return Ada.Strings.Unbounded.To_String (Sink.Data);
   end Output_String;

   procedure Set_Event_Recording (Sink : in out String_Sink; Enabled : Boolean) is
   begin
      Sink.Record_Events := Enabled;
      if not Enabled then
         Sink.Events.Clear;
      end if;
   end Set_Event_Recording;

   function Event_Recording_Enabled (Sink : String_Sink) return Boolean is
   begin
      return Sink.Record_Events;
   end Event_Recording_Enabled;

   function Recorded_Event_Count (Sink : String_Sink) return Natural is
   begin
      return Natural (Sink.Events.Length);
   end Recorded_Event_Count;

   function Recorded_Event
     (Sink : String_Sink; Index : Positive) return Sedlib.Output.Output_Event is
   begin
      return Sink.Events.Element (Index);
   end Recorded_Event;

   procedure Clear (Sink : in out String_Sink) is
   begin
      Ada.Strings.Unbounded.Set_Unbounded_String (Sink.Data, "");
      Sink.Events.Clear;
   end Clear;
end Sedlib.Output.Strings;
