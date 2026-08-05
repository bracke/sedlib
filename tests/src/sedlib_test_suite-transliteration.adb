with AUnit.Assertions;
with Sedlib.Compilation;
with Sedlib.Execution;
with Sedlib.Input.Strings;
with Sedlib.Options;
with Sedlib.Output.Strings;
with Sedlib_Test_Suite.Support;

package body Sedlib_Test_Suite.Transliteration is
   use AUnit.Assertions;
   use type Sedlib.Execution.Termination_Reason;
   use Sedlib_Test_Suite.Support;

   overriding function Name (Test : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (Test);
   begin
      return AUnit.Format ("sedlib transliteration");
   end Name;

   procedure Transliteration_Operand_Limit_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Sedlib.Options.Default_Compile_Options);
   begin
      Limits.Text_Operand_Bytes := 1;
      Assert
        (not Compile_Succeeds ("y/ab/cd/", Limits),
         "transliteration operand limit is enforced");
   end Transliteration_Operand_Limit_Fails_Compile;

   procedure Transliteration_Maps_Bytes
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("y/abc/ABC/", "abracadabra" & ASCII.LF) =
           "ABrACAdABrA" & ASCII.LF,
         "y maps each source byte independently");
   end Transliteration_Maps_Bytes;

   procedure Numeric_Address_Selects_Transliteration
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("2y/a/A/", "a" & ASCII.LF & "a" & ASCII.LF) =
           "a" & ASCII.LF & "A" & ASCII.LF,
         "numeric address selects y");
   end Numeric_Address_Selects_Transliteration;

   procedure Transliteration_Identity_Preserves_Text
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Run ("y/abc/abc/", "cab" & ASCII.LF) = "cab" & ASCII.LF,
         "identity transliteration preserves pattern space");
   end Transliteration_Identity_Preserves_Text;

   procedure UTF8_Transliteration_Maps_Scalar_To_Shorter_Text
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      E_Acute : constant String :=
        String'(1 => Character'Val (16#C3#), 2 => Character'Val (16#A9#));
   begin
      Assert
        (Run_UTF8 ("y/" & E_Acute & "/e/", E_Acute & ASCII.LF) =
           "e" & ASCII.LF,
         "UTF-8 y maps one scalar to a shorter byte sequence");
   end UTF8_Transliteration_Maps_Scalar_To_Shorter_Text;

   procedure UTF8_Transliteration_Maps_Scalar_To_Longer_Text
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      E_Acute : constant String :=
        String'(1 => Character'Val (16#C3#), 2 => Character'Val (16#A9#));
   begin
      Assert
        (Run_UTF8 ("y/e/" & E_Acute & "/", "e" & ASCII.LF) =
           E_Acute & ASCII.LF,
         "UTF-8 y maps one scalar to a longer byte sequence");
   end UTF8_Transliteration_Maps_Scalar_To_Longer_Text;

   procedure UTF8_Transliteration_Length_Mismatch_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      E_Acute : constant String :=
        String'(1 => Character'Val (16#C3#), 2 => Character'Val (16#A9#));
   begin
      Sedlib.Options.Set_Text_Mode (Options, Sedlib.Options.UTF8_Mode);
      Assert
        (not Compile_Succeeds ("y/" & E_Acute & "/ee/", Options),
         "UTF-8 y compares source and destination scalar counts");
   end UTF8_Transliteration_Length_Mismatch_Fails_Compile;

   procedure Cancellation_During_UTF8_Transliteration
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Calls : constant Natural_Access := new Natural'(0);
      Cancellation : aliased Counting_Cancellation :=
        (Calls => Calls, Cancel_After => 4);
      E_Acute : constant String :=
        String'(1 => Character'Val (16#C3#), 2 => Character'Val (16#A9#));
      Compile_Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Run_Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          (E_Acute & E_Acute & E_Acute & ASCII.LF);
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Text_Mode
        (Compile_Options, Sedlib.Options.UTF8_Mode);
      Sedlib.Options.Set_Text_Mode
        (Run_Options, Sedlib.Options.UTF8_Mode);
      Compiled := Sedlib.Compilation.Compile
        ("y/" & E_Acute & "/e/", Compile_Options);
      Sedlib.Execution.Execute
        (Program      => Sedlib.Compilation.Compiled_Program (Compiled),
         Source       => Source,
         Sink         => Sink,
         Options      => Run_Options,
         Result       => Result,
         Cancellation => Cancellation'Access);
      Assert
        (not Result.Succeeded
         and then Result.Termination = Sedlib.Execution.Cancelled,
         "UTF-8 transliteration observes cancellation");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "cancelled transliteration commits no partial pattern output");
   end Cancellation_During_UTF8_Transliteration;

   procedure Transliteration_Length_Mismatch_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (not Compile_Succeeds ("y/ab/A/"),
         "length mismatch is a compilation error");
   end Transliteration_Length_Mismatch_Fails_Compile;

   procedure Transliteration_Duplicate_Source_Fails_Compile
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (not Compile_Succeeds ("y/aa/AB/"),
         "duplicate source bytes are rejected");
   end Transliteration_Duplicate_Source_Fails_Compile;

   overriding procedure Register_Tests (Test : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (Test,
         Transliteration_Operand_Limit_Fails_Compile'Access,
         "transliteration operand limit fails compile");
      Register_Routine
        (Test,
         Transliteration_Maps_Bytes'Access,
         "y maps bytes");
      Register_Routine
        (Test,
         Numeric_Address_Selects_Transliteration'Access,
         "numeric address selects y");
      Register_Routine
        (Test,
         Transliteration_Identity_Preserves_Text'Access,
         "identity y preserves text");
      Register_Routine
        (Test,
         UTF8_Transliteration_Maps_Scalar_To_Shorter_Text'Access,
         "UTF-8 y maps scalar to shorter text");
      Register_Routine
        (Test,
         UTF8_Transliteration_Maps_Scalar_To_Longer_Text'Access,
         "UTF-8 y maps scalar to longer text");
      Register_Routine
        (Test,
         UTF8_Transliteration_Length_Mismatch_Fails_Compile'Access,
         "UTF-8 y scalar length mismatch fails compile");
      Register_Routine
        (Test,
         Cancellation_During_UTF8_Transliteration'Access,
         "cancellation during UTF-8 transliteration");
      Register_Routine
        (Test,
         Transliteration_Length_Mismatch_Fails_Compile'Access,
         "y length mismatch fails compile");
      Register_Routine
        (Test,
         Transliteration_Duplicate_Source_Fails_Compile'Access,
         "y duplicate source fails compile");
   end Register_Tests;
end Sedlib_Test_Suite.Transliteration;
