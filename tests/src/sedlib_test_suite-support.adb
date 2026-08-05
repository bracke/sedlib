with Ada.Strings.Unbounded;
with AUnit.Assertions;
with Project_Tools.Test_Fixtures;
with Sedlib.Compilation;
with Sedlib.Diagnostics;
with Sedlib.Execution;
with Sedlib.Input.Strings;
with Sedlib.Output.Strings;

package body Sedlib_Test_Suite.Support is
   use AUnit.Assertions;
   use type Ada.Streams.Stream_Element_Offset;

   function UTF8_Scalar_Bytes (Input : String; First : Positive) return Positive is
      Lead : constant Natural := Character'Pos (Input (First));
   begin
      if Lead < 16#80# then
         return 1;
      elsif Lead < 16#E0# then
         return 2;
      elsif Lead < 16#F0# then
         return 3;
      else
         return 4;
      end if;
   end UTF8_Scalar_Bytes;

   overriding procedure Read
     (Stream : in out Memory_Stream;
      Item   : out Ada.Streams.Stream_Element_Array;
      Last   : out Ada.Streams.Stream_Element_Offset)
   is
      Written : Natural := 0;
      Data    : constant String := Sedlib.Text.To_String (Stream.Data);
   begin
      if Stream.Fail_Read then
         raise Program_Error with "injected stream read failure";
      end if;

      if Stream.Cursor > Data'Last then
         Last := Item'First - Ada.Streams.Stream_Element_Offset'(1);
         return;
      end if;

      for Index in Item'Range loop
         exit when Stream.Cursor > Data'Last;
         Item (Index) :=
           Ada.Streams.Stream_Element
             (Character'Pos (Data (Stream.Cursor)));
         Stream.Cursor := Stream.Cursor + 1;
         Written := Written + 1;
         Last := Index;
      end loop;

      if Written = 0 then
         Last := Item'First - Ada.Streams.Stream_Element_Offset'(1);
      end if;
   end Read;

   overriding procedure Write
     (Stream : in out Memory_Stream;
      Item   : Ada.Streams.Stream_Element_Array)
   is
      pragma Unreferenced (Stream, Item);
   begin
      null;
   end Write;

   overriding function Read
     (Source : in out Raising_Source) return Sedlib.Input.Read_Result is
   begin
      Source.Calls := Source.Calls + 1;
      raise Program_Error with "injected source failure";
      return (Status => Sedlib.Input.End_Of_Input, others => <>);
   end Read;

   overriding function Is_Cancelled
     (Source : Flag_Cancellation) return Boolean is
   begin
      return Source.Flag /= null and then Source.Flag.all;
   end Is_Cancelled;

   overriding function Is_Cancelled
     (Source : Always_Cancelled) return Boolean
   is
      pragma Unreferenced (Source);
   begin
      return True;
   end Is_Cancelled;

   overriding function Is_Cancelled
     (Source : Counting_Cancellation) return Boolean is
   begin
      if Source.Calls = null then
         return False;
      end if;

      Source.Calls.all := Source.Calls.all + 1;
      return Source.Calls.all >= Source.Cancel_After;
   end Is_Cancelled;

   overriding function Emit
     (Sink  : in out Flagging_Sink;
      Event : Sedlib.Output.Output_Event) return Sedlib.Output.Sink_Result
   is
      pragma Unreferenced (Event);
   begin
      Sink.Events := Sink.Events + 1;
      if Sink.Flag /= null then
         Sink.Flag.all := True;
      end if;
      return (Status => Sedlib.Output.Accepted, Diagnostic => <>);
   end Emit;

   overriding function Emit
     (Sink  : in out Rejecting_Sink;
      Event : Sedlib.Output.Output_Event) return Sedlib.Output.Sink_Result
   is
      pragma Unreferenced (Event);
   begin
      Sink.Calls := Sink.Calls + 1;
      return
        (Status     => Sedlib.Output.Rejected,
         Diagnostic =>
           Sedlib.Diagnostics.Make
             (Sedlib.Diagnostics.Output_Write_Failed,
              Sedlib.Diagnostics.Error,
              Sedlib.Diagnostics.Output_Processing));
   end Emit;

   overriding function Emit
     (Sink  : in out Raising_Sink;
      Event : Sedlib.Output.Output_Event) return Sedlib.Output.Sink_Result
   is
      pragma Unreferenced (Event);
   begin
      Sink.Calls := Sink.Calls + 1;
      raise Program_Error with "injected sink failure";
      return (Status => Sedlib.Output.Accepted, Diagnostic => <>);
   end Emit;

   overriding function Read_All
     (Provider : in out Fake_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result
   is
      pragma Unreferenced (Name);
   begin
      if Provider.Raise_Read then
         raise Program_Error with "injected provider read failure";
      end if;

      if Provider.Fail_Read then
         return
           (Status => Sedlib.Resources.Operation_Failed,
            Diagnostic =>
              Sedlib.Diagnostics.Make
                (Sedlib.Diagnostics.Resource_Read_Failed,
                 Sedlib.Diagnostics.Error,
                 Sedlib.Diagnostics.Resource_Access),
            others => <>);
      end if;

      return
        (Status         => Sedlib.Resources.Resource_Success,
         Text           => Provider.Read_Text,
         Has_Terminator => Provider.Read_Terminated,
         Diagnostic     => <>);
   end Read_All;

   overriding function Read_Record
     (Provider : in out Fake_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result is
   begin
      return Read_All (Provider, Name);
   end Read_Record;

   overriding function Write_All
     (Provider       : in out Fake_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result is
   begin
      if Provider.Raise_Write then
         raise Program_Error with "injected provider write failure";
      end if;

      if Provider.Fail_Write then
         return
           (Status => Sedlib.Resources.Operation_Failed,
            Diagnostic =>
              Sedlib.Diagnostics.Make
                (Sedlib.Diagnostics.Resource_Write_Failed,
                 Sedlib.Diagnostics.Error,
                 Sedlib.Diagnostics.Resource_Access),
            others => <>);
      end if;

      Provider.Write_Count := Provider.Write_Count + 1;
      Provider.Last_Write_Name := Sedlib.Text.To_Text (Name);
      Provider.Last_Write_Text := Text;
      Provider.Last_Terminated := Has_Terminator;
      return (Status => Sedlib.Resources.Resource_Success, others => <>);
   end Write_All;

   overriding function Write_First_Line
     (Provider       : in out Fake_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result is
   begin
      return Write_All (Provider, Name, Text, Has_Terminator);
   end Write_First_Line;

   function Run (Script, Input : String) return String is
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile (Script);
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source (Input);
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
   begin
      Assert
        (Sedlib.Compilation.Succeeded (Compiled),
         "script compiles: " & Script);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (Result.Succeeded, "execution succeeds: " & Script);
      return Sedlib.Output.Strings.Output_String (Sink);
   end Run;

   function Run
     (Script : String;
      Input  : String;
      Auto   : Boolean) return String
   is
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile (Script);
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source (Input);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Assert
        (Sedlib.Compilation.Succeeded (Compiled),
         "script compiles: " & Script);
      Sedlib.Options.Set_Automatic_Output (Options, Auto);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (Result.Succeeded, "execution succeeds: " & Script);
      return Sedlib.Output.Strings.Output_String (Sink);
   end Run;

   function Run_Extended (Script, Input : String) return String is
      Options  : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Source   : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source (Input);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Mode (Options, Sedlib.Options.Extended_Mode);
      Compiled := Sedlib.Compilation.Compile (Script, Options);
      Assert
        (Sedlib.Compilation.Succeeded (Compiled),
         "extended script compiles: " & Script);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (Result.Succeeded, "execution succeeds: " & Script);
      return Sedlib.Output.Strings.Output_String (Sink);
   end Run_Extended;

   function Run_UTF8 (Script, Input : String) return String is
      Compile_Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Run_Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Source   : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source (Input);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Text_Mode
        (Compile_Options, Sedlib.Options.UTF8_Mode);
      Sedlib.Options.Set_Text_Mode
        (Run_Options, Sedlib.Options.UTF8_Mode);
      Compiled := Sedlib.Compilation.Compile (Script, Compile_Options);
      Assert
        (Sedlib.Compilation.Succeeded (Compiled),
         "UTF-8 script compiles: " & Script);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Run_Options,
         Result  => Result);
      Assert (Result.Succeeded, "UTF-8 execution succeeds: " & Script);
      return Sedlib.Output.Strings.Output_String (Sink);
   end Run_UTF8;

   function Compile_Succeeds (Script : String) return Boolean is
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile (Script);
   begin
      return Sedlib.Compilation.Succeeded (Compiled);
   end Compile_Succeeds;

   function Compile_Succeeds
     (Script : String;
      Mode   : Sedlib.Options.Language_Mode) return Boolean
   is
      Options  : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
   begin
      Sedlib.Options.Set_Mode (Options, Mode);
      Compiled := Sedlib.Compilation.Compile (Script, Options);
      return Sedlib.Compilation.Succeeded (Compiled);
   end Compile_Succeeds;

   function Compile_Succeeds
     (Script  : String;
      Options : Sedlib.Options.Compile_Options) return Boolean
   is
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile (Script, Options);
   begin
      return Sedlib.Compilation.Succeeded (Compiled);
   end Compile_Succeeds;

   function Compile_Succeeds
     (Script : String;
      Limits : Sedlib.Options.Compile_Limits) return Boolean
   is
      Options  : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
   begin
      Sedlib.Options.Set_Limits (Options, Limits);
      Compiled := Sedlib.Compilation.Compile (Script, Options);
      return Sedlib.Compilation.Succeeded (Compiled);
   end Compile_Succeeds;

   function Generated_Input (Seed : Seed_Value) return String is
      use Ada.Strings.Unbounded;
      State   : Seed_Value := Seed;
      Text    : Unbounded_String;
      Value   : Natural;
      Records : Natural;
   begin
      Project_Tools.Test_Fixtures.Advance (State, Value);
      Records := Value mod 7;

      for Record_Index in 1 .. Records loop
         declare
            Length : Natural;
         begin
            Project_Tools.Test_Fixtures.Advance (State, Value);
            Length := Value mod 8;
            Append
              (Text,
               Project_Tools.Test_Fixtures.Generated_Text
                 (State, Length, (First => 'a', Last => 'c')));
         end;

         Project_Tools.Test_Fixtures.Advance (State, Value);
         if Record_Index < Records or else Value mod 2 = 0 then
            Append (Text, ASCII.LF);
         end if;
      end loop;

      return To_String (Text);
   end Generated_Input;

   function Generated_UTF8_Input (Seed : Seed_Value) return String is
      use Ada.Strings.Unbounded;
      State   : Seed_Value := Seed;
      Text    : Unbounded_String;
      Value   : Natural;
      Records : Natural;
      E_Acute : constant String :=
        String'(1 => Character'Val (16#C3#), 2 => Character'Val (16#A9#));
      Euro    : constant String :=
        String'
          (1 => Character'Val (16#E2#),
           2 => Character'Val (16#82#),
           3 => Character'Val (16#AC#));
   begin
      Project_Tools.Test_Fixtures.Advance (State, Value);
      Records := 1 + Value mod 5;

      for Record_Index in 1 .. Records loop
         declare
            Length : Natural;
         begin
            Project_Tools.Test_Fixtures.Advance (State, Value);
            Length := Value mod 6;

            for Scalar_Index in 1 .. Length loop
               pragma Unreferenced (Scalar_Index);
               Project_Tools.Test_Fixtures.Advance (State, Value);
               case Value mod 3 is
                  when 0 =>
                     Append (Text, 'a');
                  when 1 =>
                     Append (Text, E_Acute);
                  when others =>
                     Append (Text, Euro);
               end case;
            end loop;
         end;

         Project_Tools.Test_Fixtures.Advance (State, Value);
         if Record_Index < Records or else Value mod 2 = 0 then
            Append (Text, ASCII.LF);
         end if;
      end loop;

      return To_String (Text);
   end Generated_UTF8_Input;

   function Generated_Fuzz_Script (Seed : Seed_Value) return String is
      use Ada.Strings.Unbounded;
      State     : Seed_Value := Seed;
      Text      : Unbounded_String;
      Value     : Natural;
      Fragments : Natural;
   begin
      Project_Tools.Test_Fixtures.Advance (State, Value);
      Fragments := 6 + Value mod 12;

      for Fragment in 1 .. Fragments loop
         Project_Tools.Test_Fixtures.Advance (State, Value);
         case Value mod 14 is
            when 0 =>
               Append (Text, "s/a/A/g;");
            when 1 =>
               Append (Text, "s/a");
            when 2 =>
               Append (Text, "/unterminated");
            when 3 =>
               Append (Text, "{");
            when 4 =>
               Append (Text, "}");
            when 5 =>
               Append (Text, ":label");
               Append (Text, Character'Val (Character'Pos ('0') + Fragment mod 10));
               Append (Text, ";");
            when 6 =>
               Append (Text, "b missing_label;");
            when 7 =>
               Append (Text, "1,/");
               Append (Text, Character'Val (Character'Pos ('a') + Fragment mod 3));
            when 8 =>
               Append (Text, "y/abc/ab/;");
            when 9 =>
               Append (Text, "a");
               Append (Text, Character'Val (16#FF#));
            when 10 =>
               Append (Text, "2{p;");
            when 11 =>
               Append (Text, "0~0p;");
            when 12 =>
               Append (Text, "s/(a)/\9/;");
            when others =>
               Append (Text, "# generated comment");
         end case;

         Project_Tools.Test_Fixtures.Advance (State, Value);
         if Value mod 3 = 0 then
            Append (Text, ASCII.LF);
         end if;
      end loop;

      return To_String (Text);
   end Generated_Fuzz_Script;

   function Upper_ABC (Input : String) return String is
      Result : String := Input;
   begin
      for Index in Result'Range loop
         case Result (Index) is
            when 'a' =>
               Result (Index) := 'A';
            when 'b' =>
               Result (Index) := 'B';
            when 'c' =>
               Result (Index) := 'C';
            when others =>
               null;
         end case;
      end loop;
      return Result;
   end Upper_ABC;

   function Expected_Prefix_Each_Byte
     (Input          : String;
      First_Selected : Positive) return String
   is
      use Ada.Strings.Unbounded;
      Result     : Unbounded_String;
      Occurrence : Positive := 1;
   begin
      for Ch of Input loop
         if Ch = ASCII.LF then
            Append (Result, Ch);
            Occurrence := 1;
         else
            if Occurrence >= First_Selected then
               Append (Result, 'X');
            end if;
            Append (Result, Ch);
            Occurrence := Occurrence + 1;
         end if;
      end loop;

      return To_String (Result);
   end Expected_Prefix_Each_Byte;

   function Expected_Prefix_Each_UTF8_Scalar
     (Input          : String;
      First_Selected : Positive) return String
   is
      use Ada.Strings.Unbounded;
      Result     : Unbounded_String;
      Index      : Positive := Input'First;
      Occurrence : Positive := 1;
   begin
      while Index <= Input'Last loop
         if Input (Index) = ASCII.LF then
            Append (Result, ASCII.LF);
            Occurrence := 1;
            Index := Index + 1;
         else
            declare
               Count : constant Positive := UTF8_Scalar_Bytes (Input, Index);
               Last  : constant Natural := Index + Count - 1;
            begin
               if Occurrence >= First_Selected then
                  Append (Result, 'X');
               end if;
               Append (Result, Input (Index .. Last));
               Occurrence := Occurrence + 1;
               Index := Last + 1;
            end;
         end if;
      end loop;

      return To_String (Result);
   end Expected_Prefix_Each_UTF8_Scalar;

   procedure Assert_Fuzz_Diagnostics_Are_Bounded
     (Script       : String;
      Diags        : Sedlib.Diagnostics.Diagnostic_List;
      Allowed_Diag : Natural;
      Label        : String)
   is
      Actual_Diags : constant Natural := Sedlib.Diagnostics.Length (Diags);
      Span_Limit   : constant Natural := Script'Length + 1;
      Diag         : Sedlib.Diagnostics.Diagnostic;
   begin
      Assert
        (Actual_Diags <= Allowed_Diag + 2,
         Label & " diagnostic count exceeded bound for script: " & Script);

      for Index in 1 .. Actual_Diags loop
         Diag := Sedlib.Diagnostics.Element (Diags, Index);
         Assert
           (Diag.Span.First.Offset <= Span_Limit,
            Label & " first span offset outside script for script: " & Script);
         Assert
           (Diag.Span.Last.Offset <= Span_Limit,
            Label & " last span offset outside script for script: " & Script);
         Assert
           (Diag.Span.First.Offset <= Diag.Span.Last.Offset,
            Label & " span is reversed for script: " & Script);
      end loop;
   end Assert_Fuzz_Diagnostics_Are_Bounded;
end Sedlib_Test_Suite.Support;
