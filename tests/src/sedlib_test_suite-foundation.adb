with AUnit.Assertions;
with Sedlib;
with Sedlib.Bounded_Buffers_Test_Access;
with Sedlib.Checked_Arithmetic;
with Sedlib.Compilation;
with Sedlib.Convenience;
with Sedlib.Execution;
with Sedlib.Text;

package body Sedlib_Test_Suite.Foundation is
   use AUnit.Assertions;
   use type Sedlib.Text.Text_Value;

   overriding function Name (Test : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (Test);
   begin
      return AUnit.Format ("sedlib foundation");
   end Name;

   procedure Text_Value_Assignment_Preserves_Value
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Original : Sedlib.Text.Text_Value := Sedlib.Text.To_Text ("alpha");
      Copy     : Sedlib.Text.Text_Value := Original;
   begin
      Original := Sedlib.Text.To_Text ("beta");
      Assert (Copy = Sedlib.Text.To_Text ("alpha"), "copy retains old value");
      Assert
        (Sedlib.Text.To_String (Original) = "beta",
         "assigned value changes independently");
   end Text_Value_Assignment_Preserves_Value;

   procedure UTF8_Validation_Reports_Byte_Offsets
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Invalid : constant String := "a" & Character'Val (16#C0#) & "b";
   begin
      Assert
        (not Sedlib.Text.Is_Valid_UTF8 (Invalid),
         "overlong UTF-8 lead byte is rejected");
      Assert
        (Sedlib.Text.First_Invalid_UTF8_Offset (Invalid) = 1,
         "invalid UTF-8 offset is byte based");
      Assert
        (Sedlib.Text.UTF8_Scalar_Count (Invalid) = 0,
         "invalid UTF-8 has no scalar count");
   end UTF8_Validation_Reports_Byte_Offsets;

   procedure UTF8_Validator_Rejects_Malformed_Bytes
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Valid_Cent : constant String :=
        String'(1 => Character'Val (16#C2#), 2 => Character'Val (16#A2#));
      Invalid_Overlong : constant String :=
        String'(1 => Character'Val (16#C0#), 2 => Character'Val (16#80#));
   begin
      Assert (Sedlib.Text.Is_Valid_UTF8 ("abc"), "ASCII is valid UTF-8");
      Assert
        (Sedlib.Text.Is_Valid_UTF8 (Valid_Cent),
         "well-formed two-byte sequence is valid UTF-8");
      Assert
        (not Sedlib.Text.Is_Valid_UTF8 (Invalid_Overlong),
         "overlong sequence is invalid UTF-8");
      Assert
        (Sedlib.Text.First_Invalid_UTF8_Offset (Invalid_Overlong) = 0,
         "invalid UTF-8 offset is zero-based");
   end UTF8_Validator_Rejects_Malformed_Bytes;

   procedure Checked_Add_Succeeds_At_Exact_Limit
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Result : Natural := 0;
   begin
      Assert
        (Sedlib.Checked_Arithmetic.Checked_Add (7, 3, 10, Result),
         "exact limit addition succeeds");
      Assert (Result = 10, "exact limit result is returned");
   end Checked_Add_Succeeds_At_Exact_Limit;

   procedure Checked_Add_Fails_One_Beyond_Limit
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Result : Natural := 42;
   begin
      Assert
        (not Sedlib.Checked_Arithmetic.Checked_Add (7, 4, 10, Result),
         "one beyond limit addition fails");
      Assert (Result = 7, "failure returns the left operand deterministically");
   end Checked_Add_Fails_One_Beyond_Limit;

   procedure Bounded_Buffer_Append_Respects_Capacity
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Sedlib.Bounded_Buffers_Test_Access.Assert_Boundary_Behavior;
   end Bounded_Buffer_Append_Respects_Capacity;

   procedure Bounded_Buffer_Delete_Prefix_Is_Bounded
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Sedlib.Bounded_Buffers_Test_Access.Assert_Delete_Prefix_Behavior;
   end Bounded_Buffer_Delete_Prefix_Is_Bounded;

   procedure Bounded_Buffer_Find_First_LF_Is_One_Based
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Sedlib.Bounded_Buffers_Test_Access.Assert_Find_First_LF_Behavior;
   end Bounded_Buffer_Find_First_LF_Is_One_Based;

   procedure Convenience_Facade_Compiles_And_Transforms
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Convenience.Compilation_Result :=
        Sedlib.Convenience.Compile ("s/a/A/");
      Output   : Sedlib.Convenience.Transform_Result;
   begin
      Assert
        (Sedlib.Compilation.Succeeded (Compiled),
         "convenience compile succeeds");
      Output :=
        Sedlib.Convenience.Transform
          (Sedlib.Compilation.Compiled_Program (Compiled), "a" & ASCII.LF);
      Assert (Output.Execution.Succeeded, "convenience transform succeeds");
      Assert
        (Sedlib.Text.To_String (Output.Output) = "A" & ASCII.LF,
         "convenience transform returns changed text");
   end Convenience_Facade_Compiles_And_Transforms;

   procedure Root_Package_Exposes_Identity
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert (Sedlib.Library_Name = "sedlib", "root package identity is stable");
   end Root_Package_Exposes_Identity;

   overriding procedure Register_Tests (Test : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (Test,
         Text_Value_Assignment_Preserves_Value'Access,
         "text value assignment preserves value");
      Register_Routine
        (Test,
         UTF8_Validation_Reports_Byte_Offsets'Access,
         "UTF-8 validation reports byte offsets");
      Register_Routine
        (Test,
         UTF8_Validator_Rejects_Malformed_Bytes'Access,
         "UTF-8 validator rejects malformed bytes");
      Register_Routine
        (Test,
         Checked_Add_Succeeds_At_Exact_Limit'Access,
         "checked add succeeds at exact limit");
      Register_Routine
        (Test,
         Checked_Add_Fails_One_Beyond_Limit'Access,
         "checked add fails one beyond limit");
      Register_Routine
        (Test,
         Bounded_Buffer_Append_Respects_Capacity'Access,
         "bounded buffer append respects capacity");
      Register_Routine
        (Test,
         Bounded_Buffer_Delete_Prefix_Is_Bounded'Access,
         "bounded buffer delete prefix is bounded");
      Register_Routine
        (Test,
         Bounded_Buffer_Find_First_LF_Is_One_Based'Access,
         "bounded buffer find first LF is one based");
      Register_Routine
        (Test,
         Convenience_Facade_Compiles_And_Transforms'Access,
         "convenience facade compiles and transforms");
      Register_Routine
        (Test,
         Root_Package_Exposes_Identity'Access,
         "root package exposes identity");
   end Register_Tests;
end Sedlib_Test_Suite.Foundation;
