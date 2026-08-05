with AUnit.Assertions;
with Sedlib.Compilation;
with Sedlib.Execution;
with Sedlib.Input.Strings;
with Sedlib.Output;
with Sedlib.Output.Strings;
with Sedlib.Text;

package body Sedlib_Test_Suite.Output_Ordering is
   use AUnit.Assertions;
   use type Sedlib.Output.Event_Kind;
   use type Sedlib.Text.Text_Value;

   overriding function Name (Test : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (Test);
   begin
      return AUnit.Format ("sedlib output ordering");
   end Name;

   procedure Execute_With_Recording
     (Script : String;
      Input  : String;
      Sink   : in out Sedlib.Output.Strings.String_Sink)
   is
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile (Script);
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source (Input, "records");
      Result : Sedlib.Execution.Execution_Result;
   begin
      Assert
        (Sedlib.Compilation.Succeeded (Compiled),
         "script compiles: " & Script);
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (Result.Succeeded, "execution succeeds: " & Script);
   end Execute_With_Recording;

   procedure Assert_Event
     (Sink       : Sedlib.Output.Strings.String_Sink;
      Index      : Positive;
      Kind       : Sedlib.Output.Event_Kind;
      Text       : String;
      Terminated : Boolean;
      Label      : String)
   is
      Event : constant Sedlib.Output.Output_Event :=
        Sedlib.Output.Strings.Recorded_Event (Sink, Index);
   begin
      Assert (Event.Kind = Kind, Label & " kind");
      Assert
        (Sedlib.Text.To_String (Event.Text) = Text,
         Label & " text");
      Assert (Event.Has_Terminator = Terminated, Label & " terminator");
      Assert (Event.Input_Line = 1, Label & " source line metadata");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         Label & " source name metadata");
   end Assert_Event;

   procedure Immediate_Explicit_Automatic_Then_Append
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Sink : Sedlib.Output.Strings.String_Sink;
   begin
      Execute_With_Recording
        ("i before;p;a after", "a" & ASCII.LF, Sink);
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 4,
         "four structured output events");
      Assert_Event
        (Sink, 1, Sedlib.Output.Inserted_Text, "before", True, "insert");
      Assert_Event
        (Sink, 2, Sedlib.Output.Explicit_Print, "a", True, "explicit print");
      Assert_Event
        (Sink, 3, Sedlib.Output.Automatic_Print, "a", True, "automatic print");
      Assert_Event
        (Sink, 4, Sedlib.Output.Appended_Text, "after", True, "append");
   end Immediate_Explicit_Automatic_Then_Append;

   procedure Delete_Flushes_Append_Without_Automatic
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Sink : Sedlib.Output.Strings.String_Sink;
   begin
      Execute_With_Recording ("a after;d", "a" & ASCII.LF, Sink);
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "delete flushes only the deferred append");
      Assert_Event
        (Sink, 1, Sedlib.Output.Appended_Text, "after", True, "append");
   end Delete_Flushes_Append_Without_Automatic;

   procedure Change_Text_Precedes_Pending_Appends
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Sink : Sedlib.Output.Strings.String_Sink;
   begin
      Execute_With_Recording ("a after;c changed", "a" & ASCII.LF, Sink);
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 2,
         "change and append events");
      Assert_Event
        (Sink, 1, Sedlib.Output.Changed_Text, "changed", True, "change");
      Assert_Event
        (Sink, 2, Sedlib.Output.Appended_Text, "after", True, "append");
   end Change_Text_Precedes_Pending_Appends;

   procedure Quit_Prints_Current_Before_Pending_Appends
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Sink : Sedlib.Output.Strings.String_Sink;
   begin
      Execute_With_Recording ("a after;q", "a" & ASCII.LF & "b" & ASCII.LF, Sink);
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 2,
         "quit print and append events");
      Assert_Event
        (Sink, 1, Sedlib.Output.Automatic_Print, "a", True, "quit print");
      Assert_Event
        (Sink, 2, Sedlib.Output.Appended_Text, "after", True, "append");
   end Quit_Prints_Current_Before_Pending_Appends;

   overriding procedure Register_Tests (Test : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (Test,
         Immediate_Explicit_Automatic_Then_Append'Access,
         "immediate explicit automatic then append");
      Register_Routine
        (Test,
         Delete_Flushes_Append_Without_Automatic'Access,
         "delete flushes append without automatic");
      Register_Routine
        (Test,
         Change_Text_Precedes_Pending_Appends'Access,
         "change text precedes pending appends");
      Register_Routine
        (Test,
         Quit_Prints_Current_Before_Pending_Appends'Access,
         "quit prints current before pending appends");
   end Register_Tests;
end Sedlib_Test_Suite.Output_Ordering;
