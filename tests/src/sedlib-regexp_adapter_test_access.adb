with AUnit.Assertions;
with Regexp;
with Sedlib.Diagnostics;
with Sedlib.Regexp_Adapter;

package body Sedlib.Regexp_Adapter_Test_Access is
   use AUnit.Assertions;
   use type Regexp.Compile_Status;
   use type Regexp.Match_Status;
   use type Regexp.Replace_Status;
   use type Regexp.Replacement_Validation_Status;
   use type Sedlib.Diagnostics.Diagnostic_Code;
   use type Sedlib.Diagnostics.Domain;
   use type Sedlib.Diagnostics.Limit_Kind;
   use type Sedlib.Regexp_Adapter.Match_Failure_Kind;
   use type Sedlib.Regexp_Adapter.Replacement_Failure_Kind;

   procedure Assert_Compile_Status_Mappings is
   begin
      Assert
        (Sedlib.Regexp_Adapter.Compile_Status_Detail
           (Regexp.Invalid_Escape) = "compile-invalid-escape",
         "invalid escape compile status has stable detail");
      Assert
        (Sedlib.Regexp_Adapter.Compile_Diagnostic_Code
           (Regexp.Invalid_Escape) =
         Sedlib.Diagnostics.Invalid_Expression,
         "invalid escape compile status maps to invalid expression");
      Assert
        (Sedlib.Regexp_Adapter.Compile_Diagnostic_Domain
           (Regexp.Invalid_Escape) =
         Sedlib.Diagnostics.Regexp_Compilation,
         "invalid escape compile status maps to regexp compilation domain");

      Assert
        (Sedlib.Regexp_Adapter.Compile_Status_Detail
           (Regexp.Too_Many_States) = "compile-too-many-states",
         "too many states compile status has stable detail");
      Assert
        (Sedlib.Regexp_Adapter.Compile_Diagnostic_Code
           (Regexp.Too_Many_States) =
         Sedlib.Diagnostics.Allocation_Limit_Exceeded,
         "too many states compile status maps to allocation limit");
      Assert
        (Sedlib.Regexp_Adapter.Compile_Diagnostic_Domain
           (Regexp.Too_Many_States) =
         Sedlib.Diagnostics.Limit_Enforcement,
         "too many states compile status maps to limit domain");

      Assert
        (Sedlib.Regexp_Adapter.Compile_Status_Detail
           (Regexp.Unsupported_Syntax) = "compile-unsupported-syntax",
         "unsupported syntax compile status has stable detail");
      Assert
        (Sedlib.Regexp_Adapter.Compile_Diagnostic_Code
           (Regexp.Unsupported_Syntax) =
         Sedlib.Diagnostics.Invalid_Expression,
         "unsupported syntax compile status maps to invalid expression");
   end Assert_Compile_Status_Mappings;

   procedure Assert_Replacement_Validation_Status_Mappings is
   begin
      Assert
        (Sedlib.Regexp_Adapter.Replacement_Validation_Status_Detail
           (Regexp.Replacement_Ok) =
         "replacement-ok",
         "successful replacement validation status has stable detail");

      Assert
        (Sedlib.Regexp_Adapter.Replacement_Validation_Status_Detail
           (Regexp.Replacement_Invalid_Regexp) =
         "replacement-invalid-regexp",
         "invalid regexp replacement status has stable detail");
      Assert
        (Sedlib.Regexp_Adapter.Replacement_Validation_Diagnostic_Code
           (Regexp.Replacement_Invalid_Regexp) =
         Sedlib.Diagnostics.Invalid_Replacement,
         "invalid regexp replacement status maps to invalid replacement");

      Assert
        (Sedlib.Regexp_Adapter.Replacement_Validation_Status_Detail
           (Regexp.Replacement_Invalid_Escape) =
         "replacement-invalid-escape",
         "invalid escape replacement status has stable detail");
      Assert
        (Sedlib.Regexp_Adapter.Replacement_Validation_Diagnostic_Code
           (Regexp.Replacement_Invalid_Escape) =
         Sedlib.Diagnostics.Invalid_Replacement,
         "invalid escape replacement status maps to invalid replacement");

      Assert
        (Sedlib.Regexp_Adapter.Replacement_Validation_Status_Detail
           (Regexp.Replacement_Unknown_Capture) =
         "replacement-unknown-capture",
         "unknown capture replacement status has stable detail");
      Assert
        (Sedlib.Regexp_Adapter.Replacement_Validation_Diagnostic_Code
           (Regexp.Replacement_Unknown_Capture) =
         Sedlib.Diagnostics.Invalid_Capture_Reference,
         "unknown capture replacement status maps to capture reference");

      Assert
        (Sedlib.Regexp_Adapter.Replacement_Validation_Status_Detail
           (Regexp.Replacement_Unterminated_Name) =
         "replacement-unterminated-name",
         "unterminated name replacement status has stable detail");
      Assert
        (Sedlib.Regexp_Adapter.Replacement_Validation_Diagnostic_Code
           (Regexp.Replacement_Unterminated_Name) =
         Sedlib.Diagnostics.Invalid_Replacement,
         "unterminated name replacement status maps to invalid replacement");

      Assert
        (Sedlib.Regexp_Adapter.Replacement_Validation_Status_Detail
           (Regexp.Replacement_Unterminated_Case_Conversion) =
         "replacement-unterminated-case-conversion",
         "unterminated case-conversion replacement status has stable detail");
      Assert
        (Sedlib.Regexp_Adapter.Replacement_Validation_Diagnostic_Code
           (Regexp.Replacement_Unterminated_Case_Conversion) =
         Sedlib.Diagnostics.Invalid_Replacement,
         "unterminated case-conversion replacement status maps to invalid replacement");
   end Assert_Replacement_Validation_Status_Mappings;

   procedure Assert_Match_Status_Mappings is
      Limit_Failure : constant Sedlib.Regexp_Adapter.Match_Failure_Kind :=
        Sedlib.Regexp_Adapter.Match_Failure (Regexp.Match_Limit_Exceeded);
      Invalid_Failure : constant Sedlib.Regexp_Adapter.Match_Failure_Kind :=
        Sedlib.Regexp_Adapter.Match_Failure (Regexp.Invalid_Regexp);
   begin
      Assert
        (Sedlib.Regexp_Adapter.Match_Failure (Regexp.Match_Ok) =
         Sedlib.Regexp_Adapter.No_Match_Failure,
         "successful match status is not a failure");
      Assert
        (Sedlib.Regexp_Adapter.Match_Failure (Regexp.No_Match) =
         Sedlib.Regexp_Adapter.No_Match_Failure,
         "no-match status is not a failure");

      Assert
        (Limit_Failure =
         Sedlib.Regexp_Adapter.Match_Regexp_Limit_Failure,
         "match limit status maps to limit failure");
      Assert
        (Sedlib.Regexp_Adapter.Match_Diagnostic_Code (Limit_Failure) =
         Sedlib.Diagnostics.Regexp_Match_Limit_Exceeded,
         "match limit failure maps to regexp match limit diagnostic");
      Assert
        (Sedlib.Regexp_Adapter.Match_Diagnostic_Domain (Limit_Failure) =
         Sedlib.Diagnostics.Limit_Enforcement,
         "match limit failure maps to limit domain");
      Assert
        (Sedlib.Regexp_Adapter.Match_Limit_Kind (Limit_Failure) =
         Sedlib.Diagnostics.Regexp_Execution,
         "match limit failure reports regexp execution limit kind");
      Assert
        (Sedlib.Regexp_Adapter.Match_Status_Detail
           (Regexp.Match_Limit_Exceeded) = "match-limit-exceeded",
         "match limit status has stable detail");

      Assert
        (Invalid_Failure =
         Sedlib.Regexp_Adapter.Match_Execution_Failure,
         "invalid regexp match status maps to execution failure");
      Assert
        (Sedlib.Regexp_Adapter.Match_Diagnostic_Code (Invalid_Failure) =
         Sedlib.Diagnostics.Regexp_Execution_Failed,
         "invalid regexp match failure maps to execution diagnostic");
      Assert
        (Sedlib.Regexp_Adapter.Match_Diagnostic_Domain (Invalid_Failure) =
         Sedlib.Diagnostics.Command_Execution,
         "invalid regexp match failure maps to command execution domain");
   end Assert_Match_Status_Mappings;

   procedure Assert_Replacement_Status_Mappings is
      Output_Failure : constant Sedlib.Regexp_Adapter.Replacement_Failure_Kind :=
        Sedlib.Regexp_Adapter.Replacement_Failure
          (Regexp.Replace_Output_Too_Small);
      Limit_Failure : constant Sedlib.Regexp_Adapter.Replacement_Failure_Kind :=
        Sedlib.Regexp_Adapter.Replacement_Failure
          (Regexp.Replace_Limit_Exceeded);
      Invalid_Failure : constant Sedlib.Regexp_Adapter.Replacement_Failure_Kind :=
        Sedlib.Regexp_Adapter.Replacement_Failure
          (Regexp.Replace_Invalid_Regexp);
   begin
      Assert
        (Sedlib.Regexp_Adapter.Replacement_Failure (Regexp.Replace_Ok) =
         Sedlib.Regexp_Adapter.No_Replacement_Failure,
         "successful replacement status is not a failure");
      Assert
        (Sedlib.Regexp_Adapter.Replacement_Failure (Regexp.Replace_No_Match) =
         Sedlib.Regexp_Adapter.No_Replacement_Failure,
         "no-match replacement status is not a failure");

      Assert
        (Output_Failure =
         Sedlib.Regexp_Adapter.Replacement_Output_Limit_Failure,
         "replacement output-too-small status maps to output limit failure");
      Assert
        (Sedlib.Regexp_Adapter.Replacement_Diagnostic_Code (Output_Failure) =
         Sedlib.Diagnostics.Pattern_Space_Limit_Exceeded,
         "replacement output limit maps to pattern-space diagnostic");
      Assert
        (Sedlib.Regexp_Adapter.Replacement_Diagnostic_Domain (Output_Failure) =
         Sedlib.Diagnostics.Limit_Enforcement,
         "replacement output limit maps to limit domain");
      Assert
        (Sedlib.Regexp_Adapter.Replacement_Limit_Kind (Output_Failure) =
         Sedlib.Diagnostics.Pattern_Space_Bytes,
         "replacement output limit reports pattern-space bytes");
      Assert
        (Sedlib.Regexp_Adapter.Replacement_Status_Detail
           (Regexp.Replace_Output_Too_Small) =
         "replace-output-too-small",
         "replacement output-too-small status has stable detail");

      Assert
        (Limit_Failure =
         Sedlib.Regexp_Adapter.Replacement_Regexp_Limit_Failure,
         "replacement match limit status maps to regexp limit failure");
      Assert
        (Sedlib.Regexp_Adapter.Replacement_Diagnostic_Code (Limit_Failure) =
         Sedlib.Diagnostics.Regexp_Match_Limit_Exceeded,
         "replacement match limit maps to regexp match limit diagnostic");
      Assert
        (Sedlib.Regexp_Adapter.Replacement_Limit_Kind (Limit_Failure) =
         Sedlib.Diagnostics.Regexp_Execution,
         "replacement match limit reports regexp execution limit");

      Assert
        (Invalid_Failure =
         Sedlib.Regexp_Adapter.Replacement_Execution_Failure,
         "invalid regexp replacement status maps to execution failure");
      Assert
        (Sedlib.Regexp_Adapter.Replacement_Diagnostic_Code (Invalid_Failure) =
         Sedlib.Diagnostics.Regexp_Execution_Failed,
         "invalid regexp replacement maps to execution diagnostic");
      Assert
        (Sedlib.Regexp_Adapter.Replacement_Diagnostic_Domain
           (Invalid_Failure) =
         Sedlib.Diagnostics.Command_Execution,
         "invalid regexp replacement maps to command execution domain");
   end Assert_Replacement_Status_Mappings;
end Sedlib.Regexp_Adapter_Test_Access;
