with AUnit.Assertions;
with Sedlib.Compilation;
with Sedlib.Diagnostics;
with Sedlib.Lexer_Test_Access;
with Sedlib.Options;
with Sedlib.Text;

package body Sedlib_Test_Suite.Diagnostics is
   use AUnit.Assertions;
   use type Sedlib.Diagnostics.Diagnostic_Code;
   use type Sedlib.Diagnostics.Domain;
   use type Sedlib.Diagnostics.Limit_Kind;
   use type Sedlib.Text.Text_Value;

   overriding function Name (Test : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (Test);
   begin
      return AUnit.Format ("sedlib diagnostics");
   end Name;

   procedure Compilation_Diagnostic_Limit_Appends_Terminal_Diagnostic
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Options);
      Compiled : Sedlib.Compilation.Compilation_Result;
      Diags    : Sedlib.Diagnostics.Diagnostic_List;
   begin
      Limits.Diagnostic_Count := 1;
      Sedlib.Options.Set_Limits (Options, Limits);
      Compiled := Sedlib.Compilation.Compile ("?;?", Options);
      Diags := Sedlib.Compilation.Diagnostics (Compiled);
      Assert (not Sedlib.Compilation.Succeeded (Compiled), "compile fails");
      Assert
        (Sedlib.Diagnostics.Element
           (Diags, Sedlib.Diagnostics.Length (Diags)).Code =
             Sedlib.Diagnostics.Compilation_Diagnostic_Limit_Reached,
         "diagnostic limit appends terminal diagnostic");
   end Compilation_Diagnostic_Limit_Appends_Terminal_Diagnostic;

   procedure Diagnostic_Identifier_Is_Stable
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Assert
        (Sedlib.Diagnostics.Identifier
           (Sedlib.Diagnostics.Unknown_Command) =
         "sedlib.unknown-command",
         "diagnostic identifiers are stable kebab-case strings");
   end Diagnostic_Identifier_Is_Stable;

   procedure Diagnostic_Make_Fills_Structured_Fields
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Span : constant Sedlib.Diagnostics.Source_Span :=
        (First => (Offset => 2, Line => 1, Column => 3),
         Last  => (Offset => 4, Line => 1, Column => 5));
      Diag : constant Sedlib.Diagnostics.Diagnostic :=
        Sedlib.Diagnostics.Make
          (Sedlib.Diagnostics.Output_Limit_Exceeded,
           Sedlib.Diagnostics.Error,
           Sedlib.Diagnostics.Limit_Enforcement,
           Span    => Span,
           Detail  => "output limit",
           Limit   => Sedlib.Diagnostics.Output_Bytes,
           Actual  => 11,
           Allowed => 10);
   begin
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text ("sedlib.output-limit-exceeded"),
         "make stores stable identifier");
      Assert (Diag.Span.First.Offset = 2, "make stores span");
      Assert
        (Diag.Detail = Sedlib.Text.To_Text ("output limit"),
         "make stores detail");
      Assert
        (Diag.Limit = Sedlib.Diagnostics.Output_Bytes,
         "make stores limit kind");
      Assert (Diag.Actual = 11, "make stores actual count");
      Assert (Diag.Allowed = 10, "make stores allowed count");
   end Diagnostic_Make_Fills_Structured_Fields;

   procedure Source_Position_Tracks_Multiline_Byte_Columns
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Sedlib.Lexer_Test_Access.Assert_Position_At_Multiline_Bytes;
   end Source_Position_Tracks_Multiline_Byte_Columns;

   procedure Source_Span_Length_Is_Half_Open
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Sedlib.Lexer_Test_Access.Assert_Span_At_Is_Half_Open;
   end Source_Span_Length_Is_Half_Open;

   procedure Source_Position_Sentinel_Clamps_To_End
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
   begin
      Sedlib.Lexer_Test_Access.Assert_Sentinel_Position_Clamps_To_End;
   end Source_Position_Sentinel_Clamps_To_End;

   procedure Diagnostic_List_Counts_Severities
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Diags : Sedlib.Diagnostics.Diagnostic_List :=
        Sedlib.Diagnostics.Empty_List;
   begin
      Assert
        (not Sedlib.Diagnostics.Has_Errors (Diags),
         "empty diagnostics have no errors");
      Sedlib.Diagnostics.Append
        (Diags,
         Sedlib.Diagnostics.Make
           (Sedlib.Diagnostics.Cancelled,
            Sedlib.Diagnostics.Information,
            Sedlib.Diagnostics.Cancellation));
      Sedlib.Diagnostics.Append
        (Diags,
         Sedlib.Diagnostics.Make
           (Sedlib.Diagnostics.Unsupported_Extension,
            Sedlib.Diagnostics.Warning,
            Sedlib.Diagnostics.Semantic_Validation));
      Sedlib.Diagnostics.Append
        (Diags,
         Sedlib.Diagnostics.Make
           (Sedlib.Diagnostics.Unknown_Command,
            Sedlib.Diagnostics.Error,
            Sedlib.Diagnostics.Script_Parsing));
      Assert
        (Sedlib.Diagnostics.Length (Diags) = 3,
         "diagnostic list records appended diagnostics");
      Assert
        (Sedlib.Diagnostics.Has_Errors (Diags),
         "diagnostic list detects errors");
      Assert
        (Sedlib.Diagnostics.Error_Count (Diags) = 1,
         "diagnostic list counts errors");
      Assert
        (Sedlib.Diagnostics.Warning_Count (Diags) = 1,
         "diagnostic list counts warnings");
   end Diagnostic_List_Counts_Severities;

   procedure Unknown_Command_Diagnostic_Has_Source_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p" & ASCII.LF & "?");
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Assert (not Sedlib.Compilation.Succeeded (Compiled), "compile fails");
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Unknown_Command,
         "diagnostic code is unknown command");
      Assert (Diag.Span.First.Offset = 2, "span offset points to command byte");
      Assert (Diag.Span.First.Line = 2, "span line is one-based");
      Assert (Diag.Span.First.Column = 1, "span column is byte-based one");
      Assert (Diag.Span.Last.Offset = 3, "span is half-open");
   end Unknown_Command_Diagnostic_Has_Source_Span;

   procedure Comment_Address_Diagnostic_Has_Command_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("1# comment" & ASCII.LF & "p");
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Assert (not Sedlib.Compilation.Succeeded (Compiled), "compile fails");
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Address_Not_Allowed,
         "addressed comment reports address-not-allowed");
      Assert (Diag.Span.First.Offset = 1, "comment span starts at command");
      Assert (Diag.Span.Last.Offset = 2, "comment span is half-open");
   end Comment_Address_Diagnostic_Has_Command_Span;

   procedure Comment_Negation_Diagnostic_Has_Command_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("!# comment" & ASCII.LF & "p");
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Assert (not Sedlib.Compilation.Succeeded (Compiled), "compile fails");
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Negation_Not_Allowed,
         "negated comment reports negation-not-allowed");
      Assert (Diag.Span.First.Offset = 1, "comment span starts at command");
      Assert (Diag.Span.Last.Offset = 2, "comment span is half-open");
   end Comment_Negation_Diagnostic_Has_Command_Span;

   procedure Label_Negation_Diagnostic_Has_Command_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("!:label" & ASCII.LF & "p");
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Assert (not Sedlib.Compilation.Succeeded (Compiled), "compile fails");
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Negation_Not_Allowed,
         "negated label reports negation-not-allowed");
      Assert (Diag.Span.First.Offset = 1, "label span starts at command");
      Assert (Diag.Span.Last.Offset = 2, "label span is half-open");
   end Label_Negation_Diagnostic_Has_Command_Span;

   procedure Group_End_Negation_Diagnostic_Has_Command_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("{p;!}");
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Assert (not Sedlib.Compilation.Succeeded (Compiled), "compile fails");
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Negation_Not_Allowed,
         "negated group end reports negation-not-allowed");
      Assert (Diag.Span.First.Offset = 4, "group end span starts at command");
      Assert (Diag.Span.Last.Offset = 5, "group end span is half-open");
   end Group_End_Negation_Diagnostic_Has_Command_Span;

   procedure Semicolon_After_Negation_Diagnostic_Has_Separator_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("!;p");
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Assert (not Sedlib.Compilation.Succeeded (Compiled), "compile fails");
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Unexpected_End_Of_Script,
         "semicolon after negation reports missing command");
      Assert (Diag.Span.First.Offset = 1, "separator span starts at semicolon");
      Assert (Diag.Span.Last.Offset = 2, "separator span is half-open");
   end Semicolon_After_Negation_Diagnostic_Has_Separator_Span;

   procedure Newline_After_Negation_Diagnostic_Has_Separator_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("!" & ASCII.LF & "p");
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Assert (not Sedlib.Compilation.Succeeded (Compiled), "compile fails");
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Unexpected_End_Of_Script,
         "newline after negation reports missing command");
      Assert (Diag.Span.First.Offset = 1, "separator span starts at newline");
      Assert (Diag.Span.Last.Offset = 2, "separator span is half-open");
   end Newline_After_Negation_Diagnostic_Has_Separator_Span;

   procedure Undefined_Label_Diagnostic_Uses_Reference_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("b missing");
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Assert (not Sedlib.Compilation.Succeeded (Compiled), "compile fails");
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Undefined_Label,
         "diagnostic code is undefined label");
      Assert (Diag.Span.First.Offset = 2, "span starts at label operand");
      Assert (Diag.Span.Last.Offset = 9, "span covers the label operand");
   end Undefined_Label_Diagnostic_Uses_Reference_Span;

   procedure Compilation_Diagnostics_Are_Sorted_By_Source
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("b later" & ASCII.LF & "?");
      Diags : constant Sedlib.Diagnostics.Diagnostic_List :=
        Sedlib.Compilation.Diagnostics (Compiled);
   begin
      Assert (not Sedlib.Compilation.Succeeded (Compiled), "compile fails");
      Assert
        (Sedlib.Diagnostics.Length (Diags) >= 2,
         "compile reports both syntax and semantic diagnostics");
      Assert
        (Sedlib.Diagnostics.Element (Diags, 1).Code =
           Sedlib.Diagnostics.Undefined_Label,
         "earlier branch reference diagnostic sorts first");
      Assert
        (Sedlib.Diagnostics.Element (Diags, 2).Code =
           Sedlib.Diagnostics.Unknown_Command,
         "later unknown command diagnostic sorts second");
   end Compilation_Diagnostics_Are_Sorted_By_Source;

   procedure Substitution_Expression_Limit_Diagnostic_Has_Operand_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Options);
      Compiled : Sedlib.Compilation.Compilation_Result;
      Diags : Sedlib.Diagnostics.Diagnostic_List;
      Diag : Sedlib.Diagnostics.Diagnostic;
      Found : Boolean := False;
   begin
      Limits.Expression_Bytes := 1;
      Sedlib.Options.Set_Limits (Options, Limits);
      Compiled := Sedlib.Compilation.Compile ("s/ab/A/", Options);
      Diags := Sedlib.Compilation.Diagnostics (Compiled);
      for Index in 1 .. Sedlib.Diagnostics.Length (Diags) loop
         Diag := Sedlib.Diagnostics.Element (Diags, Index);
         if Diag.Code = Sedlib.Diagnostics.Allocation_Limit_Exceeded
           and then Diag.Limit = Sedlib.Diagnostics.Expression_Bytes
           and then Diag.Span.First.Offset /= 0
         then
            Found := True;
            exit;
         end if;
      end loop;

      Assert (Found, "substitution expression limit diagnostic is present");
      Assert (Diag.Span.First.Offset = 2, "expression span starts after delimiter");
      Assert (Diag.Span.Last.Offset = 4, "expression span covers expression body");
   end Substitution_Expression_Limit_Diagnostic_Has_Operand_Span;

   procedure Invalid_Substitution_Flag_Diagnostic_Has_Flag_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("s/a/A/z");
      Diags : constant Sedlib.Diagnostics.Diagnostic_List :=
        Sedlib.Compilation.Diagnostics (Compiled);
      Diag : Sedlib.Diagnostics.Diagnostic;
      Found : Boolean := False;
   begin
      for Index in 1 .. Sedlib.Diagnostics.Length (Diags) loop
         Diag := Sedlib.Diagnostics.Element (Diags, Index);
         if Diag.Code = Sedlib.Diagnostics.Invalid_Substitution_Flag then
            Found := True;
            exit;
         end if;
      end loop;

      Assert (Found, "invalid substitution flag diagnostic is reported");
      Assert (Diag.Span.First.Offset = 6, "flag span starts at offending flag");
      Assert (Diag.Span.Last.Offset = 7, "flag span is half-open");
   end Invalid_Substitution_Flag_Diagnostic_Has_Flag_Span;

   --  A backslash before an ordinary character in a replacement stands for
   --  that character. POSIX leaves the case undefined, but every sed in
   --  practice takes it literally, and real scripts rely on it: mac-mf.sed
   --  from the GNU sed suite writes \. to put a full stop in the output.
   --  Rejecting it as a bad escape would refuse scripts that work everywhere
   --  else, so no diagnostic is raised here.
   --
   --  The escapes the replacement engine does define -- capture references,
   --  named references, case conversion -- keep their meaning, and the
   --  malformed forms of those are what the surrounding tests report on.
   procedure Ordinary_Replacement_Escape_Is_Literal
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("s/a/\./");
      Diags : constant Sedlib.Diagnostics.Diagnostic_List :=
        Sedlib.Compilation.Diagnostics (Compiled);
      Diag : Sedlib.Diagnostics.Diagnostic;
      Found : Boolean := False;
   begin
      for Index in 1 .. Sedlib.Diagnostics.Length (Diags) loop
         Diag := Sedlib.Diagnostics.Element (Diags, Index);
         if Diag.Code = Sedlib.Diagnostics.Invalid_Replacement then
            Found := True;
            exit;
         end if;
      end loop;

      Assert
        (not Found,
         "escaped ordinary character is not an invalid replacement");
      Assert
        (Sedlib.Compilation.Succeeded (Compiled),
         "a script escaping an ordinary character compiles");
   end Ordinary_Replacement_Escape_Is_Literal;

   procedure Invalid_Replacement_Capture_Diagnostic_Has_Reference_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("s/(a)/\2/");
      Diags : constant Sedlib.Diagnostics.Diagnostic_List :=
        Sedlib.Compilation.Diagnostics (Compiled);
      Diag : Sedlib.Diagnostics.Diagnostic;
      Found : Boolean := False;
   begin
      for Index in 1 .. Sedlib.Diagnostics.Length (Diags) loop
         Diag := Sedlib.Diagnostics.Element (Diags, Index);
         if Diag.Code = Sedlib.Diagnostics.Invalid_Capture_Reference then
            Found := True;
            exit;
         end if;
      end loop;

      Assert
        (Found,
         "invalid numbered replacement capture reference is reported");
      Assert (Diag.Span.First.Offset = 6, "span starts at capture reference");
      Assert (Diag.Span.Last.Offset = 7, "capture reference span is half-open");
   end Invalid_Replacement_Capture_Diagnostic_Has_Reference_Span;

   procedure Invalid_Replacement_Name_Diagnostic_Has_Stable_Detail
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Diag : Sedlib.Diagnostics.Diagnostic;
      Found : Boolean := False;
   begin
      Sedlib.Options.Set_Mode (Options, Sedlib.Options.Extended_Mode);
      Compiled := Sedlib.Compilation.Compile ("s/(?<x>a)/\k</", Options);

      for Index in 1 .. Sedlib.Diagnostics.Length
        (Sedlib.Compilation.Diagnostics (Compiled))
      loop
         Diag := Sedlib.Diagnostics.Element
           (Sedlib.Compilation.Diagnostics (Compiled), Index);
         if Diag.Code = Sedlib.Diagnostics.Invalid_Replacement then
            Found := True;
            exit;
         end if;
      end loop;

      Assert (Found, "unterminated named capture replacement is reported");
      Assert
        (Sedlib.Text.To_String (Diag.Detail) =
           "replacement-unterminated-name",
         "unterminated named capture replacement uses stable detail");
      Assert (Diag.Span.First.Offset = 10, "span starts at named reference");
   end Invalid_Replacement_Name_Diagnostic_Has_Stable_Detail;

   procedure Invalid_Replacement_Malformed_Name_Escape_Has_Stable_Detail
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("s/a/\kX/");
      Diag : Sedlib.Diagnostics.Diagnostic;
      Found : Boolean := False;
   begin
      for Index in 1 .. Sedlib.Diagnostics.Length
        (Sedlib.Compilation.Diagnostics (Compiled))
      loop
         Diag := Sedlib.Diagnostics.Element
           (Sedlib.Compilation.Diagnostics (Compiled), Index);
         if Diag.Code = Sedlib.Diagnostics.Invalid_Replacement then
            Found := True;
            exit;
         end if;
      end loop;

      Assert (Found, "malformed named capture escape is reported");
      Assert
        (Sedlib.Text.To_String (Diag.Detail) =
           "replacement-invalid-escape",
         "malformed named capture escape uses stable detail");
      Assert (Diag.Span.First.Offset = 4, "span starts at malformed escape");
      Assert (Diag.Span.Last.Offset = 5, "malformed escape span is half-open");
   end Invalid_Replacement_Malformed_Name_Escape_Has_Stable_Detail;

   procedure Invalid_Replacement_Unknown_Named_Capture_Has_Stable_Detail
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Diag : Sedlib.Diagnostics.Diagnostic;
      Found : Boolean := False;
   begin
      Sedlib.Options.Set_Mode (Options, Sedlib.Options.Extended_Mode);
      Compiled :=
        Sedlib.Compilation.Compile
          ("s/(?<x>a)/\k<missing>/", Options);

      for Index in 1 .. Sedlib.Diagnostics.Length
        (Sedlib.Compilation.Diagnostics (Compiled))
      loop
         Diag := Sedlib.Diagnostics.Element
           (Sedlib.Compilation.Diagnostics (Compiled), Index);
         if Diag.Code = Sedlib.Diagnostics.Invalid_Capture_Reference then
            Found := True;
            exit;
         end if;
      end loop;

      Assert (Found, "unknown named capture replacement is reported");
      Assert
        (Sedlib.Text.To_String (Diag.Detail) =
           "replacement-unknown-capture",
         "unknown named capture replacement uses stable detail");
      Assert (Diag.Span.First.Offset = 10, "span starts at named reference");
   end Invalid_Replacement_Unknown_Named_Capture_Has_Stable_Detail;

   procedure Invalid_Replacement_Empty_Named_Capture_Has_Stable_Detail
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Diag : Sedlib.Diagnostics.Diagnostic;
      Found : Boolean := False;
   begin
      Sedlib.Options.Set_Mode (Options, Sedlib.Options.Extended_Mode);
      Compiled :=
        Sedlib.Compilation.Compile ("s/(?<x>a)/\k<>/", Options);

      for Index in 1 .. Sedlib.Diagnostics.Length
        (Sedlib.Compilation.Diagnostics (Compiled))
      loop
         Diag := Sedlib.Diagnostics.Element
           (Sedlib.Compilation.Diagnostics (Compiled), Index);
         if Diag.Code = Sedlib.Diagnostics.Invalid_Capture_Reference then
            Found := True;
            exit;
         end if;
      end loop;

      Assert (Found, "empty named capture replacement is reported");
      Assert
        (Sedlib.Text.To_String (Diag.Detail) =
           "replacement-unknown-capture",
         "empty named capture replacement uses stable detail");
      Assert (Diag.Span.First.Offset = 10, "span starts at empty named reference");
   end Invalid_Replacement_Empty_Named_Capture_Has_Stable_Detail;

   procedure Invalid_Replacement_Case_Conversion_Has_Stable_Detail
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("s/a/\Ufoo/");
      Diag : Sedlib.Diagnostics.Diagnostic;
      Found : Boolean := False;
   begin
      for Index in 1 .. Sedlib.Diagnostics.Length
        (Sedlib.Compilation.Diagnostics (Compiled))
      loop
         Diag := Sedlib.Diagnostics.Element
           (Sedlib.Compilation.Diagnostics (Compiled), Index);
         if Diag.Code = Sedlib.Diagnostics.Invalid_Replacement then
            Found := True;
            exit;
         end if;
      end loop;

      Assert (Found, "unterminated case conversion replacement is reported");
      Assert
        (Sedlib.Text.To_String (Diag.Detail) =
           "replacement-unterminated-case-conversion",
         "unterminated case conversion replacement uses stable detail");
      Assert
        (Diag.Span.First.Offset = 8,
         "span points to the unterminated case-conversion operand");
   end Invalid_Replacement_Case_Conversion_Has_Stable_Detail;

   procedure Regexp_Address_Error_Maps_To_Regexp_Diagnostic
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("/\q/p");
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Assert (not Sedlib.Compilation.Succeeded (Compiled), "compile fails");
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Invalid_Expression,
         "invalid regexp address maps to invalid-expression");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Regexp_Compilation,
         "invalid regexp address uses regexp compilation domain");
      Assert
        (Diag.Identifier = Sedlib.Text.To_Text ("sedlib.invalid-expression"),
         "invalid regexp address keeps stable sedlib identifier");
      Assert (Diag.Span.First.Offset = 1, "regexp span starts after delimiter");
      Assert (Diag.Span.Last.Offset = 3, "regexp span covers expression body");
      Assert
        (Sedlib.Text.To_String (Diag.Detail)'Length > 0,
         "regexp status is preserved as technical detail");
   end Regexp_Address_Error_Maps_To_Regexp_Diagnostic;

   procedure Substitution_Expression_Error_Maps_To_Regexp_Diagnostic
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      --  A reversed range rather than an unterminated bracket expression:
      --  brackets swallow the delimiter, so `s/[x/A/` has no closing
      --  delimiter at all and is reported as an unterminated command, which
      --  is what the reference implementation calls it too.
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("s/[z-a]/A/");
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Assert (not Sedlib.Compilation.Succeeded (Compiled), "compile fails");
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Invalid_Expression,
         "invalid substitution regexp maps to invalid-expression");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Regexp_Compilation,
         "invalid substitution regexp uses regexp compilation domain");
      Assert
        (Diag.Identifier = Sedlib.Text.To_Text ("sedlib.invalid-expression"),
         "invalid substitution regexp keeps stable sedlib identifier");
      Assert
        (Diag.Span.First.Offset = 2,
         "substitution regexp span starts after delimiter");
      Assert
        (Diag.Span.Last.Offset = 7,
         "substitution regexp span covers expression body");
      Assert
        (Sedlib.Text.To_String (Diag.Detail)'Length > 0,
         "regexp compile status is preserved as technical detail");
   end Substitution_Expression_Error_Maps_To_Regexp_Diagnostic;

   procedure Duplicate_Named_Capture_Maps_To_Regexp_Diagnostic
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Options.Set_Mode (Options, Sedlib.Options.Extended_Mode);
      Compiled :=
        Sedlib.Compilation.Compile
          ("s/(?<x>a)(?<x>b)/X/", Options);
      Assert (not Sedlib.Compilation.Succeeded (Compiled), "compile fails");
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Invalid_Expression,
         "duplicate named capture maps to invalid-expression");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Regexp_Compilation,
         "duplicate named capture uses regexp compilation domain");
      Assert
        (Diag.Span.First.Offset = 2,
         "duplicate named capture span starts at regexp operand");
      Assert
        (Diag.Span.Last.Offset = 16,
         "duplicate named capture span covers regexp operand");
      Assert
        (Sedlib.Text.To_String (Diag.Detail)'Length > 0,
         "regexp named-capture status is preserved as technical detail");
   end Duplicate_Named_Capture_Maps_To_Regexp_Diagnostic;

   procedure Regexp_Pattern_Too_Long_Maps_To_Limit_Diagnostic
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);

      --  Reaching the engine's own length refusal takes a little care, since
      --  sedlib checks the source expression against Expression_Bytes first
      --  and the engine is given the same figure. What gets through is a
      --  basic-dialect expression that grows in translation: each + becomes
      --  \+, so a pattern comfortably inside the limit doubles and overruns
      --  it once translated. That is the case the mapping exists for.
      function Options return Sedlib.Options.Compile_Options is
         Result : Sedlib.Options.Compile_Options :=
           Sedlib.Options.Default_Compile_Options;
         Limits : Sedlib.Options.Compile_Limits :=
           Sedlib.Options.Limits (Result);
      begin
         Limits.Expression_Bytes := 256;
         Sedlib.Options.Set_Limits (Result, Limits);
         Sedlib.Options.Set_Regexp_Dialect
           (Result, Sedlib.Options.Basic_Dialect);
         return Result;
      end Options;

      Pattern : constant String (1 .. 200) := (others => '+');
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("/" & Pattern & "/p", Options);
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Assert (not Sedlib.Compilation.Succeeded (Compiled), "compile fails");
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Allocation_Limit_Exceeded,
         "regexp pattern too long maps to allocation-limit diagnostic");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Limit_Enforcement,
         "regexp pattern too long uses limit-enforcement domain");
      Assert
        (Diag.Span.First.Offset = 1,
         "regexp pattern too long span starts at regexp operand");
      Assert
        (Diag.Span.Last.Offset = 201,
         "regexp pattern too long span covers regexp operand");
      Assert
        (Sedlib.Text.To_String (Diag.Detail) = "compile-pattern-too-long",
         "regexp pattern too long uses stable detail");
   end Regexp_Pattern_Too_Long_Maps_To_Limit_Diagnostic;

   procedure Regexp_Too_Many_Captures_Maps_To_Limit_Diagnostic
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Pattern : constant String :=
        "(a)(a)(a)(a)(a)(a)(a)(a)(a)(a)(a)(a)(a)(a)(a)(a)(a)";
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("s/" & Pattern & "/x/");
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Assert (not Sedlib.Compilation.Succeeded (Compiled), "compile fails");
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Allocation_Limit_Exceeded,
         "too many regexp captures maps to allocation-limit diagnostic");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Limit_Enforcement,
         "too many regexp captures uses limit-enforcement domain");
      Assert
        (Diag.Span.First.Offset = 2,
         "too many regexp captures span starts at regexp operand");
      Assert
        (Diag.Span.Last.Offset = 53,
         "too many regexp captures span covers regexp operand");
      Assert
        (Sedlib.Text.To_String (Diag.Detail) = "compile-too-many-captures",
         "too many regexp captures uses stable detail");
   end Regexp_Too_Many_Captures_Maps_To_Limit_Diagnostic;

   procedure Text_Operand_Limit_Diagnostic_Has_Operand_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Options);
      Compiled : Sedlib.Compilation.Compilation_Result;
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Limits.Text_Operand_Bytes := 1;
      Sedlib.Options.Set_Limits (Options, Limits);
      Compiled := Sedlib.Compilation.Compile ("a ab", Options);
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Allocation_Limit_Exceeded,
         "text operand limit produces allocation diagnostic");
      Assert (Diag.Span.First.Offset = 2, "text operand span starts at operand");
      Assert (Diag.Span.Last.Offset = 4, "text operand span covers operand");
   end Text_Operand_Limit_Diagnostic_Has_Operand_Span;

   procedure Transliteration_Duplicate_Diagnostic_Has_Source_Byte_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("y/aa/bc/");
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Invalid_Transliteration,
         "duplicate transliteration source diagnostic is reported");
      Assert (Diag.Span.First.Offset = 3, "span points at duplicate source byte");
      Assert (Diag.Span.Last.Offset = 4, "duplicate source span is half-open");
   end Transliteration_Duplicate_Diagnostic_Has_Source_Byte_Span;

   procedure Numeric_Address_Zero_Diagnostic_Has_Address_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("0p");
      Diag : constant Sedlib.Diagnostics.Diagnostic :=
        Sedlib.Diagnostics.Element
          (Sedlib.Compilation.Diagnostics (Compiled), 1);
   begin
      Assert
        (Diag.Code = Sedlib.Diagnostics.Invalid_Address,
         "standalone zero address is invalid");
      Assert (Diag.Span.First.Offset = 0, "zero address span starts at digit");
      Assert (Diag.Span.Last.Offset = 1, "zero address span covers digit");
   end Numeric_Address_Zero_Diagnostic_Has_Address_Span;

   procedure Periodic_Address_Portable_Diagnostic_Has_Address_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("1~2p");
      Diag : constant Sedlib.Diagnostics.Diagnostic :=
        Sedlib.Diagnostics.Element
          (Sedlib.Compilation.Diagnostics (Compiled), 1);
   begin
      Assert
        (Diag.Code = Sedlib.Diagnostics.Unsupported_Extension,
         "portable periodic address reports unsupported extension");
      Assert (Diag.Span.First.Offset = 0, "periodic span starts at first digit");
      Assert (Diag.Span.Last.Offset = 3, "periodic span covers address");
   end Periodic_Address_Portable_Diagnostic_Has_Address_Span;

   procedure Zero_Range_Invalid_End_Diagnostic_Has_End_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Options.Set_Mode (Options, Sedlib.Options.Extended_Mode);
      Compiled := Sedlib.Compilation.Compile ("0,2p", Options);
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Invalid_Range,
         "0 range with numeric end is invalid");
      Assert (Diag.Span.First.Offset = 2, "range end span points at end address");
      Assert (Diag.Span.Last.Offset = 3, "range end span is half-open");
   end Zero_Range_Invalid_End_Diagnostic_Has_End_Span;

   procedure Relative_Range_Portable_Diagnostic_Has_Address_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("1,+2p");
      Diag : constant Sedlib.Diagnostics.Diagnostic :=
        Sedlib.Diagnostics.Element
          (Sedlib.Compilation.Diagnostics (Compiled), 1);
   begin
      Assert
        (Diag.Code = Sedlib.Diagnostics.Unsupported_Extension,
         "portable relative range ending reports unsupported extension");
      Assert (Diag.Span.First.Offset = 2, "relative span starts at operator");
      Assert (Diag.Span.Last.Offset = 4, "relative span covers address");
   end Relative_Range_Portable_Diagnostic_Has_Address_Span;

   procedure Periodic_Range_End_Diagnostic_Has_Address_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Options.Set_Mode (Options, Sedlib.Options.Extended_Mode);
      Compiled := Sedlib.Compilation.Compile ("1,2~3p", Options);
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Invalid_Range,
         "periodic second address is invalid");
      Assert (Diag.Span.First.Offset = 2, "periodic end span starts at digit");
      Assert (Diag.Span.Last.Offset = 5, "periodic end span covers address");
   end Periodic_Range_End_Diagnostic_Has_Address_Span;

   procedure Resource_Policy_Diagnostic_Has_Command_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Options.Set_Resource_Policy
        (Options, Sedlib.Options.Reject_Resource_Commands);
      Compiled := Sedlib.Compilation.Compile ("r data", Options);
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Unsupported_Command,
         "disabled resource command is unsupported");
      Assert (Diag.Span.First.Offset = 0, "resource span points at command");
      Assert (Diag.Span.Last.Offset = 1, "resource command span is half-open");
   end Resource_Policy_Diagnostic_Has_Command_Span;

   procedure Unclosed_Group_Diagnostic_Uses_Opening_Brace_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p;{p");
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Unclosed_Command_Group,
         "unclosed group diagnostic is reported");
      Assert (Diag.Span.First.Offset = 2, "group span points at opening brace");
      Assert (Diag.Span.Last.Offset = 3, "group opening span is half-open");
   end Unclosed_Group_Diagnostic_Uses_Opening_Brace_Span;

   procedure Duplicate_Label_Diagnostic_Has_Label_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile (":a;:a");
      Diag : constant Sedlib.Diagnostics.Diagnostic :=
        Sedlib.Diagnostics.Element
          (Sedlib.Compilation.Diagnostics (Compiled), 1);
   begin
      Assert
        (Diag.Code = Sedlib.Diagnostics.Duplicate_Label,
         "duplicate label is reported");
      Assert (Diag.Span.First.Offset = 4, "duplicate span starts at label");
      Assert (Diag.Span.Last.Offset = 5, "duplicate span is half-open");
   end Duplicate_Label_Diagnostic_Has_Label_Span;

   procedure Invalid_Branch_Label_Diagnostic_Has_Label_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("b 1bad");
      Diag : constant Sedlib.Diagnostics.Diagnostic :=
        Sedlib.Diagnostics.Element
          (Sedlib.Compilation.Diagnostics (Compiled), 1);
   begin
      Assert
        (Diag.Code = Sedlib.Diagnostics.Invalid_Label,
         "invalid branch label is reported");
      Assert (Diag.Span.First.Offset = 2, "branch label span starts at operand");
      Assert (Diag.Span.Last.Offset = 6, "branch label span covers operand");
   end Invalid_Branch_Label_Diagnostic_Has_Label_Span;

   procedure Label_Count_Limit_Diagnostic_Has_Label_Span
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Limits : Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Options);
      Compiled : Sedlib.Compilation.Compilation_Result;
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Limits.Label_Count := 1;
      Sedlib.Options.Set_Limits (Options, Limits);
      Compiled := Sedlib.Compilation.Compile (":a;:b", Options);
      Diag := Sedlib.Diagnostics.Element
        (Sedlib.Compilation.Diagnostics (Compiled), 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Allocation_Limit_Exceeded,
         "label count limit is reported");
      Assert (Diag.Span.First.Offset = 4, "label-count span starts at label");
      Assert (Diag.Span.Last.Offset = 5, "label-count span is half-open");
   end Label_Count_Limit_Diagnostic_Has_Label_Span;

   overriding procedure Register_Tests (Test : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (Test,
         Compilation_Diagnostic_Limit_Appends_Terminal_Diagnostic'Access,
         "compilation diagnostic limit appends terminal diagnostic");
      Register_Routine
        (Test,
         Diagnostic_Identifier_Is_Stable'Access,
         "diagnostic identifier is stable");
      Register_Routine
        (Test,
         Diagnostic_Make_Fills_Structured_Fields'Access,
         "diagnostic make fills structured fields");
      Register_Routine
        (Test,
         Source_Position_Tracks_Multiline_Byte_Columns'Access,
         "source position tracks multiline byte columns");
      Register_Routine
        (Test,
         Source_Span_Length_Is_Half_Open'Access,
         "source span length is half open");
      Register_Routine
        (Test,
         Source_Position_Sentinel_Clamps_To_End'Access,
         "source position sentinel clamps to end");
      Register_Routine
        (Test,
         Diagnostic_List_Counts_Severities'Access,
         "diagnostic list counts severities");
      Register_Routine
        (Test,
         Unknown_Command_Diagnostic_Has_Source_Span'Access,
         "unknown command diagnostic has source span");
      Register_Routine
        (Test,
         Comment_Address_Diagnostic_Has_Command_Span'Access,
         "comment address diagnostic has command span");
      Register_Routine
        (Test,
         Comment_Negation_Diagnostic_Has_Command_Span'Access,
         "comment negation diagnostic has command span");
      Register_Routine
        (Test,
         Label_Negation_Diagnostic_Has_Command_Span'Access,
         "label negation diagnostic has command span");
      Register_Routine
        (Test,
         Group_End_Negation_Diagnostic_Has_Command_Span'Access,
         "group end negation diagnostic has command span");
      Register_Routine
        (Test,
         Semicolon_After_Negation_Diagnostic_Has_Separator_Span'Access,
         "semicolon after negation diagnostic has separator span");
      Register_Routine
        (Test,
         Newline_After_Negation_Diagnostic_Has_Separator_Span'Access,
         "newline after negation diagnostic has separator span");
      Register_Routine
        (Test,
         Undefined_Label_Diagnostic_Uses_Reference_Span'Access,
         "undefined label diagnostic uses reference span");
      Register_Routine
        (Test,
         Compilation_Diagnostics_Are_Sorted_By_Source'Access,
         "compilation diagnostics are sorted by source");
      Register_Routine
        (Test,
         Substitution_Expression_Limit_Diagnostic_Has_Operand_Span'Access,
         "substitution expression limit diagnostic has operand span");
      Register_Routine
        (Test,
         Invalid_Substitution_Flag_Diagnostic_Has_Flag_Span'Access,
         "invalid substitution flag diagnostic has flag span");
      Register_Routine
        (Test,
         Ordinary_Replacement_Escape_Is_Literal'Access,
         "invalid replacement diagnostic has escape span");
      Register_Routine
        (Test,
         Invalid_Replacement_Capture_Diagnostic_Has_Reference_Span'Access,
         "invalid replacement capture diagnostic has reference span");
      Register_Routine
        (Test,
         Invalid_Replacement_Name_Diagnostic_Has_Stable_Detail'Access,
         "invalid replacement name diagnostic has stable detail");
      Register_Routine
        (Test,
         Invalid_Replacement_Malformed_Name_Escape_Has_Stable_Detail'Access,
         "invalid replacement malformed name escape has stable detail");
      Register_Routine
        (Test,
         Invalid_Replacement_Unknown_Named_Capture_Has_Stable_Detail'Access,
         "invalid replacement unknown named capture has stable detail");
      Register_Routine
        (Test,
         Invalid_Replacement_Empty_Named_Capture_Has_Stable_Detail'Access,
         "invalid replacement empty named capture has stable detail");
      Register_Routine
        (Test,
         Invalid_Replacement_Case_Conversion_Has_Stable_Detail'Access,
         "invalid replacement case conversion has stable detail");
      Register_Routine
        (Test,
         Regexp_Address_Error_Maps_To_Regexp_Diagnostic'Access,
         "regexp address error maps to regexp diagnostic");
      Register_Routine
        (Test,
         Substitution_Expression_Error_Maps_To_Regexp_Diagnostic'Access,
         "substitution expression error maps to regexp diagnostic");
      Register_Routine
        (Test,
         Duplicate_Named_Capture_Maps_To_Regexp_Diagnostic'Access,
         "duplicate named capture maps to regexp diagnostic");
      Register_Routine
        (Test,
         Regexp_Pattern_Too_Long_Maps_To_Limit_Diagnostic'Access,
         "regexp pattern too long maps to limit diagnostic");
      Register_Routine
        (Test,
         Regexp_Too_Many_Captures_Maps_To_Limit_Diagnostic'Access,
         "regexp too many captures maps to limit diagnostic");
      Register_Routine
        (Test,
         Text_Operand_Limit_Diagnostic_Has_Operand_Span'Access,
         "text operand limit diagnostic has operand span");
      Register_Routine
        (Test,
         Transliteration_Duplicate_Diagnostic_Has_Source_Byte_Span'Access,
         "transliteration duplicate diagnostic has source byte span");
      Register_Routine
        (Test,
         Numeric_Address_Zero_Diagnostic_Has_Address_Span'Access,
         "numeric address zero diagnostic has address span");
      Register_Routine
        (Test,
         Periodic_Address_Portable_Diagnostic_Has_Address_Span'Access,
         "periodic address portable diagnostic has address span");
      Register_Routine
        (Test,
         Zero_Range_Invalid_End_Diagnostic_Has_End_Span'Access,
         "zero range invalid end diagnostic has end span");
      Register_Routine
        (Test,
         Relative_Range_Portable_Diagnostic_Has_Address_Span'Access,
         "relative range portable diagnostic has address span");
      Register_Routine
        (Test,
         Periodic_Range_End_Diagnostic_Has_Address_Span'Access,
         "periodic range end diagnostic has address span");
      Register_Routine
        (Test,
         Resource_Policy_Diagnostic_Has_Command_Span'Access,
         "resource policy diagnostic has command span");
      Register_Routine
        (Test,
         Unclosed_Group_Diagnostic_Uses_Opening_Brace_Span'Access,
         "unclosed group diagnostic uses opening brace span");
      Register_Routine
        (Test,
         Duplicate_Label_Diagnostic_Has_Label_Span'Access,
         "duplicate label diagnostic has label span");
      Register_Routine
        (Test,
         Invalid_Branch_Label_Diagnostic_Has_Label_Span'Access,
         "invalid branch label diagnostic has label span");
      Register_Routine
        (Test,
         Label_Count_Limit_Diagnostic_Has_Label_Span'Access,
         "label count limit diagnostic has label span");
   end Register_Tests;
end Sedlib_Test_Suite.Diagnostics;
