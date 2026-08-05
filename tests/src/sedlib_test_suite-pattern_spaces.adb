with AUnit.Assertions;
with Sedlib.Compilation;
with Sedlib.Execution;
with Sedlib.Input.Strings;
with Sedlib.Options;
with Sedlib.Output;
with Sedlib.Output.Strings;
with Sedlib.Text;
with Sedlib_Test_Suite.Support;

package body Sedlib_Test_Suite.Pattern_Spaces is
   use AUnit.Assertions;
   use type Sedlib.Output.Event_Kind;
   use type Sedlib.Text.Text_Value;
   use Sedlib_Test_Suite.Support;

   overriding function Name (Test : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (Test);
   begin
      return AUnit.Format ("sedlib pattern spaces");
   end Name;

   procedure Initial_Hold_Space_Is_Empty
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      --  The hold space starts as an empty line rather than as absent text,
      --  so copying it into the pattern space gives an empty line to print.
      Assert
        (Run ("g", "a" & ASCII.LF) = "" & ASCII.LF,
         "initial hold space copies as an empty terminated pattern");
   end Initial_Hold_Space_Is_Empty;

   procedure Untouched_Hold_Space_Prints_An_Empty_Line
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      --  Every route from an untouched hold space into the pattern space
      --  produces an empty line rather than nothing at all. The terminator
      --  travels with the space, so the starting value is observable and is
      --  pinned here for each command that can expose it.
      Assert
        (Run ("x", "a" & ASCII.LF) = "" & ASCII.LF,
         "x with an untouched hold space prints an empty line");
      Assert
        (Run ("g", "a" & ASCII.LF) = "" & ASCII.LF,
         "g from an untouched hold space prints an empty line");
      Assert
        (Run ("G", "a" & ASCII.LF) = "a" & ASCII.LF & ASCII.LF,
         "G from an untouched hold space appends an empty line");

      --  Once the hold space has been written, the terminator it carries is
      --  the one the pattern space gave it.
      Assert
        (Run ("x", "a") = "" & ASCII.LF,
         "x still prints an empty line when the input line was unterminated");
      Assert
        (Run ("1h;2x", "a" & ASCII.LF & "b") = "a" & ASCII.LF & "a" & ASCII.LF,
         "an exchange after h carries the terminator h recorded");
   end Untouched_Hold_Space_Prints_An_Empty_Line;

   procedure Hold_Copy_Round_Trip
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("h;s/a/A/;g", "a" & ASCII.LF) = "a" & ASCII.LF,
         "h then g restores the original pattern space");
   end Hold_Copy_Round_Trip;

   procedure Exchange_Round_Trip_Restores_Pattern
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("x;x", "a" & ASCII.LF) = "a" & ASCII.LF,
         "x;x restores pattern space");
   end Exchange_Round_Trip_Restores_Pattern;

   procedure Append_To_Hold_Always_Uses_Leading_LF
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("H;g", "a" & ASCII.LF) = ASCII.LF & "a" & ASCII.LF,
         "H appends an LF even when hold space is initially empty");
   end Append_To_Hold_Always_Uses_Leading_LF;

   procedure Append_From_Hold_Always_Uses_LF
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      --  G on an untouched hold space appends a newline and an empty line.
      --  This is what makes the classic "sed G" double-space a file.
      Assert
        (Run ("G", "a" & ASCII.LF) = "a" & ASCII.LF & ASCII.LF,
         "G appends an LF and the empty hold space, double-spacing the input");
   end Append_From_Hold_Always_Uses_LF;

   procedure Addressed_Hold_Command_Selects_Line
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      --  The first cycle copies the still-untouched hold space and prints an
      --  empty line; the later cycles print what line two put there.
      Assert
        (Run ("2h;g", "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "" & ASCII.LF & "b" & ASCII.LF & "b" & ASCII.LF,
         "addressed h updates hold only on the selected line");
   end Addressed_Hold_Command_Selects_Line;

   procedure First_Line_Print_Without_Internal_LF
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("P", "a" & ASCII.LF) = "a" & ASCII.LF & "a" & ASCII.LF,
         "P behaves like p when there is no internal LF");
   end First_Line_Print_Without_Internal_LF;

   procedure First_Line_Print_Stops_At_Internal_LF
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("h;G;P", "a" & ASCII.LF) =
           "a" & ASCII.LF & "a" & ASCII.LF & "a" & ASCII.LF,
         "P prints only bytes before the first internal LF");
   end First_Line_Print_Stops_At_Internal_LF;

   procedure First_Line_Print_Handles_Empty_First_Line
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("H;g;P", "a" & ASCII.LF) =
           ASCII.LF & ASCII.LF & "a" & ASCII.LF,
         "P emits an empty terminated event before leading internal LF");
   end First_Line_Print_Handles_Empty_First_Line;

   procedure Numeric_Address_Selects_First_Line_Print
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2P", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "b" & ASCII.LF & "b" & ASCII.LF,
         "numeric address selects P");
   end Numeric_Address_Selects_First_Line_Print;

   procedure First_Line_Print_Records_Structured_Event
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("N;P");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          ("a" & ASCII.LF & "b" & ASCII.LF, "records");
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result  : Sedlib.Execution.Execution_Result;
      Event   : Sedlib.Output.Output_Event;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);

      Assert (Result.Succeeded, "P event recording execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "P emits one structured event when automatic output is disabled");
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.First_Line_Print,
         "P event kind is First_Line_Print");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("a"),
         "P event contains only the first logical line");
      Assert (Event.Has_Terminator, "P first-line event is terminated");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("records"),
         "P after N uses appended source metadata");
      Assert (Event.Input_Line = 2, "P after N uses appended line metadata");
   end First_Line_Print_Records_Structured_Event;

   procedure Regexp_Anchors_Default_To_Whole_Pattern
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("N;s/^b/X/", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "b" & ASCII.LF,
         "default anchors do not match after an internal LF");
   end Regexp_Anchors_Default_To_Whole_Pattern;

   procedure Regexp_Anchors_Can_Match_Internal_Line
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("N;s/^b/X/");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF & "b" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Assert (Sedlib.Compilation.Succeeded (Compiled), "script compiles");
      Sedlib.Options.Set_Multiline_Anchors (Options, True);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (Result.Succeeded, "execution succeeds");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) =
           "a" & ASCII.LF & "X" & ASCII.LF,
         "multiline anchors match after an internal LF when enabled");
   end Regexp_Anchors_Can_Match_Internal_Line;

   procedure Regexp_Dot_Default_Skips_Internal_LF
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("N;s/a.b/X/", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "b" & ASCII.LF,
         "default dot matching does not consume internal LF");
   end Regexp_Dot_Default_Skips_Internal_LF;

   procedure Regexp_Dot_Can_Match_Internal_LF
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("N;s/a.b/X/");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF & "b" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Assert (Sedlib.Compilation.Succeeded (Compiled), "script compiles");
      Sedlib.Options.Set_Dot_Matches_Newline (Options, True);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (Result.Succeeded, "execution succeeds");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "X" & ASCII.LF,
         "dot can consume internal LF when enabled");
   end Regexp_Dot_Can_Match_Internal_LF;

   overriding procedure Register_Tests (Test : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (Test,
         Initial_Hold_Space_Is_Empty'Access,
         "initial hold space is empty");
      Register_Routine
        (Test,
         Untouched_Hold_Space_Prints_An_Empty_Line'Access,
         "untouched hold space prints an empty line");
      Register_Routine
        (Test,
         Hold_Copy_Round_Trip'Access,
         "h and g round trip pattern space");
      Register_Routine
        (Test,
         Exchange_Round_Trip_Restores_Pattern'Access,
         "x round trip restores pattern space");
      Register_Routine
        (Test,
         Append_To_Hold_Always_Uses_Leading_LF'Access,
         "H appends leading LF");
      Register_Routine
        (Test,
         Append_From_Hold_Always_Uses_LF'Access,
         "G appends LF");
      Register_Routine
        (Test,
         Addressed_Hold_Command_Selects_Line'Access,
         "numeric address selects h");
      Register_Routine
        (Test,
         First_Line_Print_Without_Internal_LF'Access,
         "P prints whole pattern without internal LF");
      Register_Routine
        (Test,
         First_Line_Print_Stops_At_Internal_LF'Access,
         "P stops at internal LF");
      Register_Routine
        (Test,
         First_Line_Print_Handles_Empty_First_Line'Access,
         "P handles empty first logical line");
      Register_Routine
        (Test,
         Numeric_Address_Selects_First_Line_Print'Access,
         "numeric address selects P");
      Register_Routine
        (Test,
         First_Line_Print_Records_Structured_Event'Access,
         "P records structured first-line event");
      Register_Routine
        (Test,
         Regexp_Anchors_Default_To_Whole_Pattern'Access,
         "regexp anchors default to whole pattern");
      Register_Routine
        (Test,
         Regexp_Anchors_Can_Match_Internal_Line'Access,
         "regexp anchors can match internal line");
      Register_Routine
        (Test,
         Regexp_Dot_Default_Skips_Internal_LF'Access,
         "regexp dot skips internal LF by default");
      Register_Routine
        (Test,
         Regexp_Dot_Can_Match_Internal_LF'Access,
         "regexp dot can match internal LF");
   end Register_Tests;
end Sedlib_Test_Suite.Pattern_Spaces;
