with Regexp;
with Sedlib.Diagnostics;
with Sedlib.Options;

private package Sedlib.Regexp_Adapter is
   use type Regexp.Compile_Status;
   use type Regexp.Match_Status;
   use type Regexp.Replace_Status;
   use type Regexp.Replacement_Validation_Status;

   type Match_Failure_Kind is
     (No_Match_Failure,
      Match_Regexp_Limit_Failure,
      Match_Execution_Failure);

   type Replacement_Failure_Kind is
     (No_Replacement_Failure,
      Replacement_Output_Limit_Failure,
      Replacement_Regexp_Limit_Failure,
      Replacement_Execution_Failure);

   function Character_Mode
     (Mode : Sedlib.Options.Text_Mode) return Regexp.Character_Mode_Type;

   function Sed_Replacement_To_Regexp
     (Source : String;
      Delimiter : Character) return String;

   --  Translate a POSIX basic regular expression into the regexp dialect.
   --
   --  sed is defined in terms of POSIX BREs, in which \( \) \{ \} introduce
   --  groups and intervals while ( ) { } + ? | are ordinary characters, and in
   --  which * ^ $ are literal outside the positions where they anchor or
   --  quantify. The regexp engine implements an extended dialect where the
   --  opposite holds. This function bridges the two, so a script written for
   --  POSIX sed behaves as its author wrote it.
   --
   --  Bracket expressions are copied through unchanged apart from escaping a
   --  literal backslash, because POSIX gives \ no special meaning inside them.
   --  The sed-specific escape \n becomes a newline, which is how a pattern
   --  matches the newline embedded in a multiline pattern space.
   --
   --  @param Source POSIX basic regular expression as written in the script.
   --  @return Equivalent pattern in the regexp engine dialect.
   function Sed_Pattern_To_Regexp (Source : String) return String;

   function Contains_Named_Capture_Reference (Source : String) return Boolean;

   function Compile_Status_Detail
     (Status : Regexp.Compile_Status) return String;

   function Compile_Diagnostic_Code
     (Status : Regexp.Compile_Status) return Sedlib.Diagnostics.Diagnostic_Code
     with Pre => Status /= Regexp.Compile_Ok;

   function Compile_Diagnostic_Domain
     (Status : Regexp.Compile_Status) return Sedlib.Diagnostics.Domain
     with Pre => Status /= Regexp.Compile_Ok;

   function Replacement_Validation_Status_Detail
     (Status : Regexp.Replacement_Validation_Status) return String;

   function Replacement_Validation_Diagnostic_Code
     (Status : Regexp.Replacement_Validation_Status)
      return Sedlib.Diagnostics.Diagnostic_Code
     with Pre => Status /= Regexp.Replacement_Ok;

   function Match_Failure
     (Status : Regexp.Match_Status) return Match_Failure_Kind
     with Post =>
       (if Status = Regexp.Match_Ok or else Status = Regexp.No_Match
        then Match_Failure'Result = No_Match_Failure
        else Match_Failure'Result /= No_Match_Failure);

   function Match_Diagnostic_Code
     (Kind : Match_Failure_Kind) return Sedlib.Diagnostics.Diagnostic_Code
     with Pre => Kind /= No_Match_Failure;

   function Match_Diagnostic_Domain
     (Kind : Match_Failure_Kind) return Sedlib.Diagnostics.Domain
     with Pre => Kind /= No_Match_Failure;

   function Match_Limit_Kind
     (Kind : Match_Failure_Kind) return Sedlib.Diagnostics.Limit_Kind
     with Pre => Kind = Match_Regexp_Limit_Failure;

   function Match_Status_Detail
     (Status : Regexp.Match_Status) return String;

   function Replacement_Failure
     (Status : Regexp.Replace_Status) return Replacement_Failure_Kind
     with Post =>
       (if Status = Regexp.Replace_Ok
          or else Status = Regexp.Replace_No_Match
        then Replacement_Failure'Result = No_Replacement_Failure
        else Replacement_Failure'Result /= No_Replacement_Failure);

   function Replacement_Diagnostic_Code
     (Kind : Replacement_Failure_Kind)
      return Sedlib.Diagnostics.Diagnostic_Code
     with Pre => Kind /= No_Replacement_Failure;

   function Replacement_Diagnostic_Domain
     (Kind : Replacement_Failure_Kind) return Sedlib.Diagnostics.Domain
     with Pre => Kind /= No_Replacement_Failure;

   function Replacement_Limit_Kind
     (Kind : Replacement_Failure_Kind) return Sedlib.Diagnostics.Limit_Kind
     with Pre =>
       Kind = Replacement_Output_Limit_Failure
       or else Kind = Replacement_Regexp_Limit_Failure;

   function Replacement_Status_Detail
     (Status : Regexp.Replace_Status) return String;
end Sedlib.Regexp_Adapter;
