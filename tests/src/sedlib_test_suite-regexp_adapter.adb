with AUnit.Assertions;
with Sedlib.Regexp_Adapter_Test_Access;

package body Sedlib_Test_Suite.Regexp_Adapter is
   use AUnit.Assertions;

   overriding function Name (Test : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (Test);
   begin
      return AUnit.Format ("sedlib regexp adapter");
   end Name;

   procedure Compile_Status_Mappings_Are_Stable
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Sedlib.Regexp_Adapter_Test_Access.Assert_Compile_Status_Mappings;
   end Compile_Status_Mappings_Are_Stable;

   procedure Replacement_Validation_Status_Mappings_Are_Stable
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Sedlib.Regexp_Adapter_Test_Access
        .Assert_Replacement_Validation_Status_Mappings;
   end Replacement_Validation_Status_Mappings_Are_Stable;

   procedure Match_Status_Mappings_Are_Stable
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Sedlib.Regexp_Adapter_Test_Access.Assert_Match_Status_Mappings;
   end Match_Status_Mappings_Are_Stable;

   procedure Replacement_Status_Mappings_Are_Stable
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Sedlib.Regexp_Adapter_Test_Access.Assert_Replacement_Status_Mappings;
   end Replacement_Status_Mappings_Are_Stable;

   overriding procedure Register_Tests (Test : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (Test,
         Compile_Status_Mappings_Are_Stable'Access,
         "compile status mappings are stable");
      Register_Routine
        (Test,
         Replacement_Validation_Status_Mappings_Are_Stable'Access,
         "replacement validation status mappings are stable");
      Register_Routine
        (Test,
         Match_Status_Mappings_Are_Stable'Access,
         "match status mappings are stable");
      Register_Routine
        (Test,
         Replacement_Status_Mappings_Are_Stable'Access,
         "replacement status mappings are stable");
   end Register_Tests;
end Sedlib_Test_Suite.Regexp_Adapter;
