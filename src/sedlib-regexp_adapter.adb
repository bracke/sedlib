with Ada.Strings.Unbounded;

package body Sedlib.Regexp_Adapter is
   use type Sedlib.Options.Text_Mode;

   function Character_Mode
     (Mode : Sedlib.Options.Text_Mode) return Regexp.Character_Mode_Type
   is
   begin
      if Mode = Sedlib.Options.UTF8_Mode then
         return Regexp.UTF_8_Mode;
      else
         return Regexp.ASCII_Mode;
      end if;
   end Character_Mode;

   function Sed_Replacement_To_Regexp
     (Source : String;
      Delimiter : Character) return String
   is
      Result : Ada.Strings.Unbounded.Unbounded_String;
      I      : Natural := Source'First;
   begin
      while I <= Source'Last loop
         if Source (I) = '&' then
            Ada.Strings.Unbounded.Append (Result, "\0");
         elsif Source (I) = '\' and then I < Source'Last then
            declare
               Escaped : constant Character := Source (I + 1);
            begin
               if Escaped = '&' then
                  Ada.Strings.Unbounded.Append (Result, "&");

               elsif Escaped = Delimiter then
                  Ada.Strings.Unbounded.Append
                    (Result, String'(1 => Delimiter));

               elsif Escaped in '0' .. '9' | 'E' | 'k' | 'L' | 'P' | 'U'
                                | 'l' | 'p' | 'u'
               then
                  --  Escapes the replacement engine defines: capture
                  --  references, named references, and the case-conversion
                  --  and property forms the extended mode offers. These pass
                  --  through so that those features keep working; a POSIX
                  --  script would not use them, and the common case that
                  --  matters -- a backslash before punctuation -- is handled
                  --  below.
                  Ada.Strings.Unbounded.Append (Result, Source (I .. I + 1));

               elsif Escaped = '\' then
                  Ada.Strings.Unbounded.Append (Result, "\\");

               elsif Escaped = 'n' then
                  --  sed writes an embedded newline this way.
                  Ada.Strings.Unbounded.Append
                    (Result, String'(1 => ASCII.LF));

               else
                  --  A backslash before an ordinary character stands for that
                  --  character. Passing the pair through instead leaves the
                  --  engine to reject an escape it does not recognise, which
                  --  turns a routine "\." in a replacement into a syntax
                  --  error.
                  Ada.Strings.Unbounded.Append
                    (Result, String'(1 => Escaped));
               end if;

               I := I + 1;
            end;
         else
            Ada.Strings.Unbounded.Append (Result, String'(1 => Source (I)));
         end if;
         I := I + 1;
      end loop;

      return Ada.Strings.Unbounded.To_String (Result);
   end Sed_Replacement_To_Regexp;

   function Sed_Pattern_To_Regexp (Source : String) return String is

      package U renames Ada.Strings.Unbounded;

      --  Characters the regexp dialect reads as metacharacters. Preceding any
      --  of them with a backslash makes it literal.
      subtype Meta_Character is Character
        with Static_Predicate =>
          Meta_Character in
            '.' | '*' | '+' | '?' | '(' | ')' | '[' | ']' | '{' | '}'
            | '\' | '^' | '$' | '|';

      Result : U.Unbounded_String;
      I : Natural := Source'First;

      --  True where a basic regular expression allows an anchor rather than a
      --  literal and where a quantifier would have no atom to apply to: the
      --  start of the expression, and the position just after an opening \(.
      At_Start : Boolean := True;

      --  Emit one character literally, escaping it when the dialect would
      --  otherwise read it as a metacharacter.
      procedure Emit_Literal (Item : Character);

      --  Emit text that is already in dialect form.
      procedure Emit (Text : String);

      --  Copy a bracket expression, returning the index just past it.
      function Copy_Bracket_Expression (First : Positive) return Natural;

      ------------------
      -- Emit_Literal --
      ------------------

      procedure Emit_Literal (Item : Character) is
      begin
         if Item in Meta_Character then
            U.Append (Result, '\');
         end if;

         U.Append (Result, Item);
      end Emit_Literal;

      ----------
      -- Emit --
      ----------

      procedure Emit (Text : String) is
      begin
         U.Append (Result, Text);
      end Emit;

      -----------------------------
      -- Copy_Bracket_Expression --
      -----------------------------

      function Copy_Bracket_Expression (First : Positive) return Natural is
         Index : Natural := First + 1;
      begin
         Emit ("[");

         if Index <= Source'Last and then Source (Index) = '^' then
            Emit ("^");
            Index := Index + 1;
         end if;

         --  A ] in the first position stands for itself instead of closing
         --  the expression.
         if Index <= Source'Last and then Source (Index) = ']' then
            Emit ("\]");
            Index := Index + 1;
         end if;

         while Index <= Source'Last loop
            if Source (Index) = ']' then
               Emit ("]");
               return Index + 1;
            end if;

            if Source (Index) = '['
              and then Index < Source'Last
              and then Source (Index + 1) in ':' | '.' | '='
            then
               --  A character class, collating element or equivalence class
               --  runs to its own matching closing pair.
               declare
                  Kind : constant Character := Source (Index + 1);
                  Scan : Natural := Index + 2;
               begin
                  while Scan < Source'Last
                    and then not (Source (Scan) = Kind
                                  and then Source (Scan + 1) = ']')
                  loop
                     Scan := Scan + 1;
                  end loop;

                  if Scan < Source'Last then
                     Emit (Source (Index .. Scan + 1));
                     Index := Scan + 2;
                  else
                     --  Unterminated: hand the rest to the engine, which
                     --  reports the malformed bracket expression.
                     Emit (Source (Index .. Source'Last));
                     return Source'Last + 1;
                  end if;
               end;

            elsif Source (Index) = '\' then
               --  POSIX gives a backslash no special meaning inside a bracket
               --  expression, so it stands for itself.
               Emit ("\\");
               Index := Index + 1;

            else
               U.Append (Result, Source (Index));
               Index := Index + 1;
            end if;
         end loop;

         --  Unterminated bracket expression: the engine reports it.
         return Source'Last + 1;
      end Copy_Bracket_Expression;

   begin
      while I <= Source'Last loop
         declare
            Item : constant Character := Source (I);
         begin
            if Item = '\' and then I < Source'Last then
               declare
                  Escaped : constant Character := Source (I + 1);
                  Opens_Group : constant Boolean := Escaped = '(';
               begin
                  case Escaped is
                     when '(' =>
                        Emit ("(");

                     when ')' =>
                        Emit (")");

                     when '{' =>
                        Emit ("{");

                     when '}' =>
                        Emit ("}");

                     when '1' .. '9' =>
                        --  Backreference to an earlier subexpression.
                        Emit ("\" & Escaped);

                     when 'n' =>
                        --  sed matches the newline embedded in a multiline
                        --  pattern space with \n.
                        Emit_Literal (ASCII.LF);

                     when others =>
                        --  POSIX leaves a backslash before an ordinary
                        --  character undefined; taking it literally is the
                        --  reading that never invents a metacharacter.
                        Emit_Literal (Escaped);
                  end case;

                  I := I + 2;
                  At_Start := Opens_Group;
               end;

            else
               case Item is
                  when '[' =>
                     I := Copy_Bracket_Expression (I);
                     At_Start := False;

                  when '^' =>
                     --  An anchor only where an anchor is allowed.
                     if At_Start then
                        Emit ("^");
                     else
                        Emit ("\^");
                     end if;

                     I := I + 1;
                     At_Start := False;

                  when '$' =>
                     --  An anchor only at the end of the expression or just
                     --  before a closing \).
                     if I = Source'Last
                       or else (I + 2 <= Source'Last
                                and then Source (I + 1) = '\'
                                and then Source (I + 2) = ')')
                     then
                        Emit ("$");
                     else
                        Emit ("\$");
                     end if;

                     I := I + 1;
                     At_Start := False;

                  when '*' =>
                     --  With no preceding atom, * stands for itself.
                     if At_Start then
                        Emit ("\*");
                     else
                        Emit ("*");
                     end if;

                     I := I + 1;
                     At_Start := False;

                  when '.' =>
                     Emit (".");
                     I := I + 1;
                     At_Start := False;

                  when others =>
                     --  Everything else, including ( ) { } + ? and |, is an
                     --  ordinary character in a basic regular expression.
                     Emit_Literal (Item);
                     I := I + 1;
                     At_Start := False;
               end case;
            end if;
         end;
      end loop;

      return U.To_String (Result);
   end Sed_Pattern_To_Regexp;

   function Contains_Named_Capture_Reference (Source : String) return Boolean is
   begin
      if Source'Length < 3 then
         return False;
      end if;

      for I in Source'First .. Source'Last - 2 loop
         if Source (I) = '\'
           and then Source (I + 1) = 'k'
           and then Source (I + 2) = '<'
         then
            declare
               Slashes : Natural := 1;
               Cursor  : Natural := I;
            begin
               while Cursor > Source'First
                 and then Source (Cursor - 1) = '\'
               loop
                  Slashes := Slashes + 1;
                  Cursor := Cursor - 1;
               end loop;

               if Slashes mod 2 = 1 then
                  return True;
               end if;
            end;
         end if;
      end loop;

      return False;
   end Contains_Named_Capture_Reference;

   function Compile_Status_Detail
     (Status : Regexp.Compile_Status) return String
   is
   begin
      case Status is
         when Regexp.Compile_Ok =>
            return "compile-ok";
         when Regexp.Empty_Pattern =>
            return "compile-empty-pattern";
         when Regexp.Pattern_Too_Long =>
            return "compile-pattern-too-long";
         when Regexp.Too_Many_States =>
            return "compile-too-many-states";
         when Regexp.Too_Many_Captures =>
            return "compile-too-many-captures";
         when Regexp.Invalid_Capture_Name =>
            return "compile-invalid-capture-name";
         when Regexp.Duplicate_Capture_Name =>
            return "compile-duplicate-capture-name";
         when Regexp.Invalid_Escape =>
            return "compile-invalid-escape";
         when Regexp.Unterminated_Class =>
            return "compile-unterminated-class";
         when Regexp.Empty_Class =>
            return "compile-empty-class";
         when Regexp.Invalid_Class_Range =>
            return "compile-invalid-class-range";
         when Regexp.Invalid_Quantifier =>
            return "compile-invalid-quantifier";
         when Regexp.Quantifier_Without_Atom =>
            return "compile-quantifier-without-atom";
         when Regexp.Unsupported_Syntax =>
            return "compile-unsupported-syntax";
      end case;
   end Compile_Status_Detail;

   function Compile_Diagnostic_Code
     (Status : Regexp.Compile_Status) return Sedlib.Diagnostics.Diagnostic_Code
   is
   begin
      case Status is
         when Regexp.Pattern_Too_Long
            | Regexp.Too_Many_States
            | Regexp.Too_Many_Captures =>
            return Sedlib.Diagnostics.Allocation_Limit_Exceeded;
         when Regexp.Empty_Pattern
            | Regexp.Invalid_Capture_Name
            | Regexp.Duplicate_Capture_Name
            | Regexp.Invalid_Escape
            | Regexp.Unterminated_Class
            | Regexp.Empty_Class
            | Regexp.Invalid_Class_Range
            | Regexp.Invalid_Quantifier
            | Regexp.Quantifier_Without_Atom
            | Regexp.Unsupported_Syntax =>
            return Sedlib.Diagnostics.Invalid_Expression;
         when Regexp.Compile_Ok =>
            raise Program_Error;
      end case;
   end Compile_Diagnostic_Code;

   function Compile_Diagnostic_Domain
     (Status : Regexp.Compile_Status) return Sedlib.Diagnostics.Domain
   is
   begin
      case Status is
         when Regexp.Pattern_Too_Long
            | Regexp.Too_Many_States
            | Regexp.Too_Many_Captures =>
            return Sedlib.Diagnostics.Limit_Enforcement;
         when Regexp.Empty_Pattern
            | Regexp.Invalid_Capture_Name
            | Regexp.Duplicate_Capture_Name
            | Regexp.Invalid_Escape
            | Regexp.Unterminated_Class
            | Regexp.Empty_Class
            | Regexp.Invalid_Class_Range
            | Regexp.Invalid_Quantifier
            | Regexp.Quantifier_Without_Atom
            | Regexp.Unsupported_Syntax =>
            return Sedlib.Diagnostics.Regexp_Compilation;
         when Regexp.Compile_Ok =>
            raise Program_Error;
      end case;
   end Compile_Diagnostic_Domain;

   function Replacement_Validation_Status_Detail
     (Status : Regexp.Replacement_Validation_Status) return String
   is
   begin
      case Status is
         when Regexp.Replacement_Ok =>
            return "replacement-ok";
         when Regexp.Replacement_Invalid_Regexp =>
            return "replacement-invalid-regexp";
         when Regexp.Replacement_Invalid_Escape =>
            return "replacement-invalid-escape";
         when Regexp.Replacement_Unknown_Capture =>
            return "replacement-unknown-capture";
         when Regexp.Replacement_Unterminated_Name =>
            return "replacement-unterminated-name";
         when Regexp.Replacement_Unterminated_Case_Conversion =>
            return "replacement-unterminated-case-conversion";
      end case;
   end Replacement_Validation_Status_Detail;

   function Replacement_Validation_Diagnostic_Code
     (Status : Regexp.Replacement_Validation_Status)
      return Sedlib.Diagnostics.Diagnostic_Code
   is
   begin
      case Status is
         when Regexp.Replacement_Unknown_Capture =>
            return Sedlib.Diagnostics.Invalid_Capture_Reference;
         when Regexp.Replacement_Invalid_Regexp
            | Regexp.Replacement_Invalid_Escape
            | Regexp.Replacement_Unterminated_Name
            | Regexp.Replacement_Unterminated_Case_Conversion =>
            return Sedlib.Diagnostics.Invalid_Replacement;
         when Regexp.Replacement_Ok =>
            raise Program_Error;
      end case;
   end Replacement_Validation_Diagnostic_Code;

   function Match_Failure
     (Status : Regexp.Match_Status) return Match_Failure_Kind
   is
   begin
      case Status is
         when Regexp.Match_Ok | Regexp.No_Match =>
            return No_Match_Failure;
         when Regexp.Match_Limit_Exceeded =>
            return Match_Regexp_Limit_Failure;
         when Regexp.Invalid_Regexp =>
            return Match_Execution_Failure;
      end case;
   end Match_Failure;

   function Match_Diagnostic_Code
     (Kind : Match_Failure_Kind) return Sedlib.Diagnostics.Diagnostic_Code
   is
   begin
      case Kind is
         when Match_Regexp_Limit_Failure =>
            return Sedlib.Diagnostics.Regexp_Match_Limit_Exceeded;
         when Match_Execution_Failure =>
            return Sedlib.Diagnostics.Regexp_Execution_Failed;
         when No_Match_Failure =>
            raise Program_Error;
      end case;
   end Match_Diagnostic_Code;

   function Match_Diagnostic_Domain
     (Kind : Match_Failure_Kind) return Sedlib.Diagnostics.Domain
   is
   begin
      case Kind is
         when Match_Regexp_Limit_Failure =>
            return Sedlib.Diagnostics.Limit_Enforcement;
         when Match_Execution_Failure =>
            return Sedlib.Diagnostics.Command_Execution;
         when No_Match_Failure =>
            raise Program_Error;
      end case;
   end Match_Diagnostic_Domain;

   function Match_Limit_Kind
     (Kind : Match_Failure_Kind) return Sedlib.Diagnostics.Limit_Kind
   is
   begin
      case Kind is
         when Match_Regexp_Limit_Failure =>
            return Sedlib.Diagnostics.Regexp_Execution;
         when No_Match_Failure | Match_Execution_Failure =>
            raise Program_Error;
      end case;
   end Match_Limit_Kind;

   function Match_Status_Detail
     (Status : Regexp.Match_Status) return String
   is
   begin
      case Status is
         when Regexp.Match_Ok =>
            return "match-ok";
         when Regexp.No_Match =>
            return "match-no-match";
         when Regexp.Match_Limit_Exceeded =>
            return "match-limit-exceeded";
         when Regexp.Invalid_Regexp =>
            return "match-invalid-regexp";
      end case;
   end Match_Status_Detail;

   function Replacement_Failure
     (Status : Regexp.Replace_Status) return Replacement_Failure_Kind
   is
   begin
      case Status is
         when Regexp.Replace_Ok | Regexp.Replace_No_Match =>
            return No_Replacement_Failure;
         when Regexp.Replace_Output_Too_Small =>
            return Replacement_Output_Limit_Failure;
         when Regexp.Replace_Limit_Exceeded =>
            return Replacement_Regexp_Limit_Failure;
         when Regexp.Replace_Invalid_Regexp =>
            return Replacement_Execution_Failure;
      end case;
   end Replacement_Failure;

   function Replacement_Diagnostic_Code
     (Kind : Replacement_Failure_Kind)
      return Sedlib.Diagnostics.Diagnostic_Code
   is
   begin
      case Kind is
         when Replacement_Output_Limit_Failure =>
            return Sedlib.Diagnostics.Pattern_Space_Limit_Exceeded;
         when Replacement_Regexp_Limit_Failure =>
            return Sedlib.Diagnostics.Regexp_Match_Limit_Exceeded;
         when Replacement_Execution_Failure =>
            return Sedlib.Diagnostics.Regexp_Execution_Failed;
         when No_Replacement_Failure =>
            raise Program_Error;
      end case;
   end Replacement_Diagnostic_Code;

   function Replacement_Diagnostic_Domain
     (Kind : Replacement_Failure_Kind) return Sedlib.Diagnostics.Domain
   is
   begin
      case Kind is
         when Replacement_Output_Limit_Failure
            | Replacement_Regexp_Limit_Failure =>
            return Sedlib.Diagnostics.Limit_Enforcement;
         when Replacement_Execution_Failure =>
            return Sedlib.Diagnostics.Command_Execution;
         when No_Replacement_Failure =>
            raise Program_Error;
      end case;
   end Replacement_Diagnostic_Domain;

   function Replacement_Limit_Kind
     (Kind : Replacement_Failure_Kind) return Sedlib.Diagnostics.Limit_Kind
   is
   begin
      case Kind is
         when Replacement_Output_Limit_Failure =>
            return Sedlib.Diagnostics.Pattern_Space_Bytes;
         when Replacement_Regexp_Limit_Failure =>
            return Sedlib.Diagnostics.Regexp_Execution;
         when No_Replacement_Failure | Replacement_Execution_Failure =>
            raise Program_Error;
      end case;
   end Replacement_Limit_Kind;

   function Replacement_Status_Detail
     (Status : Regexp.Replace_Status) return String
   is
   begin
      case Status is
         when Regexp.Replace_Ok =>
            return "replace-ok";
         when Regexp.Replace_No_Match =>
            return "replace-no-match";
         when Regexp.Replace_Output_Too_Small =>
            return "replace-output-too-small";
         when Regexp.Replace_Limit_Exceeded =>
            return "replace-limit-exceeded";
         when Regexp.Replace_Invalid_Regexp =>
            return "replace-invalid-regexp";
      end case;
   end Replacement_Status_Detail;
end Sedlib.Regexp_Adapter;
