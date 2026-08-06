with Regexp;
with Ada.Containers.Indefinite_Vectors;
with Sedlib.Addresses;
with Sedlib.AST;
with Sedlib.Compiler;
with Sedlib.Commands;
with Sedlib.Labels;
with Sedlib.Lexer;
with Sedlib.Parser;
with Sedlib.Regexp_Adapter;
with Sedlib.Text;
with Sedlib.Transliteration;

package body Sedlib.Compilation is
   use Sedlib.Diagnostics;
   use type Sedlib.Options.Invalid_UTF8_Policy;
   use type Sedlib.Options.Language_Mode;
   use type Sedlib.Options.Regexp_Dialect_Kind;
   use type Sedlib.Options.Resource_Command_Policy;
   use type Sedlib.Options.Text_Mode;
   use type Sedlib.AST.Group_Entry;
   use type Sedlib.AST.Label_Entry;
   use type Sedlib.AST.Pending_Branch;
   use type Sedlib.Programs.Compiled_Address_Kind;
   use type Regexp.Compile_Status;
   use type Regexp.Replacement_Validation_Status;
   use type Sedlib.Text.Text_Value;

   subtype Label_Entry is Sedlib.AST.Label_Entry;
   subtype Pending_Branch is Sedlib.AST.Pending_Branch;
   subtype Group_Entry is Sedlib.AST.Group_Entry;

   package Label_Vectors is new Ada.Containers.Indefinite_Vectors
     (Index_Type   => Positive,
      Element_Type => Label_Entry);

   package Pending_Branch_Vectors is new Ada.Containers.Indefinite_Vectors
     (Index_Type   => Positive,
      Element_Type => Pending_Branch);

   package Group_Stack_Vectors is new Ada.Containers.Indefinite_Vectors
     (Index_Type   => Positive,
      Element_Type => Group_Entry);

   function Position_At (Script : String; Index : Natural) return Source_Position is
   begin
      return Sedlib.Lexer.Position_At (Script, Index);
   end Position_At;

   function Span_At
     (Script : String;
      First  : Natural;
      Last   : Natural) return Source_Span
   is
   begin
      return Sedlib.Lexer.Span_At (Script, First, Last);
   end Span_At;

   function Is_Escaped
     (Script : String;
      Index  : Positive) return Boolean
   is
      Cursor : Natural := Index - 1;
      Count  : Natural := 0;
   begin
      while Cursor >= Script'First and then Script (Cursor) = '\' loop
         Count := Count + 1;

         exit when Cursor = Script'First;
         Cursor := Cursor - 1;
      end loop;

      return Count mod 2 = 1;
   end Is_Escaped;

   --  Index of the delimiter that closes an expression beginning at First,
   --  or zero when there is none.
   --
   --  A delimiter inside a bracket expression closes nothing. Brackets have
   --  their meaning before the delimiter is looked for, and scripts rely on
   --  it: dc.sed from the GNU sed suite writes /|?!*[-+*/%^<>=]/, where the
   --  slash is both the delimiter and a member of the set. Scanning for a
   --  bare delimiter ends that address at the slash inside the brackets and
   --  reports an unterminated class for what is a valid script.
   --
   --  The bracket rules that matter here are the ones that decide where the
   --  set ends: a ] straight after [ or [^ is a member rather than the close,
   --  and [: :], [. .] and [= =] run to their own closing pair, so a ] inside
   --  one of those does not end the set either.
   function Expression_End
     (Script    : String;
      First     : Positive;
      Delimiter : Character) return Natural
   is
      I : Positive := First;
   begin
      while I <= Script'Last loop
         if Script (I) = '\' then
            exit when I = Script'Last;
            --  Whatever follows is taken literally, delimiter included.
            I := I + 2;

         elsif Script (I) = '[' and then Delimiter /= '[' then
            declare
               J : Positive := I + 1;
            begin
               if J <= Script'Last and then Script (J) = '^' then
                  J := J + 1;
               end if;

               if J <= Script'Last and then Script (J) = ']' then
                  J := J + 1;
               end if;

               while J <= Script'Last and then Script (J) /= ']' loop
                  if Script (J) = '['
                    and then J < Script'Last
                    and then Script (J + 1) in ':' | '.' | '='
                  then
                     declare
                        Kind : constant Character := Script (J + 1);
                        K    : Positive := J + 2;
                     begin
                        while K < Script'Last
                          and then not (Script (K) = Kind
                                        and then Script (K + 1) = ']')
                        loop
                           K := K + 1;
                        end loop;

                        if K < Script'Last and then Script (K) = Kind then
                           J := K + 2;
                        else
                           --  Unterminated [: :]; treat the [ as ordinary and
                           --  let the engine report the malformed class.
                           J := J + 1;
                        end if;
                     end;
                  else
                     J := J + 1;
                  end if;
               end loop;

               if J > Script'Last then
                  --  The set never closes, so no delimiter follows it.
                  return 0;
               end if;

               I := J + 1;
            end;

         elsif Script (I) = Delimiter then
            return I;

         else
            I := I + 1;
         end if;
      end loop;

      return 0;
   end Expression_End;

   function Replacement_Error_Source_Index
     (Raw_Repl       : String;
      Delimiter      : Character;
      Regexp_Offset  : Natural;
      Operand_Start  : Natural) return Natural
   is
      Raw_Index    : Natural := Raw_Repl'First;
      Regexp_Index : Natural := 1;
   begin
      if Regexp_Offset = 0 then
         return Operand_Start;
      end if;

      while Raw_Index <= Raw_Repl'Last loop
         if Regexp_Index = Regexp_Offset then
            return Operand_Start + Raw_Index - Raw_Repl'First;
         end if;

         if Raw_Repl (Raw_Index) = '&' then
            Regexp_Index := Regexp_Index + 2;
         elsif Raw_Repl (Raw_Index) = '\'
           and then Raw_Index < Raw_Repl'Last
           and then
             (Raw_Repl (Raw_Index + 1) = '&'
              or else Raw_Repl (Raw_Index + 1) = Delimiter)
         then
            Regexp_Index := Regexp_Index + 1;
            Raw_Index := Raw_Index + 1;
         else
            Regexp_Index := Regexp_Index + 1;
         end if;

         Raw_Index := Raw_Index + 1;
      end loop;

      return Operand_Start + Raw_Repl'Length;
   end Replacement_Error_Source_Index;

   procedure Parse_Substitution
     (Script : String;
      Start  : Positive;
      Diags  : in out Diagnostic_List;
      Next   : out Natural;
      Target : in out Sedlib.Programs.Program;
      Mode   : Sedlib.Options.Language_Mode;
      Dialect : Sedlib.Options.Regexp_Dialect_Kind;
      Text_Mode : Sedlib.Options.Text_Mode;
      Has_Address : Boolean := False;
      Address     : Natural := 0;
      Has_Last_Expression : in out Boolean;
      Last_Expression     : in out Regexp.Regexp;
      Limit               : Sedlib.Options.Compile_Limits;
      Allow_Resources     : Boolean)
   is
      Delimiter : Character;
      Expr_Last : Natural := 0;
      Repl_Last : Natural := 0;
      Global    : Boolean := False;
      Print     : Boolean := False;
      Case_Insensitive : Boolean := False;
      Occurrence : Natural := 0;
      Has_Write  : Boolean := False;
      Write_Name : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
   begin
      Next := Start + 1;
      if Start = Script'Last then
         Append
           (Diags,
            Make
              (Invalid_Delimiter, Error, Script_Parsing,
               Span   => Span_At (Script, Start, Start),
               Detail => "substitution command has no delimiter"));
         return;
      end if;

      Delimiter := Script (Start + 1);
      if Delimiter = ASCII.LF then
         Append
           (Diags,
            Make
              (Invalid_Delimiter, Error, Script_Parsing,
               Span   => Span_At (Script, Start + 1, Start + 1),
               Detail => "substitution delimiter cannot be LF"));
         return;
      end if;

      declare
         Closing : constant Natural :=
           Expression_End (Script, Start + 2, Delimiter);
      begin
         if Closing > 0 then
            Expr_Last := Closing - 1;
         end if;
      end;

      if Expr_Last = 0 then
         Append
           (Diags,
            Make
              (Unterminated_Expression, Error, Script_Parsing,
               Span   => Span_At (Script, Start + 2, Script'Last),
               Detail => "substitution expression is unterminated"));
         return;
      end if;

      if Expr_Last >= Start + 2
        and then Expr_Last - (Start + 2) + 1 > Limit.Expression_Bytes
      then
         Append
           (Diags,
            Make
              (Allocation_Limit_Exceeded, Error, Limit_Enforcement,
               Limit   => Expression_Bytes,
               Actual  => Expr_Last - (Start + 2) + 1,
               Allowed => Limit.Expression_Bytes,
               Span    => Span_At (Script, Start + 2, Expr_Last),
               Detail  => "substitution expression exceeds configured limit"));
         return;
      end if;

      for I in Expr_Last + 2 .. Script'Last loop
         if Script (I) = Delimiter and then not Is_Escaped (Script, I) then
            Repl_Last := I - 1;
            exit;
         end if;
      end loop;

      if Repl_Last = 0 then
         Append
           (Diags,
            Make
              (Unterminated_Replacement, Error, Script_Parsing,
               Span   => Span_At (Script, Expr_Last + 2, Script'Last),
               Detail => "substitution replacement is unterminated"));
         return;
      end if;

      if Repl_Last >= Expr_Last + 2
        and then Repl_Last - (Expr_Last + 2) + 1 > Limit.Replacement_Bytes
      then
         Append
           (Diags,
            Make
              (Allocation_Limit_Exceeded, Error, Limit_Enforcement,
               Limit   => Replacement_Bytes,
               Actual  => Repl_Last - (Expr_Last + 2) + 1,
               Allowed => Limit.Replacement_Bytes,
               Span    => Span_At (Script, Expr_Last + 2, Repl_Last),
               Detail  => "substitution replacement exceeds configured limit"));
         return;
      end if;

      if Expr_Last >= Start + 2 or else Has_Last_Expression then
         declare
            Pattern  : constant String :=
              (if Expr_Last >= Start + 2
               then Script (Start + 2 .. Expr_Last)
               else "");
            --  A basic-dialect script is POSIX sed, whose expressions are
            --  basic regular expressions and must be translated into the
            --  engine dialect.
            Engine_Pattern : constant String :=
              (if Dialect = Sedlib.Options.Basic_Dialect
               then Sedlib.Regexp_Adapter.Sed_Pattern_To_Regexp (Pattern)
               else Pattern);
            Compiled : constant Regexp.Compile_Result :=
              (if Expr_Last >= Start + 2
               then Regexp.Compile
                 (Engine_Pattern,
                  --  The engine has limits of its own, an order of magnitude
                  --  below what sedlib declares. Left at their defaults they
                  --  would be the ones that actually bind, so a caller
                  --  raising Expression_Bytes would see no effect.
                  Max_Pattern_Length => Positive'Max
                    (1, Limit.Expression_Bytes),
                  Max_States         => Positive'Max
                    (1, Limit.Expression_States),
                  Character_Mode =>
                    Sedlib.Regexp_Adapter.Character_Mode (Text_Mode))
               else (Status => Regexp.Compile_Ok,
                     Expression => Last_Expression,
                     Error_Offset => 0));
            Raw_Repl : constant String :=
              (if Repl_Last >= Expr_Last + 2
               then Script (Expr_Last + 2 .. Repl_Last)
               else "");
            Repl     : constant String :=
              Sedlib.Regexp_Adapter.Sed_Replacement_To_Regexp
                (Raw_Repl, Delimiter);
            Validate : Regexp.Replacement_Validation_Status;
            Offset   : Natural := 0;
         begin
            if Compiled.Status /= Regexp.Compile_Ok then
               Append
                 (Diags,
                  Make
                    (Sedlib.Regexp_Adapter.Compile_Diagnostic_Code
                       (Compiled.Status),
                     Error,
                     Sedlib.Regexp_Adapter.Compile_Diagnostic_Domain
                       (Compiled.Status),
                     Span   => Span_At (Script, Start + 2, Expr_Last),
                     Detail =>
                       Sedlib.Regexp_Adapter.Compile_Status_Detail
                         (Compiled.Status)));
               return;
            end if;

            if Expr_Last >= Start + 2 then
               Last_Expression := Compiled.Expression;
               Has_Last_Expression := True;
            end if;

            if Mode /= Sedlib.Options.Extended_Mode
              and then
                Sedlib.Regexp_Adapter.Contains_Named_Capture_Reference
                  (Raw_Repl)
            then
               Append
                 (Diags,
                  Make
                    (Unsupported_Extension, Error, Semantic_Validation,
                     Span   => Span_At (Script, Expr_Last + 2, Repl_Last),
                     Detail =>
                       "named capture replacement syntax is extended"));
               return;
            end if;

            Regexp.Validate_Replacement
              (Compiled.Expression, Repl, Validate, Offset);
            if Validate /= Regexp.Replacement_Ok then
               declare
                  Error_Index : constant Natural :=
                    (if Repl_Last >= Expr_Last + 2
                     then Replacement_Error_Source_Index
                       (Raw_Repl, Delimiter, Offset, Expr_Last + 2)
                     else Expr_Last + 2);
               begin
                  Append
                    (Diags,
                     Make
                       (Sedlib.Regexp_Adapter
                          .Replacement_Validation_Diagnostic_Code (Validate),
                        Error,
                        Replacement_Compilation,
                        Span   => Span_At (Script, Error_Index, Error_Index),
                        Detail =>
                          Sedlib.Regexp_Adapter
                            .Replacement_Validation_Status_Detail
                            (Validate)));
               end;
               return;
            end if;

            Next := Repl_Last + 2;
            while Next <= Script'Last
              and then Script (Next) /= ';'
              and then Script (Next) /= ASCII.LF
              and then Script (Next) /= '}'
            loop
               case Script (Next) is
                  when 'g' =>
                     Global := True;
                  when 'p' =>
                     Print := True;
                  when 'i' | 'I' =>
                     if Mode /= Sedlib.Options.Extended_Mode then
                        Append
                          (Diags,
                           Make
                             (Unsupported_Extension, Error,
                              Semantic_Validation,
                              Span   => Span_At (Script, Next, Next),
                              Detail =>
                                "case-insensitive substitution flag is extended"));
                        return;
                     end if;

                     Case_Insensitive := True;
                  when '1' .. '9' =>
                     if Occurrence /= 0 then
                        Append
                          (Diags,
                           Make
                             (Conflicting_Substitution_Flags,
                              Error,
                              Script_Parsing,
                              Span   => Span_At (Script, Next, Next),
                              Detail => "duplicate occurrence flag"));
                        return;
                     end if;

                     while Next <= Script'Last
                       and then Script (Next) in '0' .. '9'
                     loop
                        declare
                           Digit : constant Natural :=
                             Character'Pos (Script (Next)) -
                             Character'Pos ('0');
                        begin
                           if Occurrence > (Natural'Last - Digit) / 10 then
                              Append
                                (Diags,
                                 Make
                                   (Numeric_Overflow, Error, Script_Parsing,
                                    Span   => Span_At (Script, Next, Next),
                                    Detail =>
                                      "substitution occurrence overflows Natural"));
                              return;
                           end if;

                           Occurrence := Occurrence * 10 + Digit;
                        end;
                        Next := Next + 1;
                     end loop;

                     if Occurrence = 0 then
                        Append
                          (Diags,
                           Make
                             (Invalid_Occurrence_Number,
                              Error,
                              Script_Parsing,
                              Span   => Span_At (Script, Next, Next),
                              Detail => "occurrence number must be positive"));
                        return;
                     end if;

                     Next := Next - 1;
                  when '0' =>
                     Append
                       (Diags,
                        Make
                          (Invalid_Occurrence_Number,
                           Error,
                           Script_Parsing,
                           Span   => Span_At (Script, Next, Next),
                           Detail => "occurrence number must be positive"));
                     return;
                  when 'w' =>
                     if not Allow_Resources then
                        Append
                          (Diags,
                           Make
                             (Unsupported_Command, Error, Semantic_Validation,
                              Span   => Span_At (Script, Next, Next),
                              Detail => "resource commands are disabled"));
                        return;
                     end if;

                     declare
                        First : Natural := Next + 1;
                        Last  : Natural;
                     begin
                        while First <= Script'Last
                          and then
                            (Script (First) = ' '
                             or else Script (First) = ASCII.HT)
                        loop
                           First := First + 1;
                        end loop;

                        Last := First;
                        while Last <= Script'Last
                          and then Script (Last) /= ';'
                          and then Script (Last) /= ASCII.LF
                          and then Script (Last) /= '}'
                        loop
                           Last := Last + 1;
                        end loop;

                        if Last = First then
                           Append
                             (Diags,
                              Make
                               (Invalid_Substitution_Flag,
                                Error,
                                Script_Parsing,
                                Span   => Span_At (Script, Next, Next),
                                Detail => "substitution w flag requires a resource name"));
                           return;
                        end if;

                        Has_Write := True;
                        Write_Name :=
                          Sedlib.Text.To_Text (Script (First .. Last - 1));
                        Next := Last - 1;
                     end;
                  when ' ' | ASCII.HT =>
                     null;
                  when others =>
                     Append
                       (Diags,
                        Make
                          (Invalid_Substitution_Flag, Error, Script_Parsing,
                           Span   => Span_At (Script, Next, Next),
                           Detail => "unsupported substitution flag"));
                     return;
               end case;
               Next := Next + 1;
            end loop;

            Sedlib.Programs.Append_Substitution
              (Target,
               Compiled.Expression,
               Sedlib.Text.To_Text (Repl),
               Global,
               Print,
               Case_Insensitive,
               Has_Address,
               Address,
               Occurrence,
               Has_Write,
               Write_Name);
         end;
      else
         Append
           (Diags,
            Make
              (Missing_Previous_Expression, Error, Semantic_Validation,
               Span   => Span_At (Script, Start + 2, Expr_Last),
               Detail => "empty regular expression has no previous expression"));
      end if;
   end Parse_Substitution;

   procedure Parse_Text_Command
     (Script      : String;
      Start       : Positive;
      Diags       : in out Diagnostic_List;
      Next        : out Natural;
      Target      : in out Sedlib.Programs.Program;
      Kind        : Sedlib.Programs.Operation_Kind;
      Has_Address : Boolean := False;
      Address     : Natural := 0;
      Limit       : Sedlib.Options.Compile_Limits)
   is
      First : Natural := Start + 1;
      Last  : Natural := Start;

      --  Collect the POSIX multiline operand of a, i and c.
      --
      --  POSIX writes the command as a backslash, a newline, and then one or
      --  more lines of text. Every embedded newline in the text is preceded by
      --  a backslash; any other backslash is removed and the character after
      --  it is taken literally. The text ends at the first newline that is not
      --  escaped, or at the end of the script.
      procedure Parse_Multiline_Operand (Text_First : Positive);

      ------------------------------
      -- Parse_Multiline_Operand --
      ------------------------------

      procedure Parse_Multiline_Operand (Text_First : Positive) is
         Buffer : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
         Index  : Natural := Text_First;
         Size   : Natural := 0;

         --  Append one literal character to the operand.
         procedure Emit (Item : Character);

         ----------
         -- Emit --
         ----------

         procedure Emit (Item : Character) is
         begin
            Buffer :=
              Sedlib.Text.To_Text (Sedlib.Text.To_String (Buffer) & Item);
            Size := Size + 1;
         end Emit;

      begin
         while Index <= Script'Last loop
            if Script (Index) = '\' then
               exit when Index = Script'Last;

               --  A backslash removes the special meaning of what follows,
               --  including a newline, which stays in the text.
               Emit (Script (Index + 1));
               Index := Index + 2;

            elsif Script (Index) = ASCII.LF then
               exit;

            else
               Emit (Script (Index));
               Index := Index + 1;
            end if;
         end loop;

         Next := Index;

         if Size > Limit.Text_Operand_Bytes then
            Append
              (Diags,
               Make
                 (Allocation_Limit_Exceeded, Error, Limit_Enforcement,
                  Limit   => Text_Operand_Bytes,
                  Actual  => Size,
                  Allowed => Limit.Text_Operand_Bytes,
                  Span    => Span_At (Script, Text_First, Index - 1),
                  Detail  => "text operand exceeds configured limit"));
            return;
         end if;

         Sedlib.Programs.Append_Text_Command
           (Target, Kind, Buffer, Has_Address, Address);
      end Parse_Multiline_Operand;

   begin
      while First <= Script'Last
        and then (Script (First) = ' ' or else Script (First) = ASCII.HT)
      loop
         First := First + 1;
      end loop;

      --  POSIX form: the operand is introduced by a backslash that ends the
      --  line, and the text begins on the next line.
      if First <= Script'Last and then Script (First) = '\' then
         if First = Script'Last then
            --  A backslash with nothing after it names no text at all.
            Next := First + 1;
            Append
              (Diags,
               Make
                 (Invalid_Text_Command, Error, Script_Parsing,
                  Span   => Span_At (Script, Start, First),
                  Detail => "text command requires an operand"));
            return;

         elsif Script (First + 1) = ASCII.LF then
            Parse_Multiline_Operand (First + 2);
            return;
         end if;
      end if;

      Last := First;
      while Last <= Script'Last
        and then Script (Last) /= ';'
        and then Script (Last) /= ASCII.LF
        and then Script (Last) /= '}'
      loop
         Last := Last + 1;
      end loop;

      Next := Last;
      if Last = First then
         Append
           (Diags,
            Make
              (Invalid_Text_Command, Error, Script_Parsing,
               Span   => Span_At (Script, Start, Start),
               Detail => "text command requires an operand"));
         return;
      end if;

      if Last - First > Limit.Text_Operand_Bytes then
         Append
           (Diags,
            Make
              (Allocation_Limit_Exceeded, Error, Limit_Enforcement,
               Limit   => Text_Operand_Bytes,
               Actual  => Last - First,
               Allowed => Limit.Text_Operand_Bytes,
               Span    => Span_At (Script, First, Last - 1),
               Detail  => "text operand exceeds configured limit"));
         return;
      end if;

      Sedlib.Programs.Append_Text_Command
        (Target,
         Kind,
         Sedlib.Text.To_Text (Script (First .. Last - 1)),
         Has_Address,
         Address);
   end Parse_Text_Command;

   procedure Parse_Transliteration
     (Script      : String;
      Start       : Positive;
      Diags       : in out Diagnostic_List;
      Next        : out Natural;
      Target      : in out Sedlib.Programs.Program;
      Mode        : Sedlib.Options.Text_Mode;
      Has_Address : Boolean := False;
      Address     : Natural := 0;
      Limit       : Sedlib.Options.Compile_Limits)
   is
      Delimiter : Character;
      Src_Last  : Natural := 0;
      Dst_Last  : Natural := 0;
      Table     : Sedlib.Programs.Byte_Translation_Table :=
        Sedlib.Transliteration.Identity_Table;
      Seen      : array (Sedlib.Programs.Byte_Value) of Boolean :=
        [others => False];
   begin
      Next := Start + 1;

      if Start = Script'Last then
         Append
           (Diags,
            Make
              (Invalid_Delimiter, Error, Script_Parsing,
               Span   => Span_At (Script, Start, Start),
               Detail => "transliteration command has no delimiter"));
         return;
      end if;

      Delimiter := Script (Start + 1);
      if Delimiter = ASCII.LF then
         Append
           (Diags,
            Make
              (Invalid_Delimiter, Error, Script_Parsing,
               Span   => Span_At (Script, Start + 1, Start + 1),
               Detail => "transliteration delimiter cannot be LF"));
         return;
      end if;

      for I in Start + 2 .. Script'Last loop
         if Script (I) = Delimiter and then Script (I - 1) /= '\' then
            Src_Last := I - 1;
            exit;
         end if;
      end loop;

      if Src_Last = 0 then
         Append
           (Diags,
            Make
              (Invalid_Transliteration, Error, Script_Parsing,
               Span   => Span_At (Script, Start + 2, Script'Last),
               Detail => "transliteration source is unterminated"));
         return;
      end if;

      if Src_Last >= Start + 2
        and then Src_Last - (Start + 2) + 1 > Limit.Text_Operand_Bytes
      then
         Append
           (Diags,
            Make
              (Allocation_Limit_Exceeded, Error, Limit_Enforcement,
               Limit   => Text_Operand_Bytes,
               Actual  => Src_Last - (Start + 2) + 1,
               Allowed => Limit.Text_Operand_Bytes,
               Span    => Span_At (Script, Start + 2, Src_Last),
               Detail  => "transliteration source exceeds configured limit"));
         return;
      end if;

      for I in Src_Last + 2 .. Script'Last loop
         if Script (I) = Delimiter and then Script (I - 1) /= '\' then
            Dst_Last := I - 1;
            exit;
         end if;
      end loop;

      if Dst_Last = 0 then
         Append
           (Diags,
            Make
              (Invalid_Transliteration, Error, Script_Parsing,
               Span   => Span_At (Script, Src_Last + 2, Script'Last),
               Detail => "transliteration destination is unterminated"));
         return;
      end if;

      if Dst_Last >= Src_Last + 2
        and then Dst_Last - (Src_Last + 2) + 1 > Limit.Text_Operand_Bytes
      then
         Append
           (Diags,
            Make
              (Allocation_Limit_Exceeded, Error, Limit_Enforcement,
               Limit   => Text_Operand_Bytes,
               Actual  => Dst_Last - (Src_Last + 2) + 1,
               Allowed => Limit.Text_Operand_Bytes,
               Span    => Span_At (Script, Src_Last + 2, Dst_Last),
               Detail  => "transliteration destination exceeds configured limit"));
         return;
      end if;

      declare
         Source_First : constant Natural := Start + 2;
         Dest_First   : constant Natural := Src_Last + 2;
         Source_Text   : constant String :=
           (if Src_Last >= Source_First
            then Script (Source_First .. Src_Last)
            else "");
         Dest_Text     : constant String :=
           (if Dst_Last >= Dest_First
            then Script (Dest_First .. Dst_Last)
            else "");
         Source_Len   : constant Natural :=
           (if Src_Last >= Source_First then Src_Last - Source_First + 1 else 0);
         Dest_Len     : constant Natural :=
           (if Dst_Last >= Dest_First then Dst_Last - Dest_First + 1 else 0);
      begin
         if Mode = Sedlib.Options.UTF8_Mode
           and then Sedlib.Text.Is_Valid_UTF8 (Source_Text)
           and then Sedlib.Text.Is_Valid_UTF8 (Dest_Text)
           and then Sedlib.Text.UTF8_Scalar_Count (Source_Text) /=
             Sedlib.Text.UTF8_Scalar_Count (Dest_Text)
         then
            Append
              (Diags,
               Make
                 (Transliteration_Length_Mismatch, Error, Semantic_Validation,
                  Span   => Span_At (Script, Source_First, Dst_Last),
                  Detail =>
                    "transliteration source and destination scalar counts differ"));
            return;
         elsif (Mode = Sedlib.Options.Byte_Mode
                  or else not Sedlib.Text.Is_Valid_UTF8 (Source_Text)
                  or else not Sedlib.Text.Is_Valid_UTF8 (Dest_Text))
           and then Source_Len /= Dest_Len
         then
            Append
              (Diags,
               Make
                 (Transliteration_Length_Mismatch, Error, Semantic_Validation,
                  Span   => Span_At (Script, Source_First, Dst_Last),
                  Detail =>
                    "transliteration source and destination byte counts differ"));
            return;
         elsif (Mode = Sedlib.Options.Byte_Mode
                  or else not Sedlib.Text.Is_Valid_UTF8 (Source_Text)
                  or else not Sedlib.Text.Is_Valid_UTF8 (Dest_Text))
           and then Source_Len > 0
         then
            for Offset in 0 .. Source_Len - 1 loop
               declare
                  Source_Byte : constant Sedlib.Programs.Byte_Value :=
                    Sedlib.Programs.Byte_Value
                      (Character'Pos (Script (Source_First + Offset)));
                  Dest_Byte : constant Sedlib.Programs.Byte_Value :=
                    Sedlib.Programs.Byte_Value
                      (Character'Pos (Script (Dest_First + Offset)));
               begin
                  if Seen (Source_Byte) then
                     Append
                       (Diags,
                        Make
                          (Invalid_Transliteration, Error, Semantic_Validation,
                           Span   => Span_At
                             (Script,
                              Source_First + Offset,
                              Source_First + Offset),
                           Detail => "duplicate transliteration source byte"));
                     return;
                  end if;

                  Seen (Source_Byte) := True;
                  Table (Source_Byte) := Dest_Byte;
               end;
            end loop;
         elsif Source_Len > 0 then
            declare
               Source_Index : Natural := Source_Text'First;
            begin
               while Source_Index <= Source_Text'Last loop
                  declare
                     Source_Length : constant Natural :=
                       Sedlib.Text.UTF8_Sequence_Length
                         (Source_Text, Source_Index);
                     Prior_Index : Natural := Source_Text'First;
                  begin
                     while Prior_Index < Source_Index loop
                        declare
                           Prior_Length : constant Natural :=
                             Sedlib.Text.UTF8_Sequence_Length
                               (Source_Text, Prior_Index);
                        begin
                           if Prior_Length = Source_Length
                             and then Source_Text
                               (Prior_Index .. Prior_Index + Prior_Length - 1) =
                                 Source_Text
                                   (Source_Index ..
                                      Source_Index + Source_Length - 1)
                           then
                              Append
                                (Diags,
                                 Make
                                   (Invalid_Transliteration,
                                    Error,
                                    Semantic_Validation,
                                    Span   => Span_At
                                      (Script,
                                       Source_First + Source_Index -
                                         Source_Text'First,
                                       Source_First + Source_Index -
                                         Source_Text'First + Source_Length - 1),
                                    Detail =>
                                      "duplicate transliteration source scalar"));
                              return;
                           end if;

                           Prior_Index := Prior_Index + Prior_Length;
                        end;
                     end loop;

                     Source_Index := Source_Index + Source_Length;
                  end;
               end loop;
            end;
         end if;
      end;

      Next := Dst_Last + 2;
      Sedlib.Programs.Append_Transliteration
        (Target,
         Table,
         Sedlib.Text.To_Text
           ((if Src_Last >= Start + 2 then Script (Start + 2 .. Src_Last) else "")),
         Sedlib.Text.To_Text
           ((if Dst_Last >= Src_Last + 2
             then Script (Src_Last + 2 .. Dst_Last)
             else "")),
         Has_Address,
         Address);
   end Parse_Transliteration;

   procedure Read_Operand
     (Script : String;
      Start  : Positive;
      First  : out Natural;
      Last   : out Natural;
      Next   : out Natural)
   is
   begin
      Sedlib.Parser.Read_Operand (Script, Start, First, Last, Next);
   end Read_Operand;

   function Find_Label
     (Labels : Label_Vectors.Vector;
      Name   : Sedlib.Text.Text_Value) return Natural is
   begin
      for Label of Labels loop
         if Label.Name = Name then
            return Label.Target;
         end if;
      end loop;

      return 0;
   end Find_Label;

   procedure Parse_Label
     (Script      : String;
      Start       : Positive;
      Diags       : in out Diagnostic_List;
      Next        : out Natural;
      Target      : Sedlib.Programs.Program;
      Labels      : in out Label_Vectors.Vector;
      Has_Address : Boolean := False;
      Negated     : Boolean := False;
      Max_Labels  : Natural := Natural'Last;
      Max_Length  : Natural := Natural'Last)
   is
      First : Natural;
      Last  : Natural;
      Name  : Sedlib.Text.Text_Value;
   begin
      Read_Operand (Script, Start, First, Last, Next);

      if Has_Address then
         Append
           (Diags,
            Make
              (Address_Not_Allowed, Error, Semantic_Validation,
               Span   => Span_At (Script, Start, Start),
               Detail => "labels do not allow addresses"));
         return;
      elsif Negated then
         Append
           (Diags,
            Make
              (Negation_Not_Allowed, Error, Semantic_Validation,
               Span   => Span_At (Script, Start, Start),
               Detail => "labels do not allow negation"));
         return;
      end if;

      if Last >= First and then Last - First + 1 > Max_Length then
         Append
           (Diags,
            Make
              (Invalid_Label, Error, Script_Parsing,
               Span    => Span_At (Script, First, Last),
               Limit   => Label_Length,
               Actual  => Last - First + 1,
               Allowed => Max_Length,
               Detail  => "label exceeds configured length limit"));
         return;
      elsif Last < First
        or else not Sedlib.Labels.Is_Valid (Script (First .. Last))
      then
         Append
           (Diags,
            Make
              (Invalid_Label, Error, Script_Parsing,
               Span   => Span_At (Script, First, Last),
               Detail => "invalid label"));
         return;
      end if;

      Name := Sedlib.Text.To_Text (Script (First .. Last));
      if Find_Label (Labels, Name) /= 0 then
         Append
           (Diags,
            Make
              (Duplicate_Label, Error, Semantic_Validation,
               Span   => Span_At (Script, First, Last),
               Detail => "duplicate label"));
         return;
      end if;

      if Natural (Labels.Length) >= Max_Labels then
         Append
           (Diags,
            Make
              (Allocation_Limit_Exceeded,
               Error,
               Limit_Enforcement,
               Span    => Span_At (Script, First, Last),
               Limit   => Label_Count,
               Actual  => Natural (Labels.Length) + 1,
               Allowed => Max_Labels,
               Detail  => "label count exceeds configured limit"));
         return;
      end if;

      Labels.Append
        (Label_Entry'
           (Name   => Name,
            Target => Sedlib.Programs.Instruction_Count (Target) + 1));
   end Parse_Label;

   procedure Parse_Branch
     (Script      : String;
      Start       : Positive;
      Diags       : in out Diagnostic_List;
      Next        : out Natural;
      Target      : in out Sedlib.Programs.Program;
      Pending     : in out Pending_Branch_Vectors.Vector;
      Kind        : Sedlib.Programs.Operation_Kind;
      Has_Address : Boolean := False;
      Address     : Natural := 0;
      Max_Length  : Natural := Natural'Last)
   is
      First : Natural;
      Last  : Natural;
   begin
      Read_Operand (Script, Start, First, Last, Next);
      Sedlib.Programs.Append_Branch (Target, Kind, 0, Has_Address, Address);

      if Last >= First then
         if Last - First + 1 > Max_Length then
            Append
              (Diags,
               Make
                 (Invalid_Label, Error, Script_Parsing,
                  Span    => Span_At (Script, First, Last),
                  Limit   => Label_Length,
                  Actual  => Last - First + 1,
                  Allowed => Max_Length,
                  Detail  => "branch target label exceeds configured length limit"));
            return;
         elsif not Sedlib.Labels.Is_Valid (Script (First .. Last)) then
            Append
              (Diags,
               Make
                 (Invalid_Label, Error, Script_Parsing,
                  Span   => Span_At (Script, First, Last),
                  Detail => "invalid branch target label"));
            return;
         end if;

         Pending.Append
           (Pending_Branch'
              (Name        => Sedlib.Text.To_Text (Script (First .. Last)),
               Instruction => Sedlib.Programs.Instruction_Count (Target),
               Span        => Span_At (Script, First, Last)));
      end if;
   end Parse_Branch;

   procedure Attach_Regexp_Address
     (Program    : in out Sedlib.Programs.Program;
      Expression : Regexp.Regexp)
   is
   begin
      if Sedlib.Programs.Instruction_Count (Program) > 0 then
         Sedlib.Programs.Set_Regexp_Address
           (Program, Sedlib.Programs.Instruction_Count (Program), Expression);
      end if;
   end Attach_Regexp_Address;

   procedure Attach_Final_Address
     (Program : in out Sedlib.Programs.Program)
   is
   begin
      if Sedlib.Programs.Instruction_Count (Program) > 0 then
         Sedlib.Programs.Set_Final_Address
           (Program, Sedlib.Programs.Instruction_Count (Program));
      end if;
   end Attach_Final_Address;

   procedure Attach_Zero_Address
     (Program : in out Sedlib.Programs.Program)
   is
   begin
      if Sedlib.Programs.Instruction_Count (Program) > 0 then
         Sedlib.Programs.Set_Zero_Address
           (Program, Sedlib.Programs.Instruction_Count (Program));
      end if;
   end Attach_Zero_Address;

   procedure Attach_Periodic_Address
     (Program : in out Sedlib.Programs.Program;
      First   : Natural;
      Step    : Positive)
   is
   begin
      if Sedlib.Programs.Instruction_Count (Program) > 0 then
         Sedlib.Programs.Set_Periodic_Address
           (Program, Sedlib.Programs.Instruction_Count (Program), First, Step);
      end if;
   end Attach_Periodic_Address;

   procedure Attach_Second_Address
     (Program : in out Sedlib.Programs.Program;
      Address : Sedlib.Addresses.Parsed_Address)
   is
      Index : constant Natural := Sedlib.Programs.Instruction_Count (Program);
   begin
      if Index = 0 then
         return;
      end if;

      case Address.Kind is
         when Sedlib.Programs.No_Address =>
            null;
         when Sedlib.Programs.Line_Address =>
            Sedlib.Programs.Set_Second_Numeric_Address
              (Program, Positive (Index), Address.Number);
         when Sedlib.Programs.Final_Record_Address =>
            Sedlib.Programs.Set_Second_Final_Address (Program, Positive (Index));
         when Sedlib.Programs.Regexp_Pattern_Address =>
            Sedlib.Programs.Set_Second_Regexp_Address
              (Program, Positive (Index), Address.Expression);
         when Sedlib.Programs.Relative_Count_Address =>
            Sedlib.Programs.Set_Second_Relative_Count_Address
              (Program, Positive (Index), Address.Number);
         when Sedlib.Programs.Next_Multiple_Address =>
            Sedlib.Programs.Set_Second_Next_Multiple_Address
              (Program, Positive (Index), Address.Number);
         when Sedlib.Programs.Zero_Address | Sedlib.Programs.Periodic_Address =>
            null;
      end case;
   end Attach_Second_Address;

   procedure Parse_Address
     (Script  : String;
      Index   : in out Natural;
      Diags   : in out Diagnostic_List;
      Mode    : Sedlib.Options.Language_Mode;
      Dialect : Sedlib.Options.Regexp_Dialect_Kind;
      Text_Mode : Sedlib.Options.Text_Mode;
      Limit   : Sedlib.Options.Compile_Limits;
      Address : out Sedlib.Addresses.Parsed_Address;
      Found   : out Boolean;
      Success : out Boolean;
      Has_Last_Expression : in out Boolean;
      Last_Expression     : in out Regexp.Regexp)
   is
      Address_Start : constant Natural := Index;
   begin
      Address := (Kind => Sedlib.Programs.No_Address, others => <>);
      Found := False;
      Success := True;

      if Index > Script'Last then
         return;
      end if;

      if Script (Index) in '0' .. '9' then
         Found := True;
         Address.Kind := Sedlib.Programs.Line_Address;
         while Index <= Script'Last and then Script (Index) in '0' .. '9' loop
            declare
               Digit : constant Natural :=
                 Character'Pos (Script (Index)) - Character'Pos ('0');
            begin
               if Address.Number > (Natural'Last - Digit) / 10 then
                  Append
                    (Diags,
                     Make
                       (Numeric_Overflow, Error, Script_Parsing,
                        Span   => Span_At (Script, Address_Start, Index),
                        Detail => "numeric address overflows Natural"));
                  Success := False;
                  return;
               end if;

               Address.Number := Address.Number * 10 + Digit;
            end;
            Index := Index + 1;
         end loop;

         if Index <= Script'Last and then Script (Index) = '~' then
            if Mode /= Sedlib.Options.Extended_Mode then
               declare
                  Span_Last : Natural := Index;
                  Next      : Natural := Index + 1;
               begin
                  while Next <= Script'Last
                    and then Script (Next) in '0' .. '9'
                  loop
                     Span_Last := Next;
                     Next := Next + 1;
                  end loop;

                  Append
                    (Diags,
                     Make
                       (Unsupported_Extension, Error, Semantic_Validation,
                        Span   => Span_At (Script, Address_Start, Span_Last),
                        Detail => "periodic addresses require extended mode"));
               end;
               Success := False;
               return;
            end if;

            Address.Kind := Sedlib.Programs.Periodic_Address;
            declare
               First : constant Natural := Address.Number;
            begin
               Address.Number := 0;
               Index := Index + 1;
               if Index > Script'Last or else Script (Index) not in '0' .. '9' then
                  Append
                    (Diags,
                     Make
                       (Invalid_Address, Error, Script_Parsing,
                        Span   => Span_At (Script, Address_Start, Index),
                        Detail => "periodic address requires a step"));
                  Success := False;
                  return;
               end if;

               while Index <= Script'Last
                 and then Script (Index) in '0' .. '9'
               loop
                  declare
                     Digit : constant Natural :=
                       Character'Pos (Script (Index)) - Character'Pos ('0');
                  begin
                     if Address.Number > (Natural'Last - Digit) / 10 then
                        Append
                          (Diags,
                           Make
                             (Numeric_Overflow, Error, Script_Parsing,
                              Span   => Span_At (Script, Address_Start, Index),
                              Detail => "periodic step overflows Natural"));
                        Success := False;
                        return;
                     end if;

                     Address.Number := Address.Number * 10 + Digit;
                  end;
                  Index := Index + 1;
               end loop;

               if Address.Number = 0 then
                  Append
                    (Diags,
                     Make
                       (Invalid_Address, Error, Script_Parsing,
                        Span   => Span_At (Script, Address_Start, Index - 1),
                        Detail => "periodic address step must be positive"));
                  Success := False;
                  return;
               end if;

               Address.Step := Address.Number;
               Address.Number := First;
            end;
         elsif Address.Number = 0
           and then Index <= Script'Last
           and then Script (Index) = ','
           and then Mode = Sedlib.Options.Extended_Mode
         then
            Address.Kind := Sedlib.Programs.Zero_Address;
         elsif Address.Number = 0 then
            Append
              (Diags,
               Make
                 (Invalid_Address, Error, Script_Parsing,
                  Span   => Span_At (Script, Address_Start, Index - 1),
                  Detail => "line address must be positive"));
            Success := False;
         end if;
      elsif Script (Index) = '$' then
         Found := True;
         Address.Kind := Sedlib.Programs.Final_Record_Address;
         Index := Index + 1;
      elsif Script (Index) = '+' or else Script (Index) = '~' then
         Found := True;
         if Mode /= Sedlib.Options.Extended_Mode then
            declare
               Span_Last : Natural := Index;
               Next      : Natural := Index + 1;
            begin
               while Next <= Script'Last
                 and then Script (Next) in '0' .. '9'
               loop
                  Span_Last := Next;
                  Next := Next + 1;
               end loop;

               Append
                 (Diags,
                  Make
                    (Unsupported_Extension, Error, Semantic_Validation,
                     Span   => Span_At (Script, Address_Start, Span_Last),
                     Detail => "relative range endings require extended mode"));
            end;
            Success := False;
            return;
         end if;

         if Script (Index) = '+' then
            Address.Kind := Sedlib.Programs.Relative_Count_Address;
         else
            Address.Kind := Sedlib.Programs.Next_Multiple_Address;
         end if;

         Index := Index + 1;
         if Index > Script'Last or else Script (Index) not in '0' .. '9' then
            Append
              (Diags,
               Make
                 (Invalid_Range, Error, Script_Parsing,
                  Span   => Span_At (Script, Address_Start, Address_Start),
                  Detail => "extended range ending requires a number"));
            Success := False;
            return;
         end if;

         while Index <= Script'Last and then Script (Index) in '0' .. '9' loop
            declare
               Digit : constant Natural :=
                 Character'Pos (Script (Index)) - Character'Pos ('0');
            begin
               if Address.Number > (Natural'Last - Digit) / 10 then
                  Append
                    (Diags,
                     Make
                       (Numeric_Overflow, Error, Script_Parsing,
                        Span   => Span_At (Script, Address_Start, Index),
                        Detail => "extended range number overflows Natural"));
                  Success := False;
                  return;
               end if;

               Address.Number := Address.Number * 10 + Digit;
            end;
            Index := Index + 1;
         end loop;

         if Address.Kind = Sedlib.Programs.Next_Multiple_Address
           and then Address.Number = 0
         then
            Append
              (Diags,
               Make
                 (Invalid_Range, Error, Script_Parsing,
                  Span   => Span_At (Script, Address_Start, Index - 1),
                  Detail => "~0 range ending is invalid"));
            Success := False;
         end if;
      elsif Script (Index) = '/' then
         Found := True;
         declare
            Expr_Last : Natural := 0;
            Closing   : constant Natural :=
              Expression_End (Script, Index + 1, '/');
         begin
            if Closing > 0 then
               Expr_Last := Closing - 1;
            end if;

            if Expr_Last = 0 then
               Append
                 (Diags,
                  Make
                    (Unterminated_Expression, Error, Script_Parsing,
                     Span   => Span_At (Script, Address_Start, Script'Last),
                     Detail => "regexp address is unterminated"));
               Success := False;
               return;
            elsif Expr_Last < Index + 1 then
               if Has_Last_Expression then
                  Address.Kind := Sedlib.Programs.Regexp_Pattern_Address;
                  Address.Expression := Last_Expression;
               else
                  Append
                    (Diags,
                     Make
                       (Missing_Previous_Expression, Error, Semantic_Validation,
                        Span   => Span_At (Script, Address_Start + 1, Expr_Last),
                        Detail => "empty regexp address has no previous expression"));
                  Success := False;
                  return;
               end if;
            else
               if Expr_Last - (Index + 1) + 1 > Limit.Expression_Bytes then
                  Append
                    (Diags,
                     Make
                       (Allocation_Limit_Exceeded, Error, Limit_Enforcement,
                        Limit   => Expression_Bytes,
                        Actual  => Expr_Last - (Index + 1) + 1,
                        Allowed => Limit.Expression_Bytes,
                        Span    => Span_At (Script, Index + 1, Expr_Last),
                        Detail  => "regexp address exceeds configured limit"));
                  Success := False;
                  return;
               end if;

               declare
                  Address_Pattern : constant String :=
                    Script (Index + 1 .. Expr_Last);

                  --  A basic-dialect script is POSIX sed, whose addresses are
                  --  basic regular expressions.
                  Engine_Pattern : constant String :=
                    (if Dialect = Sedlib.Options.Basic_Dialect
                     then Sedlib.Regexp_Adapter.Sed_Pattern_To_Regexp
                            (Address_Pattern)
                     else Address_Pattern);

                  Compiled : constant Regexp.Compile_Result :=
                    Regexp.Compile
                      (Engine_Pattern,
                       --  As for a substitution expression: the engine's own
                       --  defaults would otherwise be the binding limit.
                       Max_Pattern_Length => Positive'Max
                         (1, Limit.Expression_Bytes),
                       Max_States         => Positive'Max
                         (1, Limit.Expression_States),
                       Character_Mode =>
                         Sedlib.Regexp_Adapter.Character_Mode (Text_Mode));
               begin
                  if Compiled.Status /= Regexp.Compile_Ok then
                     Append
                       (Diags,
                        Make
                          (Sedlib.Regexp_Adapter.Compile_Diagnostic_Code
                             (Compiled.Status),
                           Error,
                           Sedlib.Regexp_Adapter.Compile_Diagnostic_Domain
                             (Compiled.Status),
                           Span   => Span_At (Script, Index + 1, Expr_Last),
                           Detail =>
                             Sedlib.Regexp_Adapter.Compile_Status_Detail
                             (Compiled.Status)));
                     Success := False;
                     return;
                  else
                     Address.Kind := Sedlib.Programs.Regexp_Pattern_Address;
                     Address.Expression := Compiled.Expression;
                     Last_Expression := Compiled.Expression;
                     Has_Last_Expression := True;
                  end if;
               end;
            end if;

            Index := Expr_Last + 2;
         end;
      end if;
   end Parse_Address;

   function Compile
     (Script  : String;
      Options : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options)
      return Compilation_Result
   is
      Diags : Diagnostic_List := Empty_List;
      Limit : constant Sedlib.Options.Compile_Limits :=
        Sedlib.Options.Limits (Options);
      I     : Natural := Script'First;
      Program : Sedlib.Programs.Program :=
        Sedlib.Compiler.Create_Program (Script, Options, Diags);
      Labels  : Label_Vectors.Vector := Label_Vectors.Empty_Vector;
      Pending : Pending_Branch_Vectors.Vector :=
        Pending_Branch_Vectors.Empty_Vector;
      Groups  : Group_Stack_Vectors.Vector := Group_Stack_Vectors.Empty_Vector;
      Has_Last_Expression : Boolean := False;
      Last_Expression     : Regexp.Regexp;
   begin
      if Script'Length > Limit.Script_Bytes then
         Append
           (Diags,
            Make
              (Allocation_Limit_Exceeded, Error, Limit_Enforcement,
               Detail  => "script exceeds configured byte limit",
               Limit   => Script_Bytes,
               Actual  => Script'Length,
               Allowed => Limit.Script_Bytes));
      end if;

      if Sedlib.Options.Text (Options) = Sedlib.Options.UTF8_Mode
        and then Sedlib.Options.UTF8_Policy (Options) =
          Sedlib.Options.Reject_Invalid_UTF8
        and then not Sedlib.Text.Is_Valid_UTF8 (Script)
      then
         declare
            Offset : constant Natural :=
              Sedlib.Text.First_Invalid_UTF8_Offset (Script);
            Index  : constant Natural := Script'First + Offset;
         begin
            Append
              (Diags,
               Make
                 (Invalid_UTF_8,
                  Error,
                  Script_Lexing,
                  Span   => Span_At (Script, Index, Index),
                  Detail => "script is not valid UTF-8"));
            return
              (Success => False,
               Program => Sedlib.Programs.Invalid_Program,
               Diags   => Diags);
         end;
      end if;

      while I <= Script'Last and then Length (Diags) < Limit.Diagnostic_Count loop
         --  Blanks before an address belong to no command. Skipping them only
         --  once the address had been parsed left an indented address
         --  unparsed: the address scanner saw a blank, reported no address,
         --  and the leading / of what followed was then read as a command.
         --  dc.sed indents the bodies of its blocks that way.
         while I < Script'Last
           and then (Script (I) = ' ' or else Script (I) = ASCII.HT)
         loop
            I := I + 1;
         end loop;

         declare
            C           : Character := Script (I);
            Has_Address : Boolean := False;
            Address     : Natural := 0;
            Has_Zero_Address : Boolean := False;
            Has_Final_Address : Boolean := False;
            Has_Regexp_Address : Boolean := False;
            Address_Expression : Regexp.Regexp;
            Has_Periodic_Address : Boolean := False;
            Periodic_First : Natural := 0;
            Periodic_Step  : Positive := 1;
            First_Address : Sedlib.Addresses.Parsed_Address;
            Second_Address : Sedlib.Addresses.Parsed_Address;
            First_Address_Start : constant Natural := I;
            Second_Address_Start : Natural := 0;
            Address_Found : Boolean := False;
            Address_Success : Boolean := True;
            Has_Range : Boolean := False;
            Negated : Boolean := False;
            Command_Start_Count : Natural := 0;
         begin
            Parse_Address
              (Script, I, Diags, Sedlib.Options.Mode (Options),
               Sedlib.Options.Regexp_Dialect (Options),
               Sedlib.Options.Text (Options), Limit, First_Address,
               Address_Found, Address_Success,
               Has_Last_Expression, Last_Expression);
            if not Address_Success then
               exit;
            elsif Address_Found then
               case First_Address.Kind is
                  when Sedlib.Programs.Line_Address =>
                     Has_Address := True;
                     Address := First_Address.Number;
                  when Sedlib.Programs.Zero_Address =>
                     Has_Zero_Address := True;
                  when Sedlib.Programs.Final_Record_Address =>
                     Has_Final_Address := True;
                  when Sedlib.Programs.Regexp_Pattern_Address =>
                     Has_Regexp_Address := True;
                     Address_Expression := First_Address.Expression;
                  when Sedlib.Programs.Periodic_Address =>
                     Has_Periodic_Address := True;
                     Periodic_First := First_Address.Number;
                     Periodic_Step := Positive (First_Address.Step);
                  when Sedlib.Programs.Relative_Count_Address
                     | Sedlib.Programs.Next_Multiple_Address =>
                     Append
                       (Diags,
                        Make
                          (Invalid_Address, Error, Script_Parsing,
                           Span   => Span_At
                             (Script, First_Address_Start,
                              (if I > First_Address_Start
                               then I - 1
                               else First_Address_Start)),
                           Detail => "relative address form is only valid as a range ending"));
                  when Sedlib.Programs.No_Address =>
                     null;
               end case;

               if I <= Script'Last and then Script (I) = ',' then
                  Has_Range := True;
                  I := I + 1;
                  Second_Address_Start := I;
                  Parse_Address
                    (Script, I, Diags, Sedlib.Options.Mode (Options),
                     Sedlib.Options.Regexp_Dialect (Options),
                     Sedlib.Options.Text (Options), Limit, Second_Address,
                     Address_Found, Address_Success,
                     Has_Last_Expression, Last_Expression);
                  if not Address_Success then
                     exit;
                  elsif not Address_Found then
                     Append
                       (Diags,
                        Make
                          (Invalid_Range, Error, Script_Parsing,
                           Span   => Span_At (Script, I, I),
                           Detail => "range is missing second address"));
                     exit;
                  elsif First_Address.Kind = Sedlib.Programs.Zero_Address
                    and then Second_Address.Kind /=
                      Sedlib.Programs.Regexp_Pattern_Address
                  then
                     Append
                       (Diags,
                        Make
                          (Invalid_Range, Error, Script_Parsing,
                           Span   => Span_At
                             (Script, Second_Address_Start,
                              (if I > Second_Address_Start
                               then I - 1
                               else Second_Address_Start)),
                           Detail => "0 address is only valid in 0,/regexp/ ranges"));
                     exit;
                  elsif Second_Address.Kind = Sedlib.Programs.Zero_Address
                    or else Second_Address.Kind = Sedlib.Programs.Periodic_Address
                  then
                     Append
                       (Diags,
                        Make
                          (Invalid_Range, Error, Script_Parsing,
                           Span   => Span_At
                             (Script, Second_Address_Start,
                              (if I > Second_Address_Start
                               then I - 1
                               else Second_Address_Start)),
                           Detail => "invalid second address kind for range"));
                     exit;
                  end if;
               end if;

               if I > Script'Last then
                  Append
                    (Diags,
                     Make
                      (Unexpected_End_Of_Script, Error, Script_Parsing,
                        Span   => Span_At (Script, Script'Last + 1, Script'Last + 1),
                        Detail => "address has no command"));
                  exit;
               end if;

               C := Script (I);
            end if;

            --  POSIX allows blanks between an address and what follows it.
            --  Real scripts use them to line commands up under their
            --  addresses, so rejecting them turns ordinary formatting into a
            --  syntax error. The negation may be spaced away from both the
            --  address and the command, so blanks are skipped on either side
            --  of it.
            while (C = ' ' or else C = ASCII.HT)
              and then I < Script'Last
            loop
               I := I + 1;
               C := Script (I);
            end loop;

            if C = '!' then
               Negated := True;
               I := I + 1;
               if I > Script'Last then
                  Append
                    (Diags,
                     Make
                      (Unexpected_End_Of_Script, Error, Script_Parsing,
                        Span   => Span_At (Script, Script'Last + 1, Script'Last + 1),
                        Detail => "negation has no command"));
                  exit;
               end if;

               C := Script (I);
            end if;

            while (C = ' ' or else C = ASCII.HT)
              and then I < Script'Last
            loop
               I := I + 1;
               C := Script (I);
            end loop;

            Command_Start_Count :=
              Sedlib.Programs.Instruction_Count (Program);

            if C = ' ' or else C = ASCII.HT or else C = ASCII.LF
              or else C = ';'
            then
               if Negated then
                  Append
                    (Diags,
                     Make
                      (Unexpected_End_Of_Script, Error, Script_Parsing,
                       Span   => Span_At (Script, I, I),
                       Detail => "negation has no command"));
               elsif Has_Address or else Has_Final_Address
                 or else Has_Regexp_Address or else Has_Zero_Address
                 or else Has_Periodic_Address
               then
                  Append
                    (Diags,
                     Make
                       (Invalid_Address, Error, Script_Parsing,
                        Span   => Span_At (Script, I, I),
                        Detail => "numeric address has no command"));
               end if;
               null;
            elsif C = '#' then
               if Has_Address or else Has_Final_Address
                 or else Has_Regexp_Address or else Has_Zero_Address
                 or else Has_Periodic_Address or else Has_Range
               then
                  Append
                    (Diags,
                     Make
                       (Address_Not_Allowed, Error, Semantic_Validation,
                        Span   => Span_At (Script, I, I),
                        Detail => "comments do not allow addresses"));
               elsif Negated then
                  Append
                    (Diags,
                     Make
                       (Negation_Not_Allowed, Error, Semantic_Validation,
                        Span   => Span_At (Script, I, I),
                        Detail => "comments do not allow negation"));
               end if;

               while I <= Script'Last and then Script (I) /= ASCII.LF loop
                  I := I + 1;
               end loop;
            elsif C = ':' then
               Parse_Label
                 (Script,
                  Positive (I),
                  Diags,
                  I,
                  Program,
                  Labels,
                  Has_Address or else Has_Final_Address or else Has_Regexp_Address
                    or else Has_Zero_Address or else Has_Periodic_Address,
                  Negated,
                  Limit.Label_Count,
                  Limit.Label_Length);
               if I <= Script'Last and then Script (I) in ';' | ASCII.LF then
                  null;
               else
                  I := I - 1;
               end if;
            elsif C = '{' then
               Sedlib.Programs.Append_Branch
                 (Program,
                  Sedlib.Programs.Group_Guard,
                  0,
                  Has_Address,
                  Address);
               if Natural (Groups.Length) >= Limit.Group_Depth then
                  Append
                    (Diags,
                     Make
                       (Allocation_Limit_Exceeded,
                        Error,
                        Limit_Enforcement,
                        Limit   => Group_Depth,
                        Actual  => Natural (Groups.Length) + 1,
                        Allowed => Limit.Group_Depth,
                        Span    => Span_At (Script, I, I),
                        Detail  => "command-group depth exceeds configured limit"));
               end if;
               Groups.Append
                 (Group_Entry'
                    (Instruction => Sedlib.Programs.Instruction_Count (Program),
                     Span        => Span_At (Script, I, I)));

               --  A command group takes an address like any other command.
               --  Without this the guard would carry no address at all, so
               --  /re/{...} would run on every line and /re/!{...} on none.
               if Has_Regexp_Address
                 and then Sedlib.Programs.Instruction_Count (Program) >
                   Command_Start_Count
               then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = '}' then
               if Has_Address or else Has_Final_Address
                 or else Has_Regexp_Address or else Has_Zero_Address
                 or else Has_Periodic_Address
               then
                  Append
                    (Diags,
                     Make
                       (Address_Not_Allowed, Error, Semantic_Validation,
                        Span   => Span_At (Script, I, I),
                        Detail => "command-group end does not allow addresses"));
               elsif Negated then
                  Append
                    (Diags,
                     Make
                       (Negation_Not_Allowed, Error, Semantic_Validation,
                        Span   => Span_At (Script, I, I),
                        Detail => "command-group end does not allow negation"));
                  if not Groups.Is_Empty then
                     declare
                        Open_Group : constant Group_Entry :=
                          Groups.Last_Element;
                     begin
                        Groups.Delete_Last;
                        Sedlib.Programs.Set_Branch_Target
                          (Program,
                           Open_Group.Instruction,
                           Sedlib.Programs.Instruction_Count (Program) + 1);
                     end;
                  end if;
               elsif Groups.Is_Empty then
                  Append
                    (Diags,
                     Make
                       (Unexpected_Command_Group_End,
                        Error,
                        Script_Parsing,
                        Span   => Span_At (Script, I, I),
                        Detail => "command group has no matching opening brace"));
               else
                  declare
                     Open_Group : constant Group_Entry :=
                       Groups.Last_Element;
                  begin
                     Groups.Delete_Last;
                     Sedlib.Programs.Set_Branch_Target
                       (Program,
                        Open_Group.Instruction,
                        Sedlib.Programs.Instruction_Count (Program) + 1);
                  end;
               end if;
            elsif not Sedlib.Commands.Is_Known
              (C, Sedlib.Options.Mode (Options))
            then
               if Sedlib.Commands.Is_Extended_Command (C) then
                  Append
                    (Diags,
                     Make
                       (Unsupported_Extension, Error, Semantic_Validation,
                        Span   => Span_At (Script, I, I),
                        Detail => "extended command used in portable mode"));
               else
                  Append
                    (Diags,
                     Make
                       (Unknown_Command, Error, Script_Parsing,
                        Span   => Span_At (Script, I, I),
                        Detail => "unknown command"));
               end if;
            elsif C = 'p' then
               Sedlib.Programs.Append_Command
                 (Program, Sedlib.Programs.Print_Pattern, Has_Address, Address);
               if Has_Regexp_Address
                 and then Sedlib.Programs.Instruction_Count (Program) >
                   Command_Start_Count
               then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'P' then
               Sedlib.Programs.Append_Command
                 (Program, Sedlib.Programs.Print_First_Line, Has_Address, Address);
               if Has_Regexp_Address
                 and then Sedlib.Programs.Instruction_Count (Program) >
                   Command_Start_Count
               then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'd' then
               Sedlib.Programs.Append_Command
                 (Program, Sedlib.Programs.Delete_Pattern, Has_Address, Address);
               if Has_Regexp_Address
                 and then Sedlib.Programs.Instruction_Count (Program) >
                   Command_Start_Count
               then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'D' then
               Sedlib.Programs.Append_Command
                 (Program, Sedlib.Programs.Delete_First_Line, Has_Address, Address);
               if Has_Regexp_Address
                 and then Sedlib.Programs.Instruction_Count (Program) >
                   Command_Start_Count
               then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'N' then
               Sedlib.Programs.Append_Command
                 (Program, Sedlib.Programs.Append_Next_Record, Has_Address, Address);
               if Has_Regexp_Address
                 and then Sedlib.Programs.Instruction_Count (Program) >
                   Command_Start_Count
               then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'n' then
               Sedlib.Programs.Append_Command
                 (Program, Sedlib.Programs.Read_Next_Record, Has_Address, Address);
               if Has_Regexp_Address
                 and then Sedlib.Programs.Instruction_Count (Program) >
                   Command_Start_Count
               then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'q' then
               Sedlib.Programs.Append_Command
                 (Program, Sedlib.Programs.Quit_With_Output, Has_Address, Address);
               if Has_Regexp_Address
                 and then Sedlib.Programs.Instruction_Count (Program) >
                   Command_Start_Count
               then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'Q' then
               Sedlib.Programs.Append_Command
                 (Program, Sedlib.Programs.Quit_Without_Output, Has_Address, Address);
               if Has_Regexp_Address
                 and then Sedlib.Programs.Instruction_Count (Program) >
                   Command_Start_Count
               then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = '=' then
               Sedlib.Programs.Append_Command
                 (Program, Sedlib.Programs.Print_Line_Number, Has_Address, Address);
               if Has_Regexp_Address then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'l' then
               Sedlib.Programs.Append_Command
                 (Program, Sedlib.Programs.List_Pattern, Has_Address, Address);
               if Has_Regexp_Address then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'a' then
               Parse_Text_Command
                 (Script,
                  Positive (I),
                  Diags,
                  I,
                  Program,
                  Sedlib.Programs.Append_Text,
                  Has_Address,
                  Address,
                  Limit);
               if I <= Script'Last and then Script (I) in ';' | ASCII.LF then
                  null;
               else
                  I := I - 1;
               end if;
               if Has_Regexp_Address then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'i' then
               Parse_Text_Command
                 (Script,
                  Positive (I),
                  Diags,
                  I,
                  Program,
                  Sedlib.Programs.Insert_Text,
                  Has_Address,
                  Address,
                  Limit);
               if I <= Script'Last and then Script (I) in ';' | ASCII.LF then
                  null;
               else
                  I := I - 1;
               end if;
               if Has_Regexp_Address then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'c' then
               Parse_Text_Command
                 (Script,
                  Positive (I),
                  Diags,
                  I,
                  Program,
                  Sedlib.Programs.Change_Text,
                  Has_Address,
                  Address,
                  Limit);
               if I <= Script'Last and then Script (I) in ';' | ASCII.LF then
                  null;
               else
                  I := I - 1;
               end if;
               if Has_Regexp_Address then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'r' then
               if Sedlib.Options.Resource_Policy (Options) =
                 Sedlib.Options.Reject_Resource_Commands
               then
                  Append
                    (Diags,
                     Make
                       (Unsupported_Command, Error, Semantic_Validation,
                        Span   => Span_At (Script, I, I),
                        Detail => "resource commands are disabled"));
                  declare
                     First : Natural;
                     Last  : Natural;
                  begin
                     Read_Operand (Script, Positive (I), First, Last, I);
                  end;
               else
                  Parse_Text_Command
                    (Script,
                     Positive (I),
                     Diags,
                     I,
                     Program,
                     Sedlib.Programs.Resource_Read,
                     Has_Address,
                     Address,
                     Limit);
               end if;
               if I <= Script'Last and then Script (I) in ';' | ASCII.LF then
                  null;
               else
                  I := I - 1;
               end if;
               if Has_Regexp_Address then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'w' then
               if Sedlib.Options.Resource_Policy (Options) =
                 Sedlib.Options.Reject_Resource_Commands
               then
                  Append
                    (Diags,
                     Make
                       (Unsupported_Command, Error, Semantic_Validation,
                        Span   => Span_At (Script, I, I),
                        Detail => "resource commands are disabled"));
                  declare
                     First : Natural;
                     Last  : Natural;
                  begin
                     Read_Operand (Script, Positive (I), First, Last, I);
                  end;
               else
                  Parse_Text_Command
                    (Script,
                     Positive (I),
                     Diags,
                     I,
                     Program,
                     Sedlib.Programs.Resource_Write,
                     Has_Address,
                     Address,
                     Limit);
               end if;
               if I <= Script'Last and then Script (I) in ';' | ASCII.LF then
                  null;
               else
                  I := I - 1;
               end if;
               if Has_Regexp_Address then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'R' then
               if Sedlib.Options.Resource_Policy (Options) =
                 Sedlib.Options.Reject_Resource_Commands
               then
                  Append
                    (Diags,
                     Make
                       (Unsupported_Command, Error, Semantic_Validation,
                        Span   => Span_At (Script, I, I),
                        Detail => "resource commands are disabled"));
                  declare
                     First : Natural;
                     Last  : Natural;
                  begin
                     Read_Operand (Script, Positive (I), First, Last, I);
                  end;
               else
                  Parse_Text_Command
                    (Script,
                     Positive (I),
                     Diags,
                     I,
                     Program,
                     Sedlib.Programs.Resource_Read_Record,
                     Has_Address,
                     Address,
                     Limit);
               end if;
               if I <= Script'Last and then Script (I) in ';' | ASCII.LF then
                  null;
               else
                  I := I - 1;
               end if;
               if Has_Regexp_Address then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'W' then
               if Sedlib.Options.Resource_Policy (Options) =
                 Sedlib.Options.Reject_Resource_Commands
               then
                  Append
                    (Diags,
                     Make
                       (Unsupported_Command, Error, Semantic_Validation,
                        Span   => Span_At (Script, I, I),
                        Detail => "resource commands are disabled"));
                  declare
                     First : Natural;
                     Last  : Natural;
                  begin
                     Read_Operand (Script, Positive (I), First, Last, I);
                  end;
               else
                  Parse_Text_Command
                    (Script,
                     Positive (I),
                     Diags,
                     I,
                     Program,
                     Sedlib.Programs.Resource_Write_First_Line,
                     Has_Address,
                     Address,
                     Limit);
               end if;
               if I <= Script'Last and then Script (I) in ';' | ASCII.LF then
                  null;
               else
                  I := I - 1;
               end if;
               if Has_Regexp_Address then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'h' then
               Sedlib.Programs.Append_Command
                 (Program, Sedlib.Programs.Copy_To_Hold, Has_Address, Address);
               if Has_Regexp_Address then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'H' then
               Sedlib.Programs.Append_Command
                 (Program, Sedlib.Programs.Append_To_Hold, Has_Address, Address);
               if Has_Regexp_Address then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'g' then
               Sedlib.Programs.Append_Command
                 (Program, Sedlib.Programs.Copy_From_Hold, Has_Address, Address);
               if Has_Regexp_Address then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'G' then
               Sedlib.Programs.Append_Command
                 (Program, Sedlib.Programs.Append_From_Hold, Has_Address, Address);
               if Has_Regexp_Address then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'x' then
               Sedlib.Programs.Append_Command
                 (Program, Sedlib.Programs.Exchange_Spaces, Has_Address, Address);
               if Has_Regexp_Address then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'b' then
               Parse_Branch
                 (Script,
                  Positive (I),
                  Diags,
                  I,
                  Program,
                  Pending,
                  Sedlib.Programs.Branch,
                  Has_Address,
                  Address,
                  Limit.Label_Length);
               if I <= Script'Last and then Script (I) in ';' | ASCII.LF then
                  null;
               else
                  I := I - 1;
               end if;
               if Has_Regexp_Address then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 't' then
               Parse_Branch
                 (Script,
                  Positive (I),
                  Diags,
                  I,
                  Program,
                  Pending,
                  Sedlib.Programs.Branch_If_Substituted,
                  Has_Address,
                  Address,
                  Limit.Label_Length);
               if I <= Script'Last and then Script (I) in ';' | ASCII.LF then
                  null;
               else
                  I := I - 1;
               end if;
               if Has_Regexp_Address then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'T' then
               Parse_Branch
                 (Script,
                  Positive (I),
                  Diags,
                  I,
                  Program,
                  Pending,
                  Sedlib.Programs.Branch_If_Not_Substituted,
                  Has_Address,
                  Address,
                  Limit.Label_Length);
               if I <= Script'Last and then Script (I) in ';' | ASCII.LF then
                  null;
               else
                  I := I - 1;
               end if;
               if Has_Regexp_Address then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 'y' then
               Parse_Transliteration
                 (Script,
                  Positive (I),
                  Diags,
                  I,
                  Program,
                  Sedlib.Options.Text (Options),
                  Has_Address,
                  Address,
                  Limit);
               if I <= Script'Last and then Script (I) in ';' | ASCII.LF then
                  null;
               else
                  I := I - 1;
               end if;
               if Has_Regexp_Address then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            elsif C = 's' then
               Parse_Substitution
                 (Script,
                  Positive (I),
                  Diags,
                  I,
                  Program,
                  Sedlib.Options.Mode (Options),
                  Sedlib.Options.Regexp_Dialect (Options),
                  Sedlib.Options.Text (Options),
                  Has_Address,
                  Address,
                  Has_Last_Expression,
                  Last_Expression,
                  Limit,
                  Sedlib.Options.Resource_Policy (Options) =
                    Sedlib.Options.Allow_Resource_Commands);
               if I <= Script'Last and then Script (I) in ';' | ASCII.LF then
                  null;
               else
                  I := I - 1;
               end if;
               if Has_Regexp_Address
                 and then Sedlib.Programs.Instruction_Count (Program) >
                   Command_Start_Count
               then
                  Attach_Regexp_Address (Program, Address_Expression);
               end if;
            else
               Append
                 (Diags,
                  Make
                     (Unsupported_Command, Error, Semantic_Validation,
                     Span   => Span_At (Script, I, I),
                     Detail => "recognized command has no compiler mapping"));
            end if;

            if Has_Final_Address
              and then Sedlib.Programs.Instruction_Count (Program) >
                Command_Start_Count
            then
               Attach_Final_Address (Program);
            end if;

            if Has_Zero_Address
              and then Sedlib.Programs.Instruction_Count (Program) >
                Command_Start_Count
            then
               Attach_Zero_Address (Program);
            end if;

            if Has_Periodic_Address
              and then Sedlib.Programs.Instruction_Count (Program) >
                Command_Start_Count
            then
               Attach_Periodic_Address
                 (Program, Periodic_First, Periodic_Step);
            end if;

            if Has_Range
              and then Sedlib.Programs.Instruction_Count (Program) >
                Command_Start_Count
            then
               Attach_Second_Address (Program, Second_Address);
            end if;

            if Negated
              and then Sedlib.Programs.Instruction_Count (Program) >
                Command_Start_Count
            then
               Sedlib.Programs.Set_Negated
                 (Program, Sedlib.Programs.Instruction_Count (Program));
            end if;

            if Sedlib.Programs.Instruction_Count (Program) >
              Command_Start_Count
              and then Sedlib.Programs.Instruction_Count (Program) >
                Limit.Command_Count
            then
               Append
                 (Diags,
                  Make
                    (Allocation_Limit_Exceeded,
                     Error,
                     Limit_Enforcement,
                     Span    => Span_At (Script, I, I),
                     Limit   => Command_Count,
                     Actual  => Sedlib.Programs.Instruction_Count (Program),
                     Allowed => Limit.Command_Count,
                     Detail  => "command count exceeds configured limit"));
            end if;
         end;
         I := I + 1;
      end loop;

      for Branch of Pending loop
         declare
            Target : constant Natural := Find_Label (Labels, Branch.Name);
         begin
            if Target = 0 then
               Append
                 (Diags,
                  Make
                    (Undefined_Label, Error, Semantic_Validation,
                     Span   => Branch.Span,
                     Detail => "undefined branch target"));
            else
               Sedlib.Programs.Set_Branch_Target
                 (Program, Branch.Instruction, Target);
            end if;
         end;
      end loop;

      if not Groups.Is_Empty then
         Append
           (Diags,
            Make
              (Unclosed_Command_Group,
               Error,
               Script_Parsing,
               Span   =>
                 (if Groups.Is_Empty then No_Source_Span else Groups.First_Element.Span),
               Detail => "command group is missing a closing brace"));
      end if;

      if Length (Diags) >= Limit.Diagnostic_Count then
         Append
           (Diags,
            Make
              (Compilation_Diagnostic_Limit_Reached,
               Error,
               Limit_Enforcement,
               Detail => "compilation diagnostic limit reached"));
      end if;

      Sort_By_Source (Diags);

      if Has_Errors (Diags) then
         return (Success => False, Program => Sedlib.Programs.Invalid_Program, Diags => Diags);
      end if;

      return
        (Success => True,
         Program =>
           Program,
         Diags => Diags);
   end Compile;

   function Succeeded (Result : Compilation_Result) return Boolean is
   begin
      return Result.Success;
   end Succeeded;

   function Diagnostics (Result : Compilation_Result)
      return Sedlib.Diagnostics.Diagnostic_List is
   begin
      return Result.Diags;
   end Diagnostics;

   function Compiled_Program (Result : Compilation_Result)
      return Sedlib.Programs.Program is
   begin
      return Result.Program;
   end Compiled_Program;
end Sedlib.Compilation;
