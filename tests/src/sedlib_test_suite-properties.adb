with AUnit.Assertions;
with Project_Tools.Test_Fixtures;
with Sedlib.Compilation;
with Sedlib.Diagnostics;
with Sedlib.Execution;
with Sedlib.Input.Strings;
with Sedlib.Options;
with Sedlib.Output.Strings;
with Sedlib_Test_Suite.Support;

package body Sedlib_Test_Suite.Properties is
   use AUnit.Assertions;
   use type Sedlib.Execution.Execution_Statistics;
   use type Sedlib.Execution.Termination_Reason;
   use Sedlib_Test_Suite.Support;

   overriding function Name (Test : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (Test);
   begin
      return AUnit.Format ("sedlib properties");
   end Name;

   procedure Property_Identity_Replays_Input
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Seeds : constant array (Positive range <>) of Seed_Value :=
        [16#0000_0001#, 16#0000_002A#, 16#0000_0100#, 16#0001_0001#,
         16#C0DE_2022#];
   begin
      for Seed of Seeds loop
         declare
            Input : constant String := Generated_Input (Seed);
         begin
            Assert
              (Run ("", Input) = Input,
               "identity property failed for seed"
               & Project_Tools.Test_Fixtures.Seed_Image (Seed));
         end;
      end loop;
   end Property_Identity_Replays_Input;

   procedure Property_Suppressed_Identity_Is_Empty
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Seeds : constant array (Positive range <>) of Seed_Value :=
        [16#0000_0003#, 16#0000_0045#, 16#0000_0123#, 16#00AB_CDEF#];
   begin
      for Seed of Seeds loop
         declare
            Input : constant String := Generated_Input (Seed);
         begin
            Assert
              (Run ("", Input, False) = "",
               "suppressed identity failed for seed"
               & Project_Tools.Test_Fixtures.Seed_Image (Seed));
         end;
      end loop;
   end Property_Suppressed_Identity_Is_Empty;

   procedure Property_Hold_Round_Trip_Preserves_Input
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Seeds : constant array (Positive range <>) of Seed_Value :=
        [16#0000_0005#, 16#0000_0055#, 16#0000_0555#, 16#0005_5555#];
   begin
      for Seed of Seeds loop
         declare
            Input : constant String := Generated_Input (Seed);
         begin
            Assert
              (Run ("h;g", Input) = Input,
               "hold round trip failed for seed"
               & Project_Tools.Test_Fixtures.Seed_Image (Seed));
         end;
      end loop;
   end Property_Hold_Round_Trip_Preserves_Input;

   procedure Property_Exchange_Round_Trip_Preserves_Input
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Seeds : constant array (Positive range <>) of Seed_Value :=
        [16#0000_0007#, 16#0000_0077#, 16#0000_0777#, 16#0007_7777#];
   begin
      for Seed of Seeds loop
         declare
            Input : constant String := Generated_Input (Seed);
         begin
            Assert
              (Run ("x;x", Input) = Input,
               "exchange round trip failed for seed"
               & Project_Tools.Test_Fixtures.Seed_Image (Seed));
         end;
      end loop;
   end Property_Exchange_Round_Trip_Preserves_Input;

   procedure Property_No_Match_Substitution_Does_Not_Enable_T
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Seeds : constant array (Positive range <>) of Seed_Value :=
        [16#0000_0009#, 16#0000_0099#, 16#0000_0999#, 16#0009_9999#];
      Script : constant String := "s/z/Z/;t skipped;y/abc/ABC/;b;:skipped;y/abc/xxx/";
   begin
      for Seed of Seeds loop
         declare
            Input : constant String := Generated_Input (Seed);
         begin
            Assert
              (Run (Script, Input) = Upper_ABC (Input),
               "no-match substitution t property failed for seed"
               & Project_Tools.Test_Fixtures.Seed_Image (Seed));
         end;
      end loop;
   end Property_No_Match_Substitution_Does_Not_Enable_T;

   procedure Property_Transliteration_Identity_Preserves_Input
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Seeds : constant array (Positive range <>) of Seed_Value :=
        [16#0000_000B#, 16#0000_00BB#, 16#0000_0BBB#, 16#000B_BBBB#];
   begin
      for Seed of Seeds loop
         declare
            Input : constant String := Generated_Input (Seed);
         begin
            Assert
              (Run ("y/abc/abc/", Input) = Input,
               "identity transliteration failed for seed"
               & Project_Tools.Test_Fixtures.Seed_Image (Seed));
         end;
      end loop;
   end Property_Transliteration_Identity_Preserves_Input;

   procedure Property_Zero_Length_Global_Byte_Progress
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Seeds : constant array (Positive range <>) of Seed_Value :=
        [16#0000_0000#, 16#0000_0101#, 16#0000_2022#, 16#5EED_0001#,
         16#ABCD_EF01#];
   begin
      for Seed of Seeds loop
         declare
            Input : constant String := Generated_Input (Seed);
         begin
            Assert
              (Run ("s/(?=.)/X/g", Input) =
               Expected_Prefix_Each_Byte (Input, 1),
               "byte zero-length global property failed for seed"
               & Project_Tools.Test_Fixtures.Seed_Image (Seed));
            Assert
              (Run ("s/(?=.)/X/2g", Input) =
               Expected_Prefix_Each_Byte (Input, 2),
               "byte zero-length numbered-global property failed for seed"
               & Project_Tools.Test_Fixtures.Seed_Image (Seed));
         end;
      end loop;
   end Property_Zero_Length_Global_Byte_Progress;

   procedure Property_Zero_Length_Global_UTF8_Progress
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Seeds : constant array (Positive range <>) of Seed_Value :=
        [16#0000_0303#, 16#0000_4040#, 16#0000_7777#, 16#CAFE_2022#];
   begin
      for Seed of Seeds loop
         declare
            Input : constant String := Generated_UTF8_Input (Seed);
         begin
            Assert
              (Run_UTF8 ("s/(?=.)/X/g", Input) =
               Expected_Prefix_Each_UTF8_Scalar (Input, 1),
               "UTF-8 zero-length global property failed for seed"
               & Project_Tools.Test_Fixtures.Seed_Image (Seed));
            Assert
              (Run_UTF8 ("s/(?=.)/X/2g", Input) =
               Expected_Prefix_Each_UTF8_Scalar (Input, 2),
               "UTF-8 zero-length numbered-global property failed for seed"
               & Project_Tools.Test_Fixtures.Seed_Image (Seed));
         end;
      end loop;
   end Property_Zero_Length_Global_UTF8_Progress;

   procedure Property_Compile_And_Execution_Determinism
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Script : constant String := "h;G;s/a/A/g;P";
      Input  : constant String := Generated_Input (16#5ED1_0001#);
      First_Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile (Script);
      Second_Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile (Script);
      First_Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source (Input);
      Second_Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source (Input);
      First_Sink  : Sedlib.Output.Strings.String_Sink;
      Second_Sink : Sedlib.Output.Strings.String_Sink;
      First_Result  : Sedlib.Execution.Execution_Result;
      Second_Result : Sedlib.Execution.Execution_Result;
   begin
      Assert
        (Sedlib.Compilation.Succeeded (First_Compiled),
         "first deterministic compile succeeds");
      Assert
        (Sedlib.Compilation.Succeeded (Second_Compiled),
         "second deterministic compile succeeds");
      Assert
        (Sedlib.Diagnostics.Length
           (Sedlib.Compilation.Diagnostics (First_Compiled)) =
         Sedlib.Diagnostics.Length
           (Sedlib.Compilation.Diagnostics (Second_Compiled)),
         "deterministic compile diagnostic count matches");

      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (First_Compiled),
         Source  => First_Source,
         Sink    => First_Sink,
         Result  => First_Result);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (First_Compiled),
         Source  => Second_Source,
         Sink    => Second_Sink,
         Result  => Second_Result);

      Assert (First_Result.Succeeded, "first deterministic execution succeeds");
      Assert (Second_Result.Succeeded, "second deterministic execution succeeds");
      Assert
        (Sedlib.Output.Strings.Output_String (First_Sink) =
         Sedlib.Output.Strings.Output_String (Second_Sink),
         "deterministic execution output matches");
      Assert
        (First_Result.Termination = Second_Result.Termination,
         "deterministic execution termination matches");
      Assert
        (First_Result.Statistics = Second_Result.Statistics,
         "deterministic execution statistics match");
      Assert
        (Run (Script, Input) =
         Sedlib.Output.Strings.Output_String (Second_Sink),
         "deterministic compile behavior matches convenience execution");
   end Property_Compile_And_Execution_Determinism;

   procedure Parser_Fuzz_Generated_Scripts_Are_Bounded
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Options);
      Seeds : constant array (Positive range <>) of Seed_Value :=
        [16#F00D_0001#, 16#F00D_0002#, 16#F00D_0003#, 16#F00D_0004#,
         16#F00D_0005#, 16#F00D_0006#, 16#F00D_0007#, 16#F00D_0008#,
         16#F00D_0009#, 16#F00D_000A#, 16#F00D_000B#, 16#F00D_000C#];
   begin
      Limits.Diagnostic_Count := 6;
      Sedlib.Options.Set_Limits (Options, Limits);

      for Seed of Seeds loop
         declare
            Script   : constant String := Generated_Fuzz_Script (Seed);
            Compiled : constant Sedlib.Compilation.Compilation_Result :=
              Sedlib.Compilation.Compile (Script, Options);
            Diags    : constant Sedlib.Diagnostics.Diagnostic_List :=
              Sedlib.Compilation.Diagnostics (Compiled);
         begin
            Assert_Fuzz_Diagnostics_Are_Bounded
              (Script, Diags, 64,
               "seed" & Project_Tools.Test_Fixtures.Seed_Image (Seed));
            Assert
              ((not Sedlib.Compilation.Succeeded (Compiled))
               or else not Sedlib.Diagnostics.Has_Errors (Diags),
               "valid program reported error diagnostics for seed"
               & Project_Tools.Test_Fixtures.Seed_Image (Seed));
         end;
      end loop;
   end Parser_Fuzz_Generated_Scripts_Are_Bounded;

   procedure Parser_Fuzz_Malformed_Corpus_Fails_Structurally
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);

      procedure Check (Script : String; Name : String) is
         Compiled : constant Sedlib.Compilation.Compilation_Result :=
           Sedlib.Compilation.Compile (Script);
      begin
         Assert
           (not Sedlib.Compilation.Succeeded (Compiled),
            "malformed script compiled unexpectedly: " & Name);
         Assert
           (Sedlib.Diagnostics.Has_Errors
              (Sedlib.Compilation.Diagnostics (Compiled)),
            "malformed script lacks error diagnostics: " & Name);
         Assert_Fuzz_Diagnostics_Are_Bounded
           (Script, Sedlib.Compilation.Diagnostics (Compiled), 100, Name);
      end Check;
   begin
      Check ("s/a", "incomplete substitution expression");
      Check ("s/a/b/q", "invalid substitution flag");
      Check ("y/abc/ab/", "transliteration length mismatch");
      Check ("{p", "unclosed group");
      Check ("}", "unexpected group end");
      Check ("b missing", "undefined branch label");
      Check ("0~0p", "invalid periodic step");
   end Parser_Fuzz_Malformed_Corpus_Fails_Structurally;

   procedure Parser_Fuzz_Invalid_UTF8_Does_Not_Escape
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Script : constant String := "s/" & Character'Val (16#C0#) & "/x/";
      Compiled : Sedlib.Compilation.Compilation_Result;
   begin
      Sedlib.Options.Set_Text_Mode (Options, Sedlib.Options.UTF8_Mode);
      Compiled := Sedlib.Compilation.Compile (Script, Options);
      Assert
        (not Sedlib.Compilation.Succeeded (Compiled),
         "invalid UTF-8 fuzz script fails structurally");
      Assert_Fuzz_Diagnostics_Are_Bounded
        (Script, Sedlib.Compilation.Diagnostics (Compiled), 100,
         "invalid UTF-8 fuzz script");
   end Parser_Fuzz_Invalid_UTF8_Does_Not_Escape;

   overriding procedure Register_Tests (Test : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (Test,
         Property_Identity_Replays_Input'Access,
         "property identity replays generated input");
      Register_Routine
        (Test,
         Property_Suppressed_Identity_Is_Empty'Access,
         "property suppressed identity is empty");
      Register_Routine
        (Test,
         Property_Hold_Round_Trip_Preserves_Input'Access,
         "property hold round trip preserves input");
      Register_Routine
        (Test,
         Property_Exchange_Round_Trip_Preserves_Input'Access,
         "property exchange round trip preserves input");
      Register_Routine
        (Test,
         Property_No_Match_Substitution_Does_Not_Enable_T'Access,
         "property no-match substitution does not enable t");
      Register_Routine
        (Test,
         Property_Transliteration_Identity_Preserves_Input'Access,
         "property transliteration identity preserves input");
      Register_Routine
        (Test,
         Property_Zero_Length_Global_Byte_Progress'Access,
         "property zero-length global byte progress");
      Register_Routine
        (Test,
         Property_Zero_Length_Global_UTF8_Progress'Access,
         "property zero-length global UTF-8 progress");
      Register_Routine
        (Test,
         Property_Compile_And_Execution_Determinism'Access,
         "property compile and execution determinism");
      Register_Routine
        (Test,
         Parser_Fuzz_Generated_Scripts_Are_Bounded'Access,
         "parser fuzz generated scripts are bounded");
      Register_Routine
        (Test,
         Parser_Fuzz_Malformed_Corpus_Fails_Structurally'Access,
         "parser fuzz malformed corpus fails structurally");
      Register_Routine
        (Test,
         Parser_Fuzz_Invalid_UTF8_Does_Not_Escape'Access,
         "parser fuzz invalid UTF-8 does not escape");
   end Register_Tests;
end Sedlib_Test_Suite.Properties;
