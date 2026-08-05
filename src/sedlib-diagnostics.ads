with Ada.Containers.Indefinite_Vectors;
with Sedlib.Text;

package Sedlib.Diagnostics is
   type Severity is (Information, Warning, Error);
   type Domain is
     (Script_Lexing,
      Script_Parsing,
      Semantic_Validation,
      Regexp_Compilation,
      Replacement_Compilation,
      Program_Validation,
      Input_Processing,
      Command_Execution,
      Output_Processing,
      Resource_Access,
      Limit_Enforcement,
      Cancellation,
      Internal_Error);

   type Diagnostic_Code is
     (Unexpected_Character,
      Unexpected_End_Of_Script,
      Unknown_Command,
      Unsupported_Command,
      Unsupported_Extension,
      Invalid_Address,
      Too_Many_Addresses,
      Address_Not_Allowed,
      Negation_Not_Allowed,
      Invalid_Range,
      Invalid_Delimiter,
      Unterminated_Expression,
      Invalid_Expression,
      Missing_Previous_Expression,
      Unterminated_Replacement,
      Invalid_Replacement,
      Invalid_Capture_Reference,
      Invalid_Substitution_Flag,
      Conflicting_Substitution_Flags,
      Invalid_Occurrence_Number,
      Invalid_Transliteration,
      Transliteration_Length_Mismatch,
      Invalid_Label,
      Duplicate_Label,
      Undefined_Label,
      Unclosed_Command_Group,
      Unexpected_Command_Group_End,
      Invalid_Text_Command,
      Program_Not_Executable,
      Input_Read_Failed,
      Output_Write_Failed,
      Resource_Provider_Missing,
      Resource_Read_Failed,
      Resource_Write_Failed,
      Regexp_Execution_Failed,
      Pattern_Space_Limit_Exceeded,
      Hold_Space_Limit_Exceeded,
      Input_Record_Limit_Exceeded,
      Output_Limit_Exceeded,
      Pending_Output_Limit_Exceeded,
      Instruction_Limit_Exceeded,
      Branch_Limit_Exceeded,
      Regexp_Match_Limit_Exceeded,
      Allocation_Limit_Exceeded,
      Numeric_Overflow,
      Invalid_UTF_8,
      Cancelled,
      Internal_Invariant_Failure,
      Compilation_Diagnostic_Limit_Reached);

   type Source_Position is record
      Offset : Natural := 0;
      Line   : Positive := 1;
      Column : Positive := 1;
   end record
     with Dynamic_Predicate =>
       (Source_Position.Offset = Natural'Last
        or else
          (Source_Position.Line <= Source_Position.Offset + 1
           and then Source_Position.Column <= Source_Position.Offset + 1));

   type Source_Span is record
      First : Source_Position := (Offset => 0, Line => 1, Column => 1);
      Last  : Source_Position := (Offset => 0, Line => 1, Column => 1);
   end record
     with Dynamic_Predicate => Source_Span.First.Offset <= Source_Span.Last.Offset;

   No_Source_Span : constant Source_Span :=
     (First => (Offset => 0, Line => 1, Column => 1),
      Last  => (Offset => 0, Line => 1, Column => 1));

   function Span_Byte_Length (Span : Source_Span) return Natural
     with Post =>
       Span_Byte_Length'Result = Span.Last.Offset - Span.First.Offset;

   type Limit_Kind is
     (No_Limit,
      Script_Bytes,
      Command_Count,
      Group_Depth,
      Label_Count,
      Label_Length,
      Expression_Bytes,
      Replacement_Bytes,
      Text_Operand_Bytes,
      Diagnostic_Count,
      Input_Record_Bytes,
      Pattern_Space_Bytes,
      Hold_Space_Bytes,
      Pending_Append_Bytes,
      Pending_Append_Event_Count,
      Output_Bytes,
      Output_Event_Count,
      Total_Instruction_Count,
      Instructions_Per_Cycle,
      Branches_Per_Cycle,
      Input_Record_Count,
      Cycle_Count,
      Regexp_Execution);

   type Diagnostic is record
      Severity          : Diagnostics.Severity := Error;
      Domain            : Diagnostics.Domain := Internal_Error;
      Code              : Diagnostic_Code := Internal_Invariant_Failure;
      Identifier        : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Span              : Source_Span := No_Source_Span;
      Source_Name       : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Instruction_Index : Natural := 0;
      Input_Line        : Natural := 0;
      Related_Value     : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Detail            : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Limit             : Limit_Kind := No_Limit;
      Actual            : Natural := 0;
      Allowed           : Natural := 0;
   end record;

   package Diagnostic_Vectors is new Ada.Containers.Indefinite_Vectors
     (Index_Type   => Positive,
      Element_Type => Diagnostic);

   type Diagnostic_List is private;

   Empty_List : constant Diagnostic_List;

   function Identifier (Code : Diagnostic_Code) return String;
   function Make
     (Code       : Diagnostic_Code;
      Severity   : Diagnostics.Severity;
      Domain     : Diagnostics.Domain;
      Span       : Source_Span := No_Source_Span;
      Detail     : String := "";
      Limit      : Limit_Kind := No_Limit;
      Actual     : Natural := 0;
      Allowed    : Natural := 0)
      return Diagnostic;

   procedure Append (List : in out Diagnostic_List; Item : Diagnostic);
   procedure Sort_By_Source (List : in out Diagnostic_List);
   function Length (List : Diagnostic_List) return Natural;
   function Element (List : Diagnostic_List; Index : Positive) return Diagnostic;
   function Has_Errors (List : Diagnostic_List) return Boolean;
   function Error_Count (List : Diagnostic_List) return Natural;
   function Warning_Count (List : Diagnostic_List) return Natural;

private
   type Diagnostic_List is record
      Items : Diagnostic_Vectors.Vector;
   end record;

   Empty_List : constant Diagnostic_List :=
     (Items => Diagnostic_Vectors.Empty_Vector);

end Sedlib.Diagnostics;
