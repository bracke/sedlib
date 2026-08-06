with AUnit.Assertions;
with Sedlib.Addresses_Test_Access;
with Sedlib.Compilation;
with Sedlib.Execution;
with Sedlib.Input;
with Sedlib.Options;
with Sedlib.Output;
with Sedlib.Output.Strings;
with Sedlib.Text;
with Sedlib_Test_Suite.Support;

package body Sedlib_Test_Suite.Addresses is
   use AUnit.Assertions;
   use Sedlib_Test_Suite.Support;
   use type Sedlib.Output.Event_Kind;

   type Named_Record_Source is new Sedlib.Input.Record_Source with record
      Cursor : Natural := 1;
   end record;

   overriding function Read
     (Source : in out Named_Record_Source) return Sedlib.Input.Read_Result;

   overriding function Read
     (Source : in out Named_Record_Source) return Sedlib.Input.Read_Result
   is
   begin
      case Source.Cursor is
         when 1 =>
            Source.Cursor := 2;
            return
              (Status     => Sedlib.Input.Record_Available,
               Item       =>
                 (Text           => Sedlib.Text.To_Text ("start"),
                  Has_Terminator => True,
                  Source_Name    => Sedlib.Text.To_Text ("first")),
               Diagnostic => <>);
         when 2 =>
            Source.Cursor := 3;
            return
              (Status     => Sedlib.Input.Record_Available,
               Item       =>
                 (Text           => Sedlib.Text.To_Text ("middle"),
                  Has_Terminator => True,
                  Source_Name    => Sedlib.Text.To_Text ("second")),
               Diagnostic => <>);
         when 3 =>
            Source.Cursor := 4;
            return
              (Status     => Sedlib.Input.Record_Available,
               Item       =>
                 (Text           => Sedlib.Text.To_Text ("end"),
                  Has_Terminator => True,
                  Source_Name    => Sedlib.Text.To_Text ("second")),
               Diagnostic => <>);
         when others =>
            return (Status => Sedlib.Input.End_Of_Input, others => <>);
      end case;
   end Read;

   overriding function Name (Test : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (Test);
   begin
      return AUnit.Format ("sedlib addresses and ranges");
   end Name;

   procedure Numeric_Address_Selects_Print
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2p", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "b" & ASCII.LF & "b" & ASCII.LF,
         "2p selects only line 2 for explicit print");
   end Numeric_Address_Selects_Print;

   procedure Numeric_Address_Selects_Delete
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2d", "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "a" & ASCII.LF & "c" & ASCII.LF,
         "2d deletes only line 2");
   end Numeric_Address_Selects_Delete;

   procedure Numeric_Address_Selects_Substitution
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2s/a/A/", "a" & ASCII.LF & "a" & ASCII.LF) =
           "a" & ASCII.LF & "A" & ASCII.LF,
         "2s substitutes only line 2");
   end Numeric_Address_Selects_Substitution;

   procedure Regexp_Address_Selects_Print
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("/b/p", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "b" & ASCII.LF & "b" & ASCII.LF,
         "regexp address selects matching pattern spaces for p");
   end Regexp_Address_Selects_Print;

   procedure Regexp_Address_Selects_Delete
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("/b/d", "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "a" & ASCII.LF & "c" & ASCII.LF,
         "regexp address selects matching pattern spaces for d");
   end Regexp_Address_Selects_Delete;

   procedure Regexp_Address_Selects_Substitution
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("/a/s/a/A/", "a" & ASCII.LF & "b" & ASCII.LF) =
           "A" & ASCII.LF & "b" & ASCII.LF,
         "regexp address selects matching pattern spaces for s");
   end Regexp_Address_Selects_Substitution;

   procedure Regexp_Address_Does_Not_Set_Substitution_State
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("/a/p;t end;p;:end", "a" & ASCII.LF) =
           "a" & ASCII.LF & "a" & ASCII.LF & "a" & ASCII.LF,
         "regexp address matches do not affect t state");
   end Regexp_Address_Does_Not_Set_Substitution_State;

   procedure Unterminated_Regexp_Address_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (not Compile_Succeeds ("/abc p"),
         "unterminated regexp address is a compilation error");
   end Unterminated_Regexp_Address_Fails_Compile;

   procedure Invalid_Regexp_Address_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (not Compile_Succeeds ("/[/p"),
         "invalid regexp address is a compilation error");
   end Invalid_Regexp_Address_Fails_Compile;

   procedure Final_Address_Selects_Print
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("$p", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "b" & ASCII.LF & "b" & ASCII.LF,
         "$p selects only the final record");
   end Final_Address_Selects_Print;

   procedure Final_Address_Selects_Unterminated_Final_Record
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("$p", "a" & ASCII.LF & "b") =
           "a" & ASCII.LF & "b" & "b",
         "$p selects an unterminated final record without adding a terminator");
   end Final_Address_Selects_Unterminated_Final_Record;

   procedure Final_Address_Selects_Delete
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("$d", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF,
         "$d deletes only the final record");
   end Final_Address_Selects_Delete;

   procedure Final_Address_Does_Not_Create_Synthetic_Record
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("$=", "a" & ASCII.LF) =
           "1" & ASCII.LF & "a" & ASCII.LF,
         "$ sees the existing trailing terminated record, not a synthetic one");
   end Final_Address_Does_Not_Create_Synthetic_Record;

   procedure Final_Address_After_Read_Next_Record
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("n;$p", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "b" & ASCII.LF & "b" & ASCII.LF,
         "$ is refreshed after n reads the next record");
   end Final_Address_After_Read_Next_Record;

   procedure Numeric_Address_Negation_Selects_Other_Records
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2!d", "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "b" & ASCII.LF,
         "numeric-address negation selects every other record");
   end Numeric_Address_Negation_Selects_Other_Records;

   procedure Regexp_Address_Negation_Selects_Nonmatches
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("/b/!p", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "a" & ASCII.LF & "b" & ASCII.LF,
         "regexp-address negation selects nonmatching records");
   end Regexp_Address_Negation_Selects_Nonmatches;

   procedure Final_Address_Negation_Selects_Nonfinal_Records
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("$!d", "a" & ASCII.LF & "b" & ASCII.LF) =
           "b" & ASCII.LF,
         "final-address negation selects nonfinal records");
   end Final_Address_Negation_Selects_Nonfinal_Records;

   procedure Bare_Negation_Selects_No_Records
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("!p", "a" & ASCII.LF) = "a" & ASCII.LF,
         "bare negation flips the implicit always-selected command");
   end Bare_Negation_Selects_No_Records;

   procedure Numeric_Range_Selects_Records
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2,3p", "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "a" & ASCII.LF
           & "b" & ASCII.LF & "b" & ASCII.LF
           & "c" & ASCII.LF & "c" & ASCII.LF,
         "numeric ranges select both endpoints");
   end Numeric_Range_Selects_Records;

   procedure Numeric_Range_End_Already_Passed_Ends_Immediately
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("3,2p", "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "a" & ASCII.LF & "b" & ASCII.LF
           & "c" & ASCII.LF & "c" & ASCII.LF,
         "numeric range ending before the start ends on the activation record");
   end Numeric_Range_End_Already_Passed_Ends_Immediately;

   procedure Regexp_Range_Selects_Through_End_Match
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("/start/,/end/p",
              "pre" & ASCII.LF & "start" & ASCII.LF & "mid" & ASCII.LF
              & "end" & ASCII.LF & "post" & ASCII.LF) =
           "pre" & ASCII.LF
           & "start" & ASCII.LF & "start" & ASCII.LF
           & "mid" & ASCII.LF & "mid" & ASCII.LF
           & "end" & ASCII.LF & "end" & ASCII.LF
           & "post" & ASCII.LF,
         "regexp ranges include the ending record");
   end Regexp_Range_Selects_Through_End_Match;

   procedure Regexp_Range_Does_Not_End_On_Activation_Record
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("/x/,/x/p", "x" & ASCII.LF & "y" & ASCII.LF & "x" & ASCII.LF) =
           "x" & ASCII.LF & "x" & ASCII.LF
           & "y" & ASCII.LF & "y" & ASCII.LF
           & "x" & ASCII.LF & "x" & ASCII.LF,
         "regexp second address is not tested on the activation record");
   end Regexp_Range_Does_Not_End_On_Activation_Record;

   procedure Final_Address_Ends_Range
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2,$d", "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "a" & ASCII.LF,
         "$ can terminate an active range");
   end Final_Address_Ends_Range;

   procedure Range_Negation_Selects_Outside_Range
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2,3!d",
              "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF
              & "d" & ASCII.LF) =
           "b" & ASCII.LF & "c" & ASCII.LF,
         "negated ranges execute outside the selected range");
   end Range_Negation_Selects_Outside_Range;

   procedure Regexp_Range_Persists_Across_Source_Boundary
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("/start/,/end/p");
      Source  : Named_Record_Source;
      Sink    : Sedlib.Output.Strings.String_Sink;
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Assert (Sedlib.Compilation.Succeeded (Compiled), "range script compiles");
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (Result.Succeeded, "range execution succeeds");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) =
           "start" & ASCII.LF & "start" & ASCII.LF
           & "middle" & ASCII.LF & "middle" & ASCII.LF
           & "end" & ASCII.LF & "end" & ASCII.LF,
         "regexp range remains active across source-name boundary");
   end Regexp_Range_Persists_Across_Source_Boundary;

   procedure Numeric_Range_Line_Numbers_Continue_Across_Source_Boundary
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("2,3p");
      Source  : Named_Record_Source;
      Sink    : Sedlib.Output.Strings.String_Sink;
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Assert (Sedlib.Compilation.Succeeded (Compiled), "numeric range compiles");
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (Result.Succeeded, "numeric range execution succeeds");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) =
           "start" & ASCII.LF
           & "middle" & ASCII.LF & "middle" & ASCII.LF
           & "end" & ASCII.LF & "end" & ASCII.LF,
         "numeric range line numbers continue across source-name boundary");
   end Numeric_Range_Line_Numbers_Continue_Across_Source_Boundary;

   procedure Range_After_N_Preserves_Selected_Source_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);

      procedure Assert_Event
        (Sink        : Sedlib.Output.Strings.String_Sink;
         Index       : Positive;
         Kind        : Sedlib.Output.Event_Kind;
         Text        : String;
         Source_Name : String;
         Input_Line  : Natural);

      procedure Assert_Event
        (Sink        : Sedlib.Output.Strings.String_Sink;
         Index       : Positive;
         Kind        : Sedlib.Output.Event_Kind;
         Text        : String;
         Source_Name : String;
         Input_Line  : Natural)
      is
         Event : constant Sedlib.Output.Output_Event :=
           Sedlib.Output.Strings.Recorded_Event (Sink, Index);
      begin
         Assert (Event.Kind = Kind, "event kind at index" & Index'Image);
         Assert
           (Sedlib.Text.To_String (Event.Text) = Text,
            "event text at index" & Index'Image);
         Assert
           (Sedlib.Text.To_String (Event.Source_Name) = Source_Name,
            "event source metadata at index" & Index'Image);
         Assert
           (Event.Input_Line = Input_Line,
            "event input line at index" & Index'Image);
         Assert
           (Event.Has_Terminator,
            "event terminator at index" & Index'Image);
      end Assert_Event;

      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("1,2n;p");
      Source  : Named_Record_Source;
      Sink    : Sedlib.Output.Strings.String_Sink;
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Assert (Sedlib.Compilation.Succeeded (Compiled), "range n compiles");
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);

      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);

      Assert (Result.Succeeded, "range n execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 4,
         "range-selected n produces expected event count");

      Assert_Event
        (Sink, 1, Sedlib.Output.Automatic_Print, "start", "first", 1);
      Assert_Event
        (Sink, 2, Sedlib.Output.Explicit_Print, "middle", "second", 2);
      Assert_Event
        (Sink, 3, Sedlib.Output.Automatic_Print, "middle", "second", 2);
      Assert_Event
        (Sink, 4, Sedlib.Output.Automatic_Print, "end", "second", 3);
   end Range_After_N_Preserves_Selected_Source_Metadata;

   procedure Extended_Range_Plus_Count_Selects_Relative_End
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run_Extended
           ("2,+1p",
            "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF & "d" & ASCII.LF) =
           "a" & ASCII.LF
           & "b" & ASCII.LF & "b" & ASCII.LF
           & "c" & ASCII.LF & "c" & ASCII.LF
           & "d" & ASCII.LF,
         "+N range ending selects the activation record and N following records");
   end Extended_Range_Plus_Count_Selects_Relative_End;

   procedure Extended_Range_Plus_Zero_Ends_On_Activation
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run_Extended ("2,+0p", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "b" & ASCII.LF & "b" & ASCII.LF,
         "+0 range ending ends on the activation record");
   end Extended_Range_Plus_Zero_Ends_On_Activation;

   procedure Extended_Range_Next_Multiple_Selects_End
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run_Extended
           ("2,~4p",
            "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF
            & "d" & ASCII.LF & "e" & ASCII.LF) =
           "a" & ASCII.LF
           & "b" & ASCII.LF & "b" & ASCII.LF
           & "c" & ASCII.LF & "c" & ASCII.LF
           & "d" & ASCII.LF & "d" & ASCII.LF
           & "e" & ASCII.LF,
         "~N range ending stops at the next matching line multiple");
   end Extended_Range_Next_Multiple_Selects_End;

   procedure Extended_Range_Ending_Fails_In_Portable_Mode
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (not Compile_Succeeds ("2,+1p"),
         "extended relative range endings are rejected in portable mode");
   end Extended_Range_Ending_Fails_In_Portable_Mode;

   procedure Extended_Range_Tilde_Zero_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
   begin
      Sedlib.Options.Set_Mode (Options, Sedlib.Options.Extended_Mode);
      Assert
        (not Sedlib.Compilation.Succeeded
           (Sedlib.Compilation.Compile ("2,~0p", Options)),
         "~0 range ending is rejected");
   end Extended_Range_Tilde_Zero_Fails_Compile;

   procedure Address_Periodic_Arithmetic_Is_Bounded
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Sedlib.Addresses_Test_Access.Assert_Periodic_Address_Arithmetic;
   end Address_Periodic_Arithmetic_Is_Bounded;

   procedure Address_Relative_End_Arithmetic_Is_Bounded
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Sedlib.Addresses_Test_Access.Assert_Relative_End_Arithmetic;
   end Address_Relative_End_Arithmetic_Is_Bounded;

   procedure Address_Next_Multiple_End_Arithmetic_Is_Bounded
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Sedlib.Addresses_Test_Access.Assert_Next_Multiple_End_Arithmetic;
   end Address_Next_Multiple_End_Arithmetic_Is_Bounded;

   procedure Extended_Periodic_Address_Selects_Matching_Lines
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run_Extended
           ("2~2p",
            "1" & ASCII.LF & "2" & ASCII.LF & "3" & ASCII.LF
            & "4" & ASCII.LF & "5" & ASCII.LF) =
           "1" & ASCII.LF & "2" & ASCII.LF & "2" & ASCII.LF
           & "3" & ASCII.LF & "4" & ASCII.LF & "4" & ASCII.LF
           & "5" & ASCII.LF,
         "extended periodic address selects matching lines");
   end Extended_Periodic_Address_Selects_Matching_Lines;

   procedure Extended_Periodic_Zero_First_Selects_Multiples
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run_Extended
           ("0~2p",
            "1" & ASCII.LF & "2" & ASCII.LF & "3" & ASCII.LF
            & "4" & ASCII.LF) =
           "1" & ASCII.LF & "2" & ASCII.LF & "2" & ASCII.LF
           & "3" & ASCII.LF & "4" & ASCII.LF & "4" & ASCII.LF,
         "extended 0~step address selects line multiples");
   end Extended_Periodic_Zero_First_Selects_Multiples;

   procedure Extended_Periodic_Address_Fails_In_Portable_Mode
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (not Compile_Succeeds ("1~2p"),
         "periodic address fails in portable mode");
   end Extended_Periodic_Address_Fails_In_Portable_Mode;

   procedure Extended_Periodic_Zero_Step_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (not Compile_Succeeds ("1~0p", Sedlib.Options.Extended_Mode),
         "periodic address rejects zero step");
   end Extended_Periodic_Zero_Step_Fails_Compile;

   procedure Extended_Zero_Regexp_Range_Deletes_Through_Match
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run_Extended
           ("0,/b/d", "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "c" & ASCII.LF,
         "0,/regexp/ range starts before the first record");
   end Extended_Zero_Regexp_Range_Deletes_Through_Match;

   procedure Extended_Zero_Regexp_Range_Can_End_On_First_Record
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run_Extended ("0,/a/d", "a" & ASCII.LF & "b" & ASCII.LF) =
           "b" & ASCII.LF,
         "0,/regexp/ range may end on the first record");
   end Extended_Zero_Regexp_Range_Can_End_On_First_Record;

   procedure Extended_Zero_Range_Fails_In_Portable_Mode
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (not Compile_Succeeds ("0,/a/d"),
         "0,/regexp/ range fails in portable mode");
   end Extended_Zero_Range_Fails_In_Portable_Mode;

   procedure Extended_Zero_Range_Requires_Regexp_End
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (not Compile_Succeeds ("0,2d", Sedlib.Options.Extended_Mode),
         "zero first address only accepts a regexp range end");
   end Extended_Zero_Range_Requires_Regexp_End;

   --  POSIX puts optional blanks between an address and the command it
   --  selects, and between the negation and its command. Real scripts space
   --  their commands out for readability -- uniq.sed and mac-mf.sed from the
   --  GNU sed suite both do -- so refusing the blanks turns away scripts that
   --  are portable by the letter of the standard.
   procedure Blanks_Separate_Address_From_Command
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("1 p", "a" & ASCII.LF & "b" & ASCII.LF) =
           "a" & ASCII.LF & "a" & ASCII.LF & "b" & ASCII.LF,
         "a blank may separate a line address from its command");
      Assert
        (Run ("/a/ d", "a" & ASCII.LF & "b" & ASCII.LF) = "b" & ASCII.LF,
         "a blank may separate a regexp address from its command");
      Assert
        (Run ("1" & ASCII.HT & "d", "a" & ASCII.LF & "b" & ASCII.LF) =
           "b" & ASCII.LF,
         "a tab separates an address from its command too");
      Assert
        (Run ("1,2 d", "a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF) =
           "c" & ASCII.LF,
         "a blank may follow an address range");
   end Blanks_Separate_Address_From_Command;

   procedure Blanks_Separate_Negation_From_Command
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("1 ! d", "a" & ASCII.LF & "b" & ASCII.LF) = "a" & ASCII.LF,
         "blanks may surround the negation of an addressed command");
   end Blanks_Separate_Negation_From_Command;

   --  A delimiter inside a bracket expression closes nothing. Brackets have
   --  their meaning before the delimiter is looked for, so /[/]/ is an
   --  address matching a slash rather than the empty address /[/ followed by
   --  rubbish. dc.sed from the GNU sed suite relies on it, writing
   --  /|?!*[-+*/%^<>=]/ with the slash both delimiting and inside the set.
   procedure Delimiter_Inside_Bracket_Expression_Is_A_Member
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Input : constant String := "a/b" & ASCII.LF & "xy" & ASCII.LF;
   begin
      Assert
        (Run ("/[/]/d", Input) = "xy" & ASCII.LF,
         "a slash inside brackets does not end a regexp address");
      Assert
        (Run ("s/[/]/:/", Input) = "a:b" & ASCII.LF & "xy" & ASCII.LF,
         "a slash inside brackets does not end a substitution expression");
      Assert
        (Run ("/[-+*/]/d", Input) = "xy" & ASCII.LF,
         "a delimiter among other set members is still a member");
      Assert
        (Run ("/[^/]/!d", Input) = Input,
         "a negated set may hold the delimiter");
      --  Checked in the basic dialect, the one a POSIX sed selects: a leading
      --  ] is a member there, so the set runs on to the second ] and the
      --  slash between them is inside it.
      declare
         Basic : Sedlib.Options.Compile_Options :=
           Sedlib.Options.Default_Compile_Options;
      begin
         Sedlib.Options.Set_Regexp_Dialect
           (Basic, Sedlib.Options.Basic_Dialect);
         Assert
           (Compile_Succeeds ("/[]/]/d", Basic),
            "a leading bracket is a member, so the set runs past it");
      end;
      Assert
        (Run ("/[[:punct:]/]/d", Input) = "xy" & ASCII.LF,
         "a character class inside the set does not end it");

      --  Brackets swallowing the delimiter means an unclosed set leaves the
      --  command unterminated, which is how the reference reports it too.
      Assert
        (not Compile_Succeeds ("s/[x/A/", Sedlib.Options.Portable_Mode),
         "an unclosed bracket expression leaves the command unterminated");
   end Delimiter_Inside_Bracket_Expression_Is_A_Member;

   overriding procedure Register_Tests (Test : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (Test,
         Numeric_Address_Selects_Print'Access,
         "numeric address selects p");
      Register_Routine
        (Test,
         Numeric_Address_Selects_Delete'Access,
         "numeric address selects d");
      Register_Routine
        (Test,
         Numeric_Address_Selects_Substitution'Access,
         "numeric address selects s");
      Register_Routine
        (Test,
         Regexp_Address_Selects_Print'Access,
         "regexp address selects p");
      Register_Routine
        (Test,
         Regexp_Address_Selects_Delete'Access,
         "regexp address selects d");
      Register_Routine
        (Test,
         Regexp_Address_Selects_Substitution'Access,
         "regexp address selects s");
      Register_Routine
        (Test,
         Regexp_Address_Does_Not_Set_Substitution_State'Access,
         "regexp address does not set t state");
      Register_Routine
        (Test,
         Unterminated_Regexp_Address_Fails_Compile'Access,
         "unterminated regexp address fails compile");
      Register_Routine
        (Test,
         Invalid_Regexp_Address_Fails_Compile'Access,
         "invalid regexp address fails compile");
      Register_Routine
        (Test,
         Final_Address_Selects_Print'Access,
         "final address selects p");
      Register_Routine
        (Test,
         Final_Address_Selects_Unterminated_Final_Record'Access,
         "final address selects unterminated final record");
      Register_Routine
        (Test,
         Final_Address_Selects_Delete'Access,
         "final address selects d");
      Register_Routine
        (Test,
         Final_Address_Does_Not_Create_Synthetic_Record'Access,
         "final address does not create synthetic record");
      Register_Routine
        (Test,
         Final_Address_After_Read_Next_Record'Access,
         "final address refreshes after n");
      Register_Routine
        (Test,
         Numeric_Address_Negation_Selects_Other_Records'Access,
         "numeric address negation selects other records");
      Register_Routine
        (Test,
         Regexp_Address_Negation_Selects_Nonmatches'Access,
         "regexp address negation selects nonmatches");
      Register_Routine
        (Test,
         Final_Address_Negation_Selects_Nonfinal_Records'Access,
         "final address negation selects nonfinal records");
      Register_Routine
        (Test,
         Bare_Negation_Selects_No_Records'Access,
         "bare negation selects no records");
      Register_Routine
        (Test,
         Numeric_Range_Selects_Records'Access,
         "numeric range selects records");
      Register_Routine
        (Test,
         Numeric_Range_End_Already_Passed_Ends_Immediately'Access,
         "numeric range end already passed ends immediately");
      Register_Routine
        (Test,
         Regexp_Range_Selects_Through_End_Match'Access,
         "regexp range selects through end match");
      Register_Routine
        (Test,
         Regexp_Range_Does_Not_End_On_Activation_Record'Access,
         "regexp range does not end on activation record");
      Register_Routine
        (Test,
         Final_Address_Ends_Range'Access,
         "final address ends range");
      Register_Routine
        (Test,
         Range_Negation_Selects_Outside_Range'Access,
         "range negation selects outside range");
      Register_Routine
        (Test,
         Regexp_Range_Persists_Across_Source_Boundary'Access,
         "regexp range persists across source boundary");
      Register_Routine
        (Test,
         Numeric_Range_Line_Numbers_Continue_Across_Source_Boundary'Access,
         "numeric range line numbers continue across source boundary");
      Register_Routine
        (Test,
         Range_After_N_Preserves_Selected_Source_Metadata'Access,
         "range after n preserves selected source metadata");
      Register_Routine
        (Test,
         Extended_Range_Plus_Count_Selects_Relative_End'Access,
         "extended +N range ending selects relative end");
      Register_Routine
        (Test,
         Extended_Range_Plus_Zero_Ends_On_Activation'Access,
         "extended +0 range ending ends on activation");
      Register_Routine
        (Test,
         Extended_Range_Next_Multiple_Selects_End'Access,
         "extended ~N range ending selects next multiple");
      Register_Routine
        (Test,
         Extended_Range_Ending_Fails_In_Portable_Mode'Access,
         "extended range ending fails in portable mode");
      Register_Routine
        (Test,
         Extended_Range_Tilde_Zero_Fails_Compile'Access,
         "extended ~0 range ending fails compile");
      Register_Routine
        (Test,
         Address_Periodic_Arithmetic_Is_Bounded'Access,
         "address periodic arithmetic is bounded");
      Register_Routine
        (Test,
         Address_Relative_End_Arithmetic_Is_Bounded'Access,
         "address relative end arithmetic is bounded");
      Register_Routine
        (Test,
         Address_Next_Multiple_End_Arithmetic_Is_Bounded'Access,
         "address next-multiple end arithmetic is bounded");
      Register_Routine
        (Test,
         Extended_Periodic_Address_Selects_Matching_Lines'Access,
         "periodic address selects matching lines");
      Register_Routine
        (Test,
         Extended_Periodic_Zero_First_Selects_Multiples'Access,
         "periodic address supports zero first");
      Register_Routine
        (Test,
         Extended_Periodic_Address_Fails_In_Portable_Mode'Access,
         "periodic address fails in portable mode");
      Register_Routine
        (Test,
         Extended_Periodic_Zero_Step_Fails_Compile'Access,
         "periodic address zero step fails compile");
      Register_Routine
        (Test,
         Extended_Zero_Regexp_Range_Deletes_Through_Match'Access,
         "0 regexp range deletes through match");
      Register_Routine
        (Test,
         Extended_Zero_Regexp_Range_Can_End_On_First_Record'Access,
         "0 regexp range can end on first record");
      Register_Routine
        (Test,
         Extended_Zero_Range_Fails_In_Portable_Mode'Access,
         "0 regexp range fails in portable mode");
      Register_Routine
        (Test,
         Extended_Zero_Range_Requires_Regexp_End'Access,
         "0 range requires regexp end");
      Register_Routine
        (Test,
         Blanks_Separate_Address_From_Command'Access,
         "blanks separate an address from its command");
      Register_Routine
        (Test,
         Blanks_Separate_Negation_From_Command'Access,
         "blanks separate a negation from its command");
      Register_Routine
        (Test,
         Delimiter_Inside_Bracket_Expression_Is_A_Member'Access,
         "a delimiter inside a bracket expression is a member");
   end Register_Tests;
end Sedlib_Test_Suite.Addresses;
