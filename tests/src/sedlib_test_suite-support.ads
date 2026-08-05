with Ada.Streams;
with Project_Tools.Test_Fixtures;
with Sedlib.Diagnostics;
with Sedlib.Execution;
with Sedlib.Input;
with Sedlib.Options;
with Sedlib.Output;
with Sedlib.Resources;
with Sedlib.Text;

package Sedlib_Test_Suite.Support is
   subtype Seed_Value is Project_Tools.Test_Fixtures.Deterministic_Seed;

   type Memory_Stream is new Ada.Streams.Root_Stream_Type with record
      Data      : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Cursor    : Natural := 1;
      Fail_Read : Boolean := False;
   end record;

   overriding procedure Read
     (Stream : in out Memory_Stream;
      Item   : out Ada.Streams.Stream_Element_Array;
      Last   : out Ada.Streams.Stream_Element_Offset);

   overriding procedure Write
     (Stream : in out Memory_Stream;
      Item   : Ada.Streams.Stream_Element_Array);

   type Raising_Source is new Sedlib.Input.Record_Source with record
      Calls : Natural := 0;
   end record;

   overriding function Read
     (Source : in out Raising_Source) return Sedlib.Input.Read_Result;

   type Boolean_Access is access all Boolean;
   type Natural_Access is access all Natural;

   type Flag_Cancellation is new Sedlib.Execution.Cancellation_Source with record
      Flag : Boolean_Access;
   end record;

   overriding function Is_Cancelled
     (Source : Flag_Cancellation) return Boolean;

   type Always_Cancelled is new Sedlib.Execution.Cancellation_Source with null record;

   overriding function Is_Cancelled
     (Source : Always_Cancelled) return Boolean;

   type Counting_Cancellation is new Sedlib.Execution.Cancellation_Source with record
      Calls        : Natural_Access;
      Cancel_After : Natural := 1;
   end record;

   overriding function Is_Cancelled
     (Source : Counting_Cancellation) return Boolean;

   type Flagging_Sink is new Sedlib.Output.Event_Sink with record
      Flag   : Boolean_Access;
      Events : Natural := 0;
   end record;

   overriding function Emit
     (Sink  : in out Flagging_Sink;
      Event : Sedlib.Output.Output_Event) return Sedlib.Output.Sink_Result;

   type Rejecting_Sink is new Sedlib.Output.Event_Sink with record
      Calls : Natural := 0;
   end record;

   overriding function Emit
     (Sink  : in out Rejecting_Sink;
      Event : Sedlib.Output.Output_Event) return Sedlib.Output.Sink_Result;

   type Raising_Sink is new Sedlib.Output.Event_Sink with record
      Calls : Natural := 0;
   end record;

   overriding function Emit
     (Sink  : in out Raising_Sink;
      Event : Sedlib.Output.Output_Event) return Sedlib.Output.Sink_Result;

   type Fake_Provider is new Sedlib.Resources.Resource_Provider with record
      Read_Text       : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Read_Terminated : Boolean := False;
      Fail_Read       : Boolean := False;
      Fail_Write      : Boolean := False;
      Raise_Read      : Boolean := False;
      Raise_Write     : Boolean := False;
      Write_Count     : Natural := 0;
      Last_Write_Name : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Last_Write_Text : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Last_Terminated : Boolean := False;
   end record;

   overriding function Read_All
     (Provider : in out Fake_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result;

   overriding function Read_Record
     (Provider : in out Fake_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result;

   overriding function Write_All
     (Provider       : in out Fake_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result;

   overriding function Write_First_Line
     (Provider       : in out Fake_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result;

   function Run (Script, Input : String) return String;

   function Run
     (Script : String;
      Input  : String;
      Auto   : Boolean) return String;

   function Run_Extended (Script, Input : String) return String;

   function Run_UTF8 (Script, Input : String) return String;

   function Compile_Succeeds (Script : String) return Boolean;

   function Compile_Succeeds
     (Script : String;
      Mode   : Sedlib.Options.Language_Mode) return Boolean;

   function Compile_Succeeds
     (Script  : String;
      Options : Sedlib.Options.Compile_Options) return Boolean;

   function Compile_Succeeds
     (Script : String;
      Limits : Sedlib.Options.Compile_Limits) return Boolean;

   function Generated_Input (Seed : Seed_Value) return String;

   function Generated_UTF8_Input (Seed : Seed_Value) return String;

   function Generated_Fuzz_Script (Seed : Seed_Value) return String;

   function Upper_ABC (Input : String) return String;

   function Expected_Prefix_Each_Byte
     (Input          : String;
      First_Selected : Positive) return String;

   function Expected_Prefix_Each_UTF8_Scalar
     (Input          : String;
      First_Selected : Positive) return String;

   procedure Assert_Fuzz_Diagnostics_Are_Bounded
     (Script       : String;
      Diags        : Sedlib.Diagnostics.Diagnostic_List;
      Allowed_Diag : Natural;
      Label        : String);
end Sedlib_Test_Suite.Support;
