with Ada.Exceptions;
with Ada.Containers.Indefinite_Vectors;
with Ada.Finalization;
with GNAT.Strings;
with Regexp;
with Sedlib.Addresses;
with Sedlib.Bounded_Buffers;
with Sedlib.Control_Flow;
with Sedlib.Event_Queues;
with Sedlib.Execution_Contexts;
with Sedlib.Internal_Text;
with Sedlib.Pattern_Spaces;
with Sedlib.Regexp_Adapter;
with Sedlib.Resource_Operations;
with Sedlib.Substitution;

package body Sedlib.Execution is
   use Sedlib.Diagnostics;
   use type Sedlib.Options.Callback_Exception_Policy;
   use type Sedlib.Options.Invalid_UTF8_Policy;
   use type Sedlib.Options.Resource_Preflight_Policy;
   use type Sedlib.Options.Text_Mode;
   use type Sedlib.Output.Output_Event;
   use type Sedlib.Output.Sink_Status;
   use type Sedlib.Programs.Compiled_Address_Kind;
   use type Sedlib.Programs.Operation_Kind;
   use type Sedlib.Regexp_Adapter.Match_Failure_Kind;
   use type Sedlib.Regexp_Adapter.Replacement_Failure_Kind;
   use type Sedlib.Resources.Provider_Status;
   use type Regexp.Match_Status;
   use type Regexp.Replace_Status;

   --  Heap-backed scratch storage for substitution output.
   --
   --  The output of a substitution is bounded by the pattern-space limit,
   --  which an embedder may legitimately set high. Holding that buffer on the
   --  stack would turn a large limit into a stack overflow instead of the
   --  structured limit diagnostic this package promises, so the storage is
   --  allocated on the heap and released by finalization on every exit path,
   --  including the early returns inside the execution loop.
   type Scratch_Buffer (Size : Natural) is
     new Ada.Finalization.Limited_Controlled with record
        Data : GNAT.Strings.String_Access := null;
     end record;

   overriding procedure Initialize (Self : in out Scratch_Buffer);
   overriding procedure Finalize (Self : in out Scratch_Buffer);

   --  Upper bound on the bytes one substitution can produce.
   --
   --  A global substitution can insert the replacement at every position of
   --  the pattern space as well as between characters, so the worst case is
   --  the input plus one replacement per position. The bound is capped by the
   --  pattern-space limit; below the cap it is a true worst case, so a buffer
   --  of this size can only be too small when the limit itself is reached.
   function Substitution_Output_Bound
     (Input_Length : Natural;
      Replacement_Length : Natural;
      Limit : Natural) return Natural;

   ----------------
   -- Initialize --
   ----------------

   overriding procedure Initialize (Self : in out Scratch_Buffer) is
   begin
      Self.Data := new String (1 .. Self.Size);
   end Initialize;

   --------------
   -- Finalize --
   --------------

   overriding procedure Finalize (Self : in out Scratch_Buffer) is
   begin
      GNAT.Strings.Free (Self.Data);
   end Finalize;

   -------------------------------
   -- Substitution_Output_Bound --
   -------------------------------

   function Substitution_Output_Bound
     (Input_Length : Natural;
      Replacement_Length : Natural;
      Limit : Natural) return Natural
   is
      Headroom : constant := 64;

      Worst : constant Long_Long_Integer :=
        Long_Long_Integer (Input_Length)
        + (Long_Long_Integer (Input_Length) + 1)
          * Long_Long_Integer (Replacement_Length)
        + Headroom;
   begin
      if Worst >= Long_Long_Integer (Limit) then
         return Limit;
      end if;

      return Natural (Worst);
   end Substitution_Output_Bound;

   protected Execution_Gate is
      entry Enter;
      procedure Leave;
   private
      Busy : Boolean := False;
   end Execution_Gate;

   protected body Execution_Gate is
      entry Enter when not Busy is
      begin
         Busy := True;
      end Enter;

      procedure Leave is
      begin
         Busy := False;
      end Leave;
   end Execution_Gate;

   type Execution_Guard is new Ada.Finalization.Limited_Controlled with null record;

   overriding procedure Initialize (Guard : in out Execution_Guard);
   overriding procedure Finalize (Guard : in out Execution_Guard);

   overriding procedure Initialize (Guard : in out Execution_Guard) is
      pragma Unreferenced (Guard);
   begin
      Execution_Gate.Enter;
   end Initialize;

   overriding procedure Finalize (Guard : in out Execution_Guard) is
      pragma Unreferenced (Guard);
   begin
      Execution_Gate.Leave;
   end Finalize;

   function Emit_Checked
     (Sink   : in out Sedlib.Output.Event_Sink'Class;
      Event  : Sedlib.Output.Output_Event;
      Limits : Sedlib.Options.Execution_Limits;
      Stats  : in out Execution_Statistics;
      Diags  : in out Diagnostic_List;
      Cancellation : access Cancellation_Source'Class := null) return Boolean
   is
      Bytes : constant Natural := Sedlib.Event_Queues.Event_Size (Event);
      Reply : Sedlib.Output.Sink_Result;
   begin
      if Stats.Output_Events_Emitted >= Limits.Output_Events then
         Append
           (Diags,
            Make
              (Output_Limit_Exceeded, Error, Limit_Enforcement,
               Limit   => Output_Event_Count,
               Actual  => Stats.Output_Events_Emitted + 1,
               Allowed => Limits.Output_Events));
         return False;
      end if;

      if Bytes > Limits.Output_Bytes - Stats.Output_Bytes_Emitted then
         Append
           (Diags,
            Make
              (Output_Limit_Exceeded, Error, Limit_Enforcement,
               Limit   => Output_Bytes,
               Actual  => Stats.Output_Bytes_Emitted,
               Allowed => Limits.Output_Bytes));
         return False;
      end if;

      if Cancellation /= null and then Cancellation.Is_Cancelled then
         Append
           (Diags,
            Make
              (Sedlib.Diagnostics.Cancelled,
               Information,
               Sedlib.Diagnostics.Cancellation));
         return False;
      end if;

      begin
         Reply := Sink.Emit (Event);
      exception
         when Occurrence : others =>
            declare
               Diag : Diagnostic :=
                 Make
                   (Output_Write_Failed,
                    Error,
                    Output_Processing,
                    Detail => Ada.Exceptions.Exception_Name (Occurrence));
            begin
               Diag.Input_Line := Event.Input_Line;
               Diag.Source_Name := Event.Source_Name;
               Append (Diags, Diag);
            end;
            return False;
      end;

      if Reply.Status = Sedlib.Output.Rejected then
         declare
            Diag : Diagnostic := Reply.Diagnostic;
         begin
            Diag.Input_Line := Event.Input_Line;
            Diag.Source_Name := Event.Source_Name;
            Append (Diags, Diag);
         end;
         return False;
      end if;

      Stats.Output_Events_Emitted := Stats.Output_Events_Emitted + 1;
      Stats.Output_Bytes_Emitted := Stats.Output_Bytes_Emitted + Bytes;
      return True;
   end Emit_Checked;

   function Emit_Text
     (Sink           : in out Sedlib.Output.Event_Sink'Class;
      Kind           : Sedlib.Output.Event_Kind;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean;
      Line           : Natural;
      Source_Name    : Sedlib.Text.Text_Value;
      Limits         : Sedlib.Options.Execution_Limits;
      Stats          : in out Execution_Statistics;
      Diags          : in out Diagnostic_List;
      Cancellation   : access Cancellation_Source'Class := null) return Boolean
   is
      Event : constant Sedlib.Output.Output_Event :=
        (Kind           => Kind,
         Text           => Text,
         Has_Terminator => Has_Terminator,
         Input_Line     => Line,
         Source_Name    => Source_Name);
   begin
      return Emit_Checked (Sink, Event, Limits, Stats, Diags, Cancellation);
   end Emit_Text;

   function Flush_Pending
     (Sink    : in out Sedlib.Output.Event_Sink'Class;
      Pending : in out Sedlib.Event_Queues.Event_Vectors.Vector;
      Pending_Bytes : in out Natural;
      Limits  : Sedlib.Options.Execution_Limits;
      Stats   : in out Execution_Statistics;
      Diags   : in out Diagnostic_List;
      Cancellation : access Cancellation_Source'Class := null) return Boolean is
   begin
      for Event of Pending loop
         if not Emit_Checked
           (Sink, Event, Limits, Stats, Diags, Cancellation)
         then
            return False;
         end if;
      end loop;

      Pending.Clear;
      Pending_Bytes := 0;
      return True;
   end Flush_Pending;

   procedure Execute
     (Program      : Sedlib.Programs.Program;
      Source       : in out Sedlib.Input.Record_Source'Class;
      Sink         : in out Sedlib.Output.Event_Sink'Class;
      Options      : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result       : out Execution_Result;
      Resources    : access Sedlib.Resources.Resource_Provider'Class := null;
      Cancellation : access Cancellation_Source'Class := null)
   is
      Guard : Execution_Guard;
      pragma Unreferenced (Guard);
      Program_Snapshot : constant Sedlib.Programs.Program := Program;
      Diags  : Diagnostic_List := Empty_List;
      Stats  : Execution_Statistics := (others => <>);
      Limits : constant Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Options);
      Read_Result : Sedlib.Input.Read_Result;
      Lookahead   : Sedlib.Input.Read_Result;
      Have_Lookahead : Boolean := False;
      Current_Is_Final : Boolean := False;
      Line        : Natural := Sedlib.Execution_Contexts.Initial_Line_Number;
      Pattern     : Sedlib.Text.Text_Value;
      Pattern_Terminated : Boolean := False;
      Pattern_Source_Name : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Hold        : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      --  The hold space starts as an empty but newline-terminated line.
      --
      --  The terminator travels with each space, so h, g, G, H and x carry it
      --  along with the text they move. That is the right model, but it makes
      --  the hold space's starting value observable: a cycle that moves an
      --  untouched hold space into the pattern space prints what that value
      --  says. An empty line is what sed is defined to hold there, which is
      --  why "sed G" double-spaces a file rather than leaving it unchanged.
      Hold_Terminated : Boolean := True;
      Deleted     : Boolean := False;
      PC          : Positive :=
        Sedlib.Execution_Contexts.Initial_Program_Counter;
      Next_PC     : Positive :=
        Sedlib.Execution_Contexts.Initial_Program_Counter;
      Pending     : Sedlib.Event_Queues.Event_Vectors.Vector :=
        Sedlib.Event_Queues.Event_Vectors.Empty_Vector;
      Pending_Bytes : Natural := 0;
      Substitution_Succeeded : Boolean := False;
      Branches_This_Cycle : Natural := 0;
      Instructions_This_Cycle : Natural := 0;
      Input_Record_Failure_Termination : Termination_Reason := Limit_Exceeded;
      Range_Active : Sedlib.Execution_Contexts.Boolean_Vectors.Vector :=
        Sedlib.Execution_Contexts.Boolean_Vectors.Empty_Vector;
      Range_Start_Line : Sedlib.Execution_Contexts.Natural_Vectors.Vector :=
        Sedlib.Execution_Contexts.Natural_Vectors.Empty_Vector;

      function Read_Source return Sedlib.Input.Read_Result is
      begin
         return Source.Read;
      exception
         when Occurrence : others =>
            if Sedlib.Options.Callback_Policy (Options) =
              Sedlib.Options.Propagate_Callback_Exceptions
            then
               Ada.Exceptions.Reraise_Occurrence (Occurrence);
            end if;

            return
              (Status     => Sedlib.Input.Read_Failed,
               Item       => <>,
               Diagnostic =>
                 Make
                   (Input_Read_Failed,
                    Error,
                    Input_Processing,
                    Detail => Ada.Exceptions.Exception_Name (Occurrence)));
      end Read_Source;

      function Consume_Next_Record return Sedlib.Input.Read_Result is
         Next : Sedlib.Input.Read_Result;
      begin
         if Have_Lookahead then
            Next := Lookahead;
            Have_Lookahead := False;
            return Next;
         else
            return Read_Source;
         end if;
      end Consume_Next_Record;

      function Establish_Lookahead return Boolean is
      begin
         Lookahead := Read_Source;
         case Lookahead.Status is
            when Sedlib.Input.Record_Available =>
               Have_Lookahead := True;
               Current_Is_Final := False;
               return True;

            when Sedlib.Input.End_Of_Input =>
               Have_Lookahead := False;
               Current_Is_Final := True;
               return True;

            when Sedlib.Input.Read_Failed =>
               Have_Lookahead := False;
               Current_Is_Final := False;
               Append (Diags, Lookahead.Diagnostic);
               return False;
         end case;
      end Establish_Lookahead;

      function Input_Record_Within_Limit
        (Item : Sedlib.Input.Input_Record) return Boolean
      is
         Bytes : constant Natural := Sedlib.Text.Length (Item.Text);
      begin
         Input_Record_Failure_Termination := Limit_Exceeded;
         if Bytes > Limits.Input_Record_Bytes then
            Append
              (Diags,
               Make
                 (Input_Record_Limit_Exceeded,
                  Error,
                  Limit_Enforcement,
                  Limit   => Input_Record_Bytes,
                  Actual  => Bytes,
                  Allowed => Limits.Input_Record_Bytes));
            return False;
         end if;

         if Sedlib.Options.Text (Options) = Sedlib.Options.UTF8_Mode
           and then Sedlib.Options.UTF8_Policy (Options) =
             Sedlib.Options.Reject_Invalid_UTF8
           and then not Sedlib.Text.Is_Valid_UTF8
             (Sedlib.Text.To_String (Item.Text))
         then
            declare
               Offset : constant Natural :=
                 Sedlib.Text.First_Invalid_UTF8_Offset
                   (Sedlib.Text.To_String (Item.Text));
               Diag : Diagnostic :=
                 Make
                   (Invalid_UTF_8,
                    Error,
                    Input_Processing,
                    Actual => Offset,
                    Detail =>
                      "input record is not valid UTF-8 at byte offset"
                      & Natural'Image (Offset));
            begin
               Diag.Input_Line := Line + 1;
               Diag.Source_Name := Item.Source_Name;
               Append (Diags, Diag);
               Input_Record_Failure_Termination := Input_Failure;
               return False;
            end;
         end if;

         return True;
      end Input_Record_Within_Limit;

      function Regexp_Options
        (Case_Insensitive : Boolean := False) return Regexp.Match_Options
      is
      begin
         return
           (Case_Sensitive => not Case_Insensitive,
            Character_Mode =>
              Sedlib.Regexp_Adapter.Character_Mode
                (Sedlib.Programs.Program_Text_Mode (Program_Snapshot)),
            Multiline_Anchors  =>
              Sedlib.Options.Multiline_Anchors (Options),
            Dot_Matches_Newline =>
              Sedlib.Options.Dot_Matches_Newline (Options),
            Max_Steps          => Limits.Regexp_Steps,
            others         => <>);
      end Regexp_Options;

      function Next_Search_Position
        (Text : String; Found : Regexp.Match_Result) return Natural
      is
      begin
         if Found.Last >= Found.First then
            return Found.Last + 1;
         elsif Sedlib.Programs.Program_Text_Mode (Program_Snapshot) =
             Sedlib.Options.UTF8_Mode
           and then Found.First in 1 .. Text'Length
         then
            declare
               Length : constant Natural :=
                 Sedlib.Text.UTF8_Sequence_Length
                   (Text, Text'First + Found.First - 1);
            begin
               return Found.First + Natural'Max (1, Length);
            end;
         else
            return Found.First + 1;
         end if;
      end Next_Search_Position;

      procedure Fail_Regexp_Address
        (Status      : Regexp.Match_Status;
         Failed      : out Boolean;
         Termination : out Termination_Reason)
      is
         Failure : constant Sedlib.Regexp_Adapter.Match_Failure_Kind :=
           Sedlib.Regexp_Adapter.Match_Failure (Status);
      begin
         Failed := True;
         if Failure = Sedlib.Regexp_Adapter.Match_Regexp_Limit_Failure then
            Append
              (Diags,
               Make
                 (Sedlib.Regexp_Adapter.Match_Diagnostic_Code (Failure),
                  Error,
                  Sedlib.Regexp_Adapter.Match_Diagnostic_Domain (Failure),
                  Limit => Sedlib.Regexp_Adapter.Match_Limit_Kind (Failure)));
            Termination := Limit_Exceeded;
         else
            Append
              (Diags,
               Make
                 (Sedlib.Regexp_Adapter.Match_Diagnostic_Code (Failure),
                  Error,
                  Sedlib.Regexp_Adapter.Match_Diagnostic_Domain (Failure),
                  Detail =>
                    Sedlib.Regexp_Adapter.Match_Status_Detail (Status)));
            Termination := Execution_Failure;
         end if;
      end Fail_Regexp_Address;

      procedure Evaluate_Address
        (Index       : Positive;
         Use_Second  : Boolean;
         Matched     : out Boolean;
         Failed      : out Boolean;
         Termination : out Termination_Reason)
      is
         Kind : constant Sedlib.Programs.Compiled_Address_Kind :=
           (if Use_Second
            then Sedlib.Programs.Second_Address_Kind (Program_Snapshot, Index)
            else Sedlib.Programs.First_Address_Kind (Program_Snapshot, Index));
      begin
         Matched := False;
         Failed := False;
         Termination := Execution_Failure;

         case Kind is
            when Sedlib.Programs.No_Address =>
               Matched := True;

            when Sedlib.Programs.Line_Address =>
               if Use_Second then
                  Matched :=
                    Sedlib.Addresses.Matches_Line
                      (Line,
                       Sedlib.Programs.Second_Numeric_Address
                         (Program_Snapshot, Index),
                       Use_Second);
               else
                  Matched :=
                    Sedlib.Addresses.Matches_Line
                      (Line,
                       Sedlib.Programs.Numeric_Address (Program_Snapshot, Index),
                       Use_Second);
               end if;

               if Matched then
                  Stats.Address_Matches := Stats.Address_Matches + 1;
               end if;

            when Sedlib.Programs.Zero_Address =>
               Matched := False;

            when Sedlib.Programs.Final_Record_Address =>
               Matched := Current_Is_Final;
               if Matched then
                  Stats.Address_Matches := Stats.Address_Matches + 1;
               end if;

            when Sedlib.Programs.Regexp_Pattern_Address =>
               declare
                  Found : constant Regexp.Match_Result :=
                    Regexp.Find_First
                      ((if Use_Second
                        then Sedlib.Programs.Second_Regexp_Address
                          (Program_Snapshot, Index)
                        else Sedlib.Programs.Regexp_Address (Program_Snapshot, Index)),
                       Sedlib.Text.To_String (Pattern),
                       Regexp_Options);
               begin
                  case Found.Status is
                     when Regexp.Match_Ok =>
                        Matched := True;
                        Stats.Address_Matches := Stats.Address_Matches + 1;
                     when Regexp.No_Match =>
                        Matched := False;
                     when Regexp.Match_Limit_Exceeded | Regexp.Invalid_Regexp =>
                        Fail_Regexp_Address
                          (Found.Status, Failed, Termination);
                  end case;
               end;

            when Sedlib.Programs.Periodic_Address =>
               declare
                  First : constant Natural :=
                    Sedlib.Programs.Periodic_First (Program_Snapshot, Index);
                  Step : constant Positive :=
                    Sedlib.Programs.Periodic_Step (Program_Snapshot, Index);
               begin
                  Matched :=
                    Sedlib.Addresses.Matches_Periodic (Line, First, Step);
                  if Matched then
                     Stats.Address_Matches := Stats.Address_Matches + 1;
                  end if;
               end;

            when Sedlib.Programs.Relative_Count_Address =>
               declare
                  Start_Line : constant Natural :=
                    Range_Start_Line.Element (Index);
                  Offset : constant Natural :=
                    Sedlib.Programs.Second_Numeric_Address (Program_Snapshot, Index);
                  Overflowed : Boolean := False;
               begin
                  Sedlib.Addresses.Matches_Relative_End
                    (Line, Start_Line, Offset, Matched, Overflowed);

                  if Overflowed then
                     Failed := True;
                     Termination := Execution_Failure;
                     Append
                       (Diags,
                        Make
                          (Numeric_Overflow,
                           Error,
                           Command_Execution,
                           Detail => "relative range ending overflows line number"));
                  elsif Matched then
                     Stats.Address_Matches := Stats.Address_Matches + 1;
                  end if;
               end;

            when Sedlib.Programs.Next_Multiple_Address =>
               declare
                  Start_Line : constant Natural :=
                    Range_Start_Line.Element (Index);
                  Step : constant Natural :=
                    Sedlib.Programs.Second_Numeric_Address (Program_Snapshot, Index);
               begin
                  Matched :=
                    Sedlib.Addresses.Matches_Next_Multiple_End
                      (Line, Start_Line, Step);
                  if Matched then
                     Stats.Address_Matches := Stats.Address_Matches + 1;
                  end if;
               end;
         end case;
      end Evaluate_Address;

      function Missing_Resource_Provider return Execution_Result is
      begin
         Append
           (Diags,
            Make
              (Resource_Provider_Missing,
               Error,
               Resource_Access,
               Detail => "resource command selected without provider"));
         return
           (Succeeded   => False,
            Termination => Resource_Failure,
            Diagnostics => Diags,
            Statistics  => Stats);
      end Missing_Resource_Provider;

      function Needs_Resource_Provider return Boolean is
      begin
         for Index in 1 .. Sedlib.Programs.Instruction_Count (Program_Snapshot) loop
            case Sedlib.Programs.Kind (Program_Snapshot, Index) is
               when Sedlib.Programs.Resource_Read
                  | Sedlib.Programs.Resource_Read_Record
                  | Sedlib.Programs.Resource_Write
                  | Sedlib.Programs.Resource_Write_First_Line =>
                  return True;

               when Sedlib.Programs.Substitute =>
                  if Sedlib.Programs.Substitution_Has_Write (Program_Snapshot, Index) then
                     return True;
                  end if;

               when others =>
                  null;
            end case;
         end loop;

         return False;
      end Needs_Resource_Provider;

      function Resource_Failure_Result
        (Reply : Sedlib.Resources.Resource_Result;
         Code  : Diagnostic_Code) return Execution_Result
      is
      begin
         if Reply.Status = Sedlib.Resources.Resource_Success then
            Append
              (Diags,
               Make
                 (Code, Error, Resource_Access,
                  Detail => "resource provider operation failed"));
         else
            Append (Diags, Reply.Diagnostic);
         end if;

         return
           (Succeeded   => False,
            Termination => Resource_Failure,
            Diagnostics => Diags,
            Statistics  => Stats);
      end Resource_Failure_Result;

      function Cancelled_Result return Execution_Result is
      begin
         Append
           (Diags,
            Make
              (Sedlib.Diagnostics.Cancelled,
               Information,
               Sedlib.Diagnostics.Cancellation));
         return
           (Succeeded   => False,
            Termination => Cancelled,
            Diagnostics => Diags,
            Statistics  => Stats);
      end Cancelled_Result;

      function Output_Termination return Termination_Reason is
      begin
         for Index in 1 .. Length (Diags) loop
            case Element (Diags, Index).Code is
               when Sedlib.Diagnostics.Cancelled =>
                  return Cancelled;
               when Output_Limit_Exceeded | Pending_Output_Limit_Exceeded =>
                  return Limit_Exceeded;
               when others =>
                  null;
            end case;
         end loop;

         return Output_Failure;
      end Output_Termination;

      function Flush_Open_Change_Ranges return Boolean is
      begin
         for Index in 1 .. Sedlib.Programs.Instruction_Count (Program_Snapshot) loop
            if Range_Active.Element (Index)
              and then Sedlib.Programs.Kind (Program_Snapshot, Index) =
                Sedlib.Programs.Change_Text
            then
               if not Emit_Text
                 (Sink,
                  Sedlib.Output.Changed_Text,
                  Sedlib.Programs.Text_Operand (Program_Snapshot, Index),
                  True,
                  Line,
                  Pattern_Source_Name,
                  Limits,
                  Stats,
                  Diags,
                  Cancellation)
               then
                  return False;
               end if;

               Range_Active.Replace_Element (Index, False);
            end if;
         end loop;

         return True;
      end Flush_Open_Change_Ranges;
   begin
      if not Sedlib.Programs.Is_Valid (Program_Snapshot) then
         Append
           (Diags,
            Make
              (Program_Not_Executable, Error, Program_Validation,
               Detail => "default or failed Program value cannot execute"));
         Result :=
           (Succeeded   => False,
            Termination => Invalid_Program,
            Diagnostics => Diags,
            Statistics  => Stats);
         return;
      end if;

      if Sedlib.Programs.Program_Text_Mode (Program_Snapshot) /= Sedlib.Options.Text (Options) then
         Append
           (Diags,
            Make
              (Program_Not_Executable, Error, Program_Validation,
               Detail => "execution text mode does not match compiled Program"));
         Result :=
           (Succeeded   => False,
            Termination => Invalid_Program,
            Diagnostics => Diags,
            Statistics  => Stats);
         return;
      end if;

      Sedlib.Execution_Contexts.Initialize_Range_State
        (Program_Snapshot, Range_Active, Range_Start_Line);

      if Resources = null
        and then Sedlib.Options.Resource_Preflight (Options) =
          Sedlib.Options.Fail_At_Preflight
        and then Needs_Resource_Provider
      then
         Result := Missing_Resource_Provider;
         return;
      end if;

      loop
         if Cancellation /= null and then Cancellation.Is_Cancelled then
            Result := Cancelled_Result;
            return;
         end if;

         Read_Result := Consume_Next_Record;
         case Read_Result.Status is
            when Sedlib.Input.End_Of_Input =>
               if not Flush_Open_Change_Ranges then
                  Result :=
                    (Succeeded   => False,
                     Termination => Output_Termination,
                     Diagnostics => Diags,
                     Statistics  => Stats);
                  return;
               end if;

               Result :=
                 (Succeeded   => True,
                  Termination => Completed_Input,
                  Diagnostics => Diags,
                  Statistics  => Stats);
               return;
            when Sedlib.Input.Read_Failed =>
               Append (Diags, Read_Result.Diagnostic);
               Result :=
                 (Succeeded   => False,
                  Termination => Input_Failure,
                  Diagnostics => Diags,
                  Statistics  => Stats);
               return;
            when Sedlib.Input.Record_Available =>
               null;
         end case;

         if not Input_Record_Within_Limit (Read_Result.Item) then
            Result :=
              (Succeeded   => False,
               Termination => Input_Record_Failure_Termination,
               Diagnostics => Diags,
               Statistics  => Stats);
            return;
         end if;

         if Stats.Input_Records_Read >= Limits.Input_Records then
            Append
              (Diags,
               Make
                 (Input_Record_Limit_Exceeded, Error, Limit_Enforcement,
                  Limit   => Input_Record_Count,
                  Actual  => Stats.Input_Records_Read + 1,
                  Allowed => Limits.Input_Records));
            Result :=
              (Succeeded   => False,
               Termination => Limit_Exceeded,
               Diagnostics => Diags,
               Statistics  => Stats);
            return;
         end if;

         if Stats.Cycles_Completed >= Limits.Cycles then
            Append
              (Diags,
               Make
                 (Instruction_Limit_Exceeded, Error, Limit_Enforcement,
                  Limit   => Cycle_Count,
                  Actual  => Stats.Cycles_Completed + 1,
                  Allowed => Limits.Cycles));
            Result :=
              (Succeeded   => False,
               Termination => Limit_Exceeded,
               Diagnostics => Diags,
               Statistics  => Stats);
            return;
         end if;

         Line := Line + 1;
         Deleted := False;
         Pending.Clear;
         Pending_Bytes := 0;
         Substitution_Succeeded := False;
         Branches_This_Cycle := 0;
         Instructions_This_Cycle := 0;
         Pattern := Read_Result.Item.Text;
         Pattern_Terminated := Read_Result.Item.Has_Terminator;
         Pattern_Source_Name := Read_Result.Item.Source_Name;
         Stats.Input_Records_Read := Stats.Input_Records_Read + 1;
         Stats.Cycles_Completed := Stats.Cycles_Completed + 1;
         Stats.Max_Pattern_Space_Bytes :=
           Natural'Max
             (Stats.Max_Pattern_Space_Bytes,
              Sedlib.Text.Length (Pattern));

         if not Establish_Lookahead then
            Result :=
              (Succeeded   => False,
               Termination => Input_Failure,
               Diagnostics => Diags,
               Statistics  => Stats);
            return;
         end if;

         PC := 1;
         while PC <= Sedlib.Programs.Instruction_Count (Program_Snapshot) loop
            if Cancellation /= null and then Cancellation.Is_Cancelled then
               Result := Cancelled_Result;
               return;
            end if;

            if Stats.Instructions_Executed >= Limits.Total_Instructions then
               Append
                 (Diags,
                  Make
                    (Instruction_Limit_Exceeded, Error, Limit_Enforcement,
                     Limit   => Total_Instruction_Count,
                     Actual  => Stats.Instructions_Executed + 1,
                     Allowed => Limits.Total_Instructions));
               Result :=
                 (Succeeded   => False,
                  Termination => Limit_Exceeded,
                  Diagnostics => Diags,
                  Statistics  => Stats);
               return;
            end if;

            if Instructions_This_Cycle >= Limits.Instructions_Per_Cycle then
               Append
                 (Diags,
                  Make
                    (Instruction_Limit_Exceeded, Error, Limit_Enforcement,
                     Limit   => Instructions_Per_Cycle,
                     Actual  => Instructions_This_Cycle + 1,
                     Allowed => Limits.Instructions_Per_Cycle));
               Result :=
                 (Succeeded   => False,
                  Termination => Limit_Exceeded,
                  Diagnostics => Diags,
                  Statistics  => Stats);
               return;
            end if;

            Stats.Instructions_Executed := Stats.Instructions_Executed + 1;
            Instructions_This_Cycle := Instructions_This_Cycle + 1;
            Next_PC := PC + 1;

            declare
               Selected : Boolean := True;
               Failed_Selection : Boolean := False;
               Selection_Termination : Termination_Reason := Execution_Failure;
               Start_Matched : Boolean := False;
               End_Matched : Boolean := False;
               Range_Ended : Boolean := False;
            begin
               if Sedlib.Programs.Second_Address_Kind (Program_Snapshot, PC) /=
                 Sedlib.Programs.No_Address
               then
                  if Range_Active.Element (PC) then
                     Selected := True;
                     Evaluate_Address
                       (PC, True, End_Matched, Failed_Selection,
                        Selection_Termination);
                     if Failed_Selection then
                        Result :=
                          (Succeeded   => False,
                           Termination => Selection_Termination,
                           Diagnostics => Diags,
                           Statistics  => Stats);
                        return;
                     elsif End_Matched then
                        Range_Active.Replace_Element (PC, False);
                        Range_Ended := True;
                     end if;
                  else
                     Evaluate_Address
                       (PC, False, Start_Matched, Failed_Selection,
                        Selection_Termination);
                     if Failed_Selection then
                        Result :=
                          (Succeeded   => False,
                           Termination => Selection_Termination,
                           Diagnostics => Diags,
                           Statistics  => Stats);
                        return;
                     end if;

                     Selected := Start_Matched;
                     if Start_Matched then
                        Range_Active.Replace_Element (PC, True);
                        Range_Start_Line.Replace_Element (PC, Line);
                        if Sedlib.Programs.Second_Address_Kind (Program_Snapshot, PC) /=
                          Sedlib.Programs.Regexp_Pattern_Address
                        then
                           Evaluate_Address
                             (PC, True, End_Matched, Failed_Selection,
                              Selection_Termination);
                           if Failed_Selection then
                              Result :=
                                (Succeeded   => False,
                                 Termination => Selection_Termination,
                                 Diagnostics => Diags,
                                 Statistics  => Stats);
                              return;
                           elsif End_Matched then
                              Range_Active.Replace_Element (PC, False);
                              Range_Ended := True;
                           end if;
                        end if;
                     end if;
                  end if;
               else
                  Evaluate_Address
                    (PC, False, Selected, Failed_Selection,
                     Selection_Termination);
                  if Failed_Selection then
                     Result :=
                       (Succeeded   => False,
                        Termination => Selection_Termination,
                        Diagnostics => Diags,
                        Statistics  => Stats);
                     return;
                  end if;
               end if;

               if Sedlib.Programs.Is_Negated (Program_Snapshot, PC) then
                  Selected := not Selected;
               end if;

               if Selected then
                  case Sedlib.Programs.Kind (Program_Snapshot, PC) is
                     when Sedlib.Programs.No_Operation =>
                        null;

                     when Sedlib.Programs.Group_Guard =>
                        null;

                     when Sedlib.Programs.Print_Pattern =>
                        if not Emit_Text
                          (Sink,
                           Sedlib.Output.Explicit_Print,
                           Pattern,
                           Pattern_Terminated,
                           Line,
                           Pattern_Source_Name,
                           Limits,
                           Stats,
                           Diags,
                           Cancellation)
                        then
                           Result :=
                             (Succeeded   => False,
                              Termination => Output_Termination,
                              Diagnostics => Diags,
                              Statistics  => Stats);
                           return;
                        end if;

                     when Sedlib.Programs.Print_First_Line =>
                        declare
                           First_Text : Sedlib.Text.Text_Value;
                           First_Terminated : Boolean := False;
                        begin
                           Sedlib.Pattern_Spaces.First_Logical_Line
                             (Pattern,
                              Pattern_Terminated,
                              First_Text,
                              First_Terminated);

                           if not Emit_Text
                             (Sink,
                              Sedlib.Output.First_Line_Print,
                              First_Text,
                              First_Terminated,
                              Line,
                              Pattern_Source_Name,
                              Limits,
                              Stats,
                              Diags,
                              Cancellation)
                           then
                              Result :=
                                (Succeeded   => False,
                                 Termination => Output_Termination,
                                 Diagnostics => Diags,
                                 Statistics  => Stats);
                              return;
                           end if;
                        end;

                     when Sedlib.Programs.Delete_Pattern =>
                        Deleted := True;
                        exit;

                     when Sedlib.Programs.Delete_First_Line =>
                        if not Sedlib.Pattern_Spaces.Has_Internal_LF (Pattern) then
                           Deleted := True;
                           exit;
                        end if;

                        Pattern :=
                          Sedlib.Pattern_Spaces.Delete_Through_First_LF (Pattern);
                        Next_PC := 1;

                        Stats.Max_Pattern_Space_Bytes :=
                          Natural'Max
                            (Stats.Max_Pattern_Space_Bytes,
                             Sedlib.Text.Length (Pattern));

                     when Sedlib.Programs.Quit_With_Output =>
                        if Sedlib.Options.Automatic_Output (Options) then
                           if not Emit_Text
                             (Sink,
                              Sedlib.Output.Automatic_Print,
                              Pattern,
                              Pattern_Terminated,
                              Line,
                              Pattern_Source_Name,
                              Limits,
                              Stats,
                              Diags,
                              Cancellation)
                           then
                              Result :=
                                (Succeeded   => False,
                                 Termination => Output_Termination,
                                 Diagnostics => Diags,
                                 Statistics  => Stats);
                              return;
                           end if;
                        end if;

                        if not Flush_Pending
                          (Sink, Pending, Pending_Bytes, Limits, Stats, Diags,
                           Cancellation)
                        then
                           Result :=
                             (Succeeded   => False,
                              Termination => Output_Termination,
                              Diagnostics => Diags,
                              Statistics  => Stats);
                           return;
                        end if;

                        Result :=
                          (Succeeded   => True,
                           Termination => Quit_Command,
                           Diagnostics => Diags,
                           Statistics  => Stats);
                        return;

                     when Sedlib.Programs.Quit_Without_Output =>
                        if not Flush_Pending
                          (Sink, Pending, Pending_Bytes, Limits, Stats, Diags,
                           Cancellation)
                        then
                           Result :=
                             (Succeeded   => False,
                              Termination => Output_Termination,
                              Diagnostics => Diags,
                              Statistics  => Stats);
                           return;
                        end if;

                        Result :=
                          (Succeeded   => True,
                           Termination => Quit_Without_Output_Command,
                           Diagnostics => Diags,
                           Statistics  => Stats);
                        return;

                     when Sedlib.Programs.Print_Line_Number =>
                        if not Emit_Text
                          (Sink,
                           Sedlib.Output.Line_Number,
                           Sedlib.Internal_Text.Decimal_Text (Line),
                           True,
                           Line,
                           Pattern_Source_Name,
                           Limits,
                           Stats,
                           Diags)
                        then
                           Result :=
                             (Succeeded   => False,
                              Termination => Output_Termination,
                              Diagnostics => Diags,
                              Statistics  => Stats);
                           return;
                        end if;

                     when Sedlib.Programs.List_Pattern =>
                        declare
                           Listed : constant Sedlib.Pattern_Spaces.Append_Result :=
                             Sedlib.Pattern_Spaces.Listed_Text
                               (Pattern,
                                Limits.Output_Bytes,
                                Sedlib.Programs.Program_Text_Mode
                                  (Program_Snapshot) =
                                  Sedlib.Options.UTF8_Mode);
                        begin
                           if not Listed.Succeeded then
                              Append
                                (Diags,
                                 Make
                                   (Output_Limit_Exceeded,
                                    Error,
                                    Limit_Enforcement,
                                    Limit   => Output_Bytes,
                                    Actual  => Listed.Actual_Bytes,
                                    Allowed => Limits.Output_Bytes));
                              Result :=
                                (Succeeded   => False,
                                 Termination => Limit_Exceeded,
                                 Diagnostics => Diags,
                                 Statistics  => Stats);
                              return;
                           end if;

                           if not Emit_Text
                             (Sink,
                              Sedlib.Output.Listed_Pattern,
                              Listed.Text,
                              Listed.Has_Terminator,
                              Line,
                              Pattern_Source_Name,
                              Limits,
                              Stats,
                              Diags,
                              Cancellation)
                           then
                              Result :=
                                (Succeeded   => False,
                                 Termination => Output_Termination,
                                 Diagnostics => Diags,
                                 Statistics  => Stats);
                              return;
                           end if;
                        end;

                     when Sedlib.Programs.Append_Text =>
                        declare
                           Event : constant Sedlib.Output.Output_Event :=
                             (Kind           => Sedlib.Output.Appended_Text,
                              Text           =>
                                Sedlib.Programs.Text_Operand (Program_Snapshot, PC),
                              Has_Terminator => True,
                              Input_Line     => Line,
                              Source_Name    => Pattern_Source_Name);
                        begin
                           if not Sedlib.Event_Queues.Queue_Pending
                             (Pending, Pending_Bytes, Event, Limits, Diags)
                           then
                              Result :=
                                (Succeeded   => False,
                                 Termination => Limit_Exceeded,
                                 Diagnostics => Diags,
                                 Statistics  => Stats);
                              return;
                           end if;

                           Stats.Max_Pending_Output_Bytes :=
                             Natural'Max
                               (Stats.Max_Pending_Output_Bytes, Pending_Bytes);
                        end;

                     when Sedlib.Programs.Insert_Text =>
                        if not Emit_Text
                          (Sink,
                           Sedlib.Output.Inserted_Text,
                           Sedlib.Programs.Text_Operand (Program_Snapshot, PC),
                           True,
                           Line,
                           Pattern_Source_Name,
                           Limits,
                           Stats,
                           Diags,
                           Cancellation)
                        then
                           Result :=
                             (Succeeded   => False,
                              Termination => Output_Termination,
                              Diagnostics => Diags,
                              Statistics  => Stats);
                           return;
                        end if;

                     when Sedlib.Programs.Change_Text =>
                        if Sedlib.Programs.Second_Address_Kind (Program_Snapshot, PC) =
                          Sedlib.Programs.No_Address
                          or else Range_Ended
                        then
                           if not Emit_Text
                             (Sink,
                              Sedlib.Output.Changed_Text,
                              Sedlib.Programs.Text_Operand (Program_Snapshot, PC),
                              True,
                              Line,
                              Pattern_Source_Name,
                              Limits,
                              Stats,
                              Diags,
                              Cancellation)
                           then
                              Result :=
                                (Succeeded   => False,
                                 Termination => Output_Termination,
                                 Diagnostics => Diags,
                                 Statistics  => Stats);
                              return;
                           end if;
                        end if;

                        Deleted := True;
                        exit;

                     when Sedlib.Programs.Read_Next_Record =>
                        if Sedlib.Options.Automatic_Output (Options) then
                           if not Emit_Text
                             (Sink,
                              Sedlib.Output.Automatic_Print,
                              Pattern,
                              Pattern_Terminated,
                              Line,
                              Pattern_Source_Name,
                              Limits,
                              Stats,
                              Diags,
                              Cancellation)
                           then
                              Result :=
                                (Succeeded   => False,
                                 Termination => Output_Termination,
                                 Diagnostics => Diags,
                                 Statistics  => Stats);
                              return;
                           end if;
                        end if;

                        if not Flush_Pending
                          (Sink, Pending, Pending_Bytes, Limits, Stats, Diags,
                           Cancellation)
                        then
                           Result :=
                             (Succeeded   => False,
                              Termination => Output_Termination,
                              Diagnostics => Diags,
                              Statistics  => Stats);
                           return;
                        end if;

                        Read_Result := Consume_Next_Record;
                        case Read_Result.Status is
                           when Sedlib.Input.End_Of_Input =>
                              Result :=
                                (Succeeded   => True,
                                 Termination => Completed_Input,
                                 Diagnostics => Diags,
                                 Statistics  => Stats);
                              return;

                           when Sedlib.Input.Read_Failed =>
                              Append (Diags, Read_Result.Diagnostic);
                              Result :=
                                (Succeeded   => False,
                                 Termination => Input_Failure,
                                 Diagnostics => Diags,
                                 Statistics  => Stats);
                              return;

                           when Sedlib.Input.Record_Available =>
                              if not Input_Record_Within_Limit
                                (Read_Result.Item)
                              then
                                 Result :=
                                   (Succeeded   => False,
                                    Termination =>
                                      Input_Record_Failure_Termination,
                                    Diagnostics => Diags,
                                    Statistics  => Stats);
                                 return;
                              end if;

                              if Stats.Input_Records_Read >= Limits.Input_Records then
                                 Append
                                   (Diags,
                                    Make
                                      (Input_Record_Limit_Exceeded,
                                       Error,
                                       Limit_Enforcement,
                                       Limit   => Input_Record_Count,
                                       Actual  => Stats.Input_Records_Read + 1,
                                       Allowed => Limits.Input_Records));
                                 Result :=
                                   (Succeeded   => False,
                                    Termination =>
                                      Input_Record_Failure_Termination,
                                    Diagnostics => Diags,
                                    Statistics  => Stats);
                                 return;
                              end if;

                              Line := Line + 1;
                              Stats.Input_Records_Read :=
                                Stats.Input_Records_Read + 1;
                              Pattern := Read_Result.Item.Text;
                              Pattern_Terminated :=
                                Read_Result.Item.Has_Terminator;
                              Pattern_Source_Name :=
                                Read_Result.Item.Source_Name;
                              Substitution_Succeeded := False;
                              Stats.Max_Pattern_Space_Bytes :=
                                Natural'Max
                                  (Stats.Max_Pattern_Space_Bytes,
                                   Sedlib.Text.Length (Pattern));

                              if not Establish_Lookahead then
                                 Result :=
                                   (Succeeded   => False,
                                    Termination => Input_Failure,
                                    Diagnostics => Diags,
                                    Statistics  => Stats);
                                 return;
                              end if;
                        end case;

                     when Sedlib.Programs.Append_Next_Record =>
                        Read_Result := Consume_Next_Record;
                        case Read_Result.Status is
                           when Sedlib.Input.End_Of_Input =>
                              --  POSIX: with no next line to append, N quits
                              --  without starting a new cycle, and the
                              --  pattern space is not written. Printing it
                              --  here is a GNU extension, and it changes what
                              --  a script does: `$!N` exists precisely
                              --  because `N` drops the odd last line.
                              Deleted := True;
                              exit;

                           when Sedlib.Input.Read_Failed =>
                              Append (Diags, Read_Result.Diagnostic);
                              Result :=
                                (Succeeded   => False,
                                 Termination => Input_Failure,
                                 Diagnostics => Diags,
                                 Statistics  => Stats);
                              return;

                           when Sedlib.Input.Record_Available =>
                              if not Input_Record_Within_Limit
                                (Read_Result.Item)
                              then
                                 Result :=
                                   (Succeeded   => False,
                                    Termination => Limit_Exceeded,
                                    Diagnostics => Diags,
                                    Statistics  => Stats);
                                 return;
                              end if;

                              if Stats.Input_Records_Read >= Limits.Input_Records then
                                 Append
                                   (Diags,
                                    Make
                                      (Input_Record_Limit_Exceeded,
                                       Error,
                                       Limit_Enforcement,
                                       Limit   => Input_Record_Count,
                                       Actual  => Stats.Input_Records_Read + 1,
                                       Allowed => Limits.Input_Records));
                                 Result :=
                                   (Succeeded   => False,
                                    Termination => Limit_Exceeded,
                                    Diagnostics => Diags,
                                    Statistics  => Stats);
                                 return;
                              end if;

                              declare
                                 Combined : constant
                                   Sedlib.Pattern_Spaces.Append_Result :=
                                     Sedlib.Pattern_Spaces.Append_Internal_LF
                                       (Pattern,
                                        Read_Result.Item.Text,
                                        Read_Result.Item.Has_Terminator,
                                        Limits.Pattern_Space_Bytes);
                              begin
                                 if not Combined.Succeeded then
                                    Append
                                      (Diags,
                                       Make
                                         (Pattern_Space_Limit_Exceeded,
                                          Error,
                                          Limit_Enforcement,
                                          Limit   => Pattern_Space_Bytes,
                                          Actual  => Combined.Actual_Bytes,
                                          Allowed => Limits.Pattern_Space_Bytes));
                                    Result :=
                                      (Succeeded   => False,
                                       Termination => Limit_Exceeded,
                                       Diagnostics => Diags,
                                       Statistics  => Stats);
                                    return;
                                 end if;

                                 Line := Line + 1;
                                 Stats.Input_Records_Read :=
                                   Stats.Input_Records_Read + 1;
                                 Pattern := Combined.Text;
                                 Pattern_Terminated := Combined.Has_Terminator;
                                 Pattern_Source_Name :=
                                   Read_Result.Item.Source_Name;
                                 Stats.Max_Pattern_Space_Bytes :=
                                   Natural'Max
                                     (Stats.Max_Pattern_Space_Bytes,
                                      Sedlib.Text.Length (Pattern));

                                 if not Establish_Lookahead then
                                    Result :=
                                      (Succeeded   => False,
                                       Termination => Input_Failure,
                                       Diagnostics => Diags,
                                       Statistics  => Stats);
                                    return;
                                 end if;
                              end;
                        end case;

                     when Sedlib.Programs.Copy_To_Hold =>
                        Hold := Pattern;
                        Hold_Terminated := Pattern_Terminated;
                        Stats.Max_Hold_Space_Bytes :=
                          Natural'Max
                            (Stats.Max_Hold_Space_Bytes,
                             Sedlib.Text.Length (Hold));

                     when Sedlib.Programs.Append_To_Hold =>
                        declare
                           Combined : constant
                             Sedlib.Pattern_Spaces.Append_Result :=
                               Sedlib.Pattern_Spaces.Append_Internal_LF
                                 (Hold,
                                  Pattern,
                                  Pattern_Terminated,
                                  Limits.Hold_Space_Bytes);
                        begin
                           if not Combined.Succeeded then
                              Append
                                (Diags,
                                 Make
                                   (Hold_Space_Limit_Exceeded,
                                    Error,
                                    Limit_Enforcement,
                                    Limit   => Hold_Space_Bytes,
                                    Actual  => Combined.Actual_Bytes,
                                    Allowed => Limits.Hold_Space_Bytes));
                              Result :=
                                (Succeeded   => False,
                                 Termination => Limit_Exceeded,
                                 Diagnostics => Diags,
                                 Statistics  => Stats);
                              return;
                           end if;

                           Hold := Combined.Text;
                           Hold_Terminated := Combined.Has_Terminator;
                           Stats.Max_Hold_Space_Bytes :=
                             Natural'Max
                               (Stats.Max_Hold_Space_Bytes,
                                Sedlib.Text.Length (Hold));
                        end;

                     when Sedlib.Programs.Copy_From_Hold =>
                        Pattern := Hold;
                        Pattern_Terminated := Hold_Terminated;
                        Stats.Max_Pattern_Space_Bytes :=
                          Natural'Max
                            (Stats.Max_Pattern_Space_Bytes,
                             Sedlib.Text.Length (Pattern));

                     when Sedlib.Programs.Append_From_Hold =>
                        declare
                           Combined : constant
                             Sedlib.Pattern_Spaces.Append_Result :=
                               Sedlib.Pattern_Spaces.Append_Internal_LF
                                 (Pattern,
                                  Hold,
                                  Hold_Terminated,
                                  Limits.Pattern_Space_Bytes);
                        begin
                           if not Combined.Succeeded then
                              Append
                                (Diags,
                                 Make
                                   (Pattern_Space_Limit_Exceeded,
                                    Error,
                                    Limit_Enforcement,
                                    Limit   => Pattern_Space_Bytes,
                                    Actual  => Combined.Actual_Bytes,
                                    Allowed => Limits.Pattern_Space_Bytes));
                              Result :=
                                (Succeeded   => False,
                                 Termination => Limit_Exceeded,
                                 Diagnostics => Diags,
                                 Statistics  => Stats);
                              return;
                           end if;

                           Pattern := Combined.Text;
                           Pattern_Terminated := Combined.Has_Terminator;
                           Stats.Max_Pattern_Space_Bytes :=
                             Natural'Max
                               (Stats.Max_Pattern_Space_Bytes,
                                Sedlib.Text.Length (Pattern));
                        end;

                     when Sedlib.Programs.Exchange_Spaces =>
                        declare
                           Old_Pattern            : constant Sedlib.Text.Text_Value :=
                             Pattern;
                           Old_Pattern_Terminated : constant Boolean :=
                             Pattern_Terminated;
                        begin
                           Pattern := Hold;
                           Pattern_Terminated := Hold_Terminated;
                           Hold := Old_Pattern;
                           Hold_Terminated := Old_Pattern_Terminated;
                           Stats.Max_Pattern_Space_Bytes :=
                             Natural'Max
                               (Stats.Max_Pattern_Space_Bytes,
                                Sedlib.Text.Length (Pattern));
                           Stats.Max_Hold_Space_Bytes :=
                             Natural'Max
                               (Stats.Max_Hold_Space_Bytes,
                                Sedlib.Text.Length (Hold));
                        end;

                     when Sedlib.Programs.Transliterate =>
                        declare
                           Input_Text : constant String :=
                             Sedlib.Text.To_String (Pattern);
                           Table      : constant Sedlib.Programs.Byte_Translation_Table :=
                             Sedlib.Programs.Translation (Program_Snapshot, PC);
                           Source_Map : constant String :=
                             Sedlib.Text.To_String
                               (Sedlib.Programs.Transliteration_Source
                                  (Program_Snapshot, PC));
                           Dest_Map   : constant String :=
                             Sedlib.Text.To_String
                               (Sedlib.Programs.Transliteration_Destination
                                  (Program_Snapshot, PC));
                        begin
                           if Sedlib.Programs.Program_Text_Mode (Program_Snapshot) =
                                Sedlib.Options.UTF8_Mode
                             and then Sedlib.Text.Is_Valid_UTF8 (Source_Map)
                             and then Sedlib.Text.Is_Valid_UTF8 (Dest_Map)
                             and then Sedlib.Text.Is_Valid_UTF8 (Input_Text)
                           then
                              declare
                                 Output : Sedlib.Bounded_Buffers.Buffer :=
                                   Sedlib.Bounded_Buffers.Create
                                     (Limits.Pattern_Space_Bytes);
                                 Input_Index : Natural := Input_Text'First;
                              begin
                                 while Input_Index <= Input_Text'Last loop
                                    if Cancellation /= null
                                      and then Cancellation.Is_Cancelled
                                    then
                                       Result := Cancelled_Result;
                                       return;
                                    end if;

                                    declare
                                       Input_Length : constant Natural :=
                                         Sedlib.Text.UTF8_Sequence_Length
                                           (Input_Text, Input_Index);
                                       Source_Index : Natural := Source_Map'First;
                                       Dest_Index   : Natural := Dest_Map'First;
                                       Matched      : Boolean := False;
                                       Replacement_First : Natural := 0;
                                       Replacement_Last  : Natural := 0;
                                    begin
                                       while Source_Index <= Source_Map'Last loop
                                          if Cancellation /= null
                                            and then Cancellation.Is_Cancelled
                                          then
                                             Result := Cancelled_Result;
                                             return;
                                          end if;

                                          declare
                                             Source_Length : constant Natural :=
                                               Sedlib.Text.UTF8_Sequence_Length
                                                 (Source_Map, Source_Index);
                                             Dest_Length : constant Natural :=
                                               Sedlib.Text.UTF8_Sequence_Length
                                                 (Dest_Map, Dest_Index);
                                          begin
                                             if Source_Length = Input_Length
                                               and then Source_Map
                                                 (Source_Index ..
                                                    Source_Index +
                                                      Source_Length - 1) =
                                                   Input_Text
                                                     (Input_Index ..
                                                        Input_Index +
                                                          Input_Length - 1)
                                             then
                                                Matched := True;
                                                Replacement_First := Dest_Index;
                                                Replacement_Last :=
                                                  Dest_Index + Dest_Length - 1;
                                                exit;
                                             end if;

                                             Source_Index :=
                                               Source_Index + Source_Length;
                                             Dest_Index := Dest_Index + Dest_Length;
                                          end;
                                       end loop;

                                       declare
                                          Added_Text : constant String :=
                                            (if Matched
                                             then Dest_Map
                                               (Replacement_First ..
                                                  Replacement_Last)
                                             else Input_Text
                                               (Input_Index ..
                                                  Input_Index +
                                                    Input_Length - 1));
                                       begin
                                          if not Sedlib.Bounded_Buffers.Append
                                            (Output, Added_Text)
                                          then
                                             Append
                                               (Diags,
                                                Make
                                                  (Pattern_Space_Limit_Exceeded,
                                                   Error,
                                                   Limit_Enforcement,
                                                   Limit => Pattern_Space_Bytes,
                                                   Actual =>
                                                     Sedlib.Bounded_Buffers
                                                       .Length (Output)
                                                     + Added_Text'Length,
                                                   Allowed =>
                                                     Limits.Pattern_Space_Bytes,
                                                   Detail =>
                                                     "UTF-8 transliteration output exceeds configured limit"));
                                             Result :=
                                               (Succeeded   => False,
                                                Termination => Limit_Exceeded,
                                                Diagnostics => Diags,
                                                Statistics  => Stats);
                                             return;
                                          end if;
                                       end;

                                       Input_Index := Input_Index + Input_Length;
                                    end;
                                 end loop;

                                 Pattern :=
                                   Sedlib.Bounded_Buffers.To_Text (Output);
                              end;
                           else
                              declare
                                 Output : String (Input_Text'Range);
                              begin
                                 for Index in Input_Text'Range loop
                                    if Cancellation /= null
                                      and then Cancellation.Is_Cancelled
                                    then
                                       Result := Cancelled_Result;
                                       return;
                                    end if;

                                    Output (Index) :=
                                      Character'Val
                                        (Integer
                                           (Table
                                              (Sedlib.Programs.Byte_Value
                                                 (Character'Pos
                                                    (Input_Text (Index))))));
                                 end loop;

                                 Pattern := Sedlib.Text.To_Text (Output);
                              end;
                           end if;

                           Stats.Max_Pattern_Space_Bytes :=
                             Natural'Max
                               (Stats.Max_Pattern_Space_Bytes,
                                Sedlib.Text.Length (Pattern));
                        end;

                     when Sedlib.Programs.Branch
                        | Sedlib.Programs.Branch_If_Substituted
                        | Sedlib.Programs.Branch_If_Not_Substituted =>
                        declare
                           End_Of_Script : Boolean := False;
                        begin
                           if not Sedlib.Control_Flow.Execute_Branch
                             (Program_Snapshot,
                              PC,
                              Sedlib.Programs.Kind (Program_Snapshot, PC),
                              Limits,
                              Diags,
                              Stats,
                              Branches_This_Cycle,
                              Substitution_Succeeded,
                              Next_PC,
                              End_Of_Script)
                           then
                              Result :=
                                (Succeeded   => False,
                                 Termination => Limit_Exceeded,
                                 Diagnostics => Diags,
                                 Statistics  => Stats);
                              return;
                           end if;

                           if End_Of_Script then
                              exit;
                           end if;
                        end;

                     when Sedlib.Programs.Resource_Read
                        | Sedlib.Programs.Resource_Read_Record =>
                        if Resources = null then
                           Result := Missing_Resource_Provider;
                           return;
                        else
                           declare
                              Reply : Sedlib.Resources.Resource_Result;
                              Call_Diagnostic : Diagnostic;
                              Event : Sedlib.Output.Output_Event;
                           begin
                              if not Sedlib.Resource_Operations.Read
                                (Resources.all,
                                 Sedlib.Programs.Kind (Program_Snapshot, PC),
                                 Sedlib.Programs.Text_Operand
                                   (Program_Snapshot, PC),
                                 Sedlib.Options.Callback_Policy (Options) =
                                   Sedlib.Options.Propagate_Callback_Exceptions,
                                 Reply,
                                 Call_Diagnostic)
                              then
                                 Append (Diags, Call_Diagnostic);
                                 Result :=
                                   (Succeeded   => False,
                                    Termination => Resource_Failure,
                                    Diagnostics => Diags,
                                    Statistics  => Stats);
                                 return;
                              end if;

                              if Reply.Status /=
                                Sedlib.Resources.Resource_Success
                              then
                                 Result :=
                                   Resource_Failure_Result
                                     (Reply, Resource_Read_Failed);
                                 return;
                              end if;

                              Event :=
                                (Kind           =>
                                   Sedlib.Output.Resource_Read_Output,
                                 Text           => Reply.Text,
                                 Has_Terminator => Reply.Has_Terminator,
                                 Input_Line     => Line,
                                 Source_Name    => Pattern_Source_Name);

                              if not Sedlib.Event_Queues.Queue_Pending
                                (Pending, Pending_Bytes, Event, Limits, Diags)
                              then
                                 Result :=
                                   (Succeeded   => False,
                                    Termination => Limit_Exceeded,
                                    Diagnostics => Diags,
                                    Statistics  => Stats);
                                 return;
                              end if;

                              Stats.Max_Pending_Output_Bytes :=
                                Natural'Max
                                  (Stats.Max_Pending_Output_Bytes,
                                   Pending_Bytes);
                           end;
                        end if;

                     when Sedlib.Programs.Resource_Write =>
                        if Resources = null then
                           Result := Missing_Resource_Provider;
                           return;
                        else
                           declare
                              Reply : Sedlib.Resources.Resource_Result;
                              Call_Diagnostic : Diagnostic;
                           begin
                              if not Sedlib.Resource_Operations.Write
                                (Resources.all,
                                 Sedlib.Programs.Kind (Program_Snapshot, PC),
                                 Sedlib.Programs.Text_Operand
                                   (Program_Snapshot, PC),
                                 Pattern,
                                 Pattern_Terminated,
                                 Sedlib.Options.Callback_Policy (Options) =
                                   Sedlib.Options.Propagate_Callback_Exceptions,
                                 Reply,
                                 Call_Diagnostic)
                              then
                                 Append (Diags, Call_Diagnostic);
                                 Result :=
                                   (Succeeded   => False,
                                    Termination => Resource_Failure,
                                    Diagnostics => Diags,
                                    Statistics  => Stats);
                                 return;
                              end if;

                              if Reply.Status /=
                                Sedlib.Resources.Resource_Success
                              then
                                 Result :=
                                   Resource_Failure_Result
                                     (Reply, Resource_Write_Failed);
                                 return;
                              end if;
                           end;
                        end if;

                     when Sedlib.Programs.Resource_Write_First_Line =>
                        if Resources = null then
                           Result := Missing_Resource_Provider;
                           return;
                        else
                           declare
                              First_Text : Sedlib.Text.Text_Value;
                              First_Terminated : Boolean := False;
                           begin
                              Sedlib.Pattern_Spaces.First_Logical_Line
                                (Pattern,
                                 Pattern_Terminated,
                                 First_Text,
                                 First_Terminated);

                              declare
                                 Reply : Sedlib.Resources.Resource_Result;
                                 Call_Diagnostic : Diagnostic;
                              begin
                                 if not Sedlib.Resource_Operations.Write
                                   (Resources.all,
                                    Sedlib.Programs.Kind (Program_Snapshot, PC),
                                    Sedlib.Programs.Text_Operand
                                      (Program_Snapshot, PC),
                                    First_Text,
                                    First_Terminated,
                                    Sedlib.Options.Callback_Policy (Options) =
                                      Sedlib.Options.Propagate_Callback_Exceptions,
                                    Reply,
                                    Call_Diagnostic)
                                 then
                                    Append (Diags, Call_Diagnostic);
                                    Result :=
                                      (Succeeded   => False,
                                       Termination => Resource_Failure,
                                       Diagnostics => Diags,
                                       Statistics  => Stats);
                                    return;
                                 end if;

                                 if Reply.Status /=
                                   Sedlib.Resources.Resource_Success
                                 then
                                    Result :=
                                      Resource_Failure_Result
                                        (Reply, Resource_Write_Failed);
                                    return;
                                 end if;
                              end;
                           end;
                        end if;

                     when Sedlib.Programs.Substitute =>
                        declare
                           Input_Text : constant String :=
                             Sedlib.Text.To_String (Pattern);
                           Replacement_Text : constant String :=
                             Sedlib.Text.To_String
                               (Sedlib.Programs.Substitution_Replacement
                                  (Program_Snapshot, PC));
                           Output_Max : constant Natural :=
                             Substitution_Output_Bound
                               (Input_Text'Length,
                                Replacement_Text'Length,
                                Limits.Pattern_Space_Bytes);
                           Output_Scratch : Scratch_Buffer (Output_Max);
                           Output     : String renames Output_Scratch.Data.all;
                           Last       : Natural := 0;
                           Status     : Regexp.Replace_Status;
                           Count      : Natural := 0;
                           Occurrence : constant Natural :=
                             Sedlib.Programs.Substitution_Occurrence
                               (Program_Snapshot, PC);
                           Match_Options : constant Regexp.Match_Options :=
                             Regexp_Options
                               (Sedlib.Programs
                                  .Substitution_Case_Insensitive
                                  (Program_Snapshot, PC));
                           Substitution_Cancelled : Boolean := False;
                           procedure Replace_All_Literal
                             (Source_Text   : String;
                              Output_Buffer : in out String;
                              Output_Last   : in out Natural;
                              Output_Count  : in out Natural;
                              Handled       : out Boolean)
                           is
                              From          : Natural := 1;
                              Segment_First : Natural := 1;
                              Found         : Regexp.Match_Result;

                              procedure Append_Output (Part : String) is
                                 Appended : Boolean := False;
                              begin
                                 Sedlib.Substitution.Append_Output_Part
                                   (Part,
                                    Output_Buffer,
                                    Output_Last,
                                    Appended);

                                 if not Appended then
                                    Status := Regexp.Replace_Output_Too_Small;
                                 end if;
                              end Append_Output;
                           begin
                              Handled := False;
                              if Sedlib.Programs.Program_Text_Mode (Program_Snapshot) /=
                                  Sedlib.Options.UTF8_Mode
                                or else not
                                  Sedlib.Substitution.Replacement_Is_Literal
                                    (Replacement_Text)
                              then
                                 return;
                              end if;

                              Handled := True;
                              Output_Last := 0;
                              Output_Count := 0;
                              Status := Regexp.Replace_No_Match;

                              while From <= Source_Text'Length + 1 loop
                                 if Cancellation /= null
                                   and then Cancellation.Is_Cancelled
                                 then
                                    Result := Cancelled_Result;
                                    Substitution_Cancelled := True;
                                    return;
                                 end if;

                                 Found :=
                                   Regexp.Find_From
                                     (Sedlib.Programs.Substitution_Expression
                                        (Program_Snapshot, PC),
                                      Source_Text,
                                      Positive (From),
                                      Match_Options);

                                 case Found.Status is
                                    when Regexp.Match_Ok =>
                                       Output_Count := Output_Count + 1;
                                       Status := Regexp.Replace_Ok;

                                       if Found.First > Segment_First then
                                          Append_Output
                                            (Source_Text
                                               (Source_Text'First +
                                                  Segment_First - 1 ..
                                                Source_Text'First +
                                                  Found.First - 2));
                                       end if;

                                       if Status /= Regexp.Replace_Ok then
                                          return;
                                       end if;

                                       Append_Output (Replacement_Text);
                                       if Status /= Regexp.Replace_Ok then
                                          return;
                                       end if;

                                       if Found.Last >= Found.First then
                                          Segment_First := Found.Last + 1;
                                          From := Found.Last + 1;
                                       else
                                          Segment_First := Found.First;
                                          From :=
                                            Next_Search_Position
                                              (Source_Text, Found);
                                       end if;

                                    when Regexp.No_Match =>
                                       exit;

                                    when Regexp.Match_Limit_Exceeded =>
                                       Status := Regexp.Replace_Limit_Exceeded;
                                       return;

                                    when Regexp.Invalid_Regexp =>
                                       Status := Regexp.Replace_Invalid_Regexp;
                                       return;
                                 end case;
                              end loop;

                              if Status = Regexp.Replace_Ok
                                and then Segment_First <= Source_Text'Length
                              then
                                 Append_Output
                                   (Source_Text
                                      (Source_Text'First + Segment_First - 1 ..
                                       Source_Text'Last));
                              end if;
                           end Replace_All_Literal;
                        begin
                           Stats.Substitutions_Attempted :=
                             Stats.Substitutions_Attempted + 1;

                           if Occurrence = 0
                             and then Sedlib.Programs.Substitution_Global
                               (Program_Snapshot, PC)
                           then
                              declare
                                 Handled : Boolean := False;
                              begin
                                 Replace_All_Literal
                                   (Input_Text, Output, Last, Count, Handled);
                                 if Substitution_Cancelled then
                                    return;
                                 end if;

                                 if not Handled then
                                    Regexp.Replace_All_Count
                                      (Sedlib.Programs.Substitution_Expression
                                         (Program_Snapshot, PC),
                                       Input_Text,
                                       Replacement_Text,
                                       Output,
                                       Last,
                                       Status,
                                       Count,
                                       Match_Options);
                                 end if;
                              end;
                           elsif Occurrence = 0 then
                              Regexp.Replace_First_Count
                                (Sedlib.Programs.Substitution_Expression (Program_Snapshot, PC),
                                 Input_Text,
                                 Replacement_Text,
                                 Output,
                                 Last,
                                 Status,
                                 Count,
                                 Match_Options);
                           else
                              declare
                                 From       : Natural := 1;
                                 Seen       : Natural := 0;
                                 Found      : Regexp.Match_Result;
                                 Found_Nth  : Boolean := False;
                              begin
                                 while From <= Input_Text'Length + 1 loop
                                    if Cancellation /= null
                                      and then Cancellation.Is_Cancelled
                                    then
                                       Result := Cancelled_Result;
                                       return;
                                    end if;

                                    Found :=
                                      Regexp.Find_From
                                         (Sedlib.Programs.Substitution_Expression
                                            (Program_Snapshot, PC),
                                          Input_Text,
                                          Positive (From),
                                          Match_Options);

                                    case Found.Status is
                                       when Regexp.Match_Ok =>
                                          Seen := Seen + 1;
                                          if Seen = Occurrence then
                                             Found_Nth := True;
                                             exit;
                                          end if;

                                          From :=
                                            Next_Search_Position
                                              (Input_Text, Found);

                                       when Regexp.No_Match =>
                                          exit;

                                       when Regexp.Match_Limit_Exceeded =>
                                          Status := Regexp.Replace_Limit_Exceeded;
                                          exit;

                                       when Regexp.Invalid_Regexp =>
                                          Status := Regexp.Replace_Invalid_Regexp;
                                          exit;
                                    end case;
                                 end loop;

                                 if Found_Nth then
                                    declare
                                       Prefix_Length : constant Natural :=
                                         Found.First - 1;
                                       Suffix_First : constant Natural :=
                                         Input_Text'First + Prefix_Length;
                                       Replacement_Length : constant Natural :=
                                         Sedlib.Text.Length
                                           (Sedlib.Programs
                                              .Substitution_Replacement
                                              (Program_Snapshot, PC));
                                       Planned_Suffix_Output : constant Natural :=
                                         Natural'Min
                                           (Output_Max - Prefix_Length,
                                            Natural'Max
                                              (1,
                                               Input_Text'Length +
                                               Replacement_Length + 64));
                                       Suffix_Output :
                                         String (1 .. Planned_Suffix_Output);
                                       Suffix_Last   : Natural := 0;
                                       Suffix_Count  : Natural := 0;
                                       Handled       : Boolean := False;
                                    begin
                                       if Sedlib.Programs.Substitution_Global
                                         (Program_Snapshot, PC)
                                       then
                                          Replace_All_Literal
                                            (Input_Text
                                               (Suffix_First ..
                                                Input_Text'Last),
                                             Suffix_Output,
                                             Suffix_Last,
                                             Suffix_Count,
                                             Handled);
                                          if Substitution_Cancelled then
                                             return;
                                          end if;

                                          if not Handled then
                                             Regexp.Replace_All_Count
                                                (Sedlib.Programs.Substitution_Expression
                                                   (Program_Snapshot, PC),
                                                Input_Text
                                                  (Suffix_First ..
                                                   Input_Text'Last),
                                                Replacement_Text,
                                                Suffix_Output,
                                                Suffix_Last,
                                                Status,
                                                Suffix_Count,
                                                Match_Options);
                                          end if;
                                       else
                                          Regexp.Replace_First_Count
                                             (Sedlib.Programs.Substitution_Expression
                                                (Program_Snapshot, PC),
                                             Input_Text
                                               (Suffix_First .. Input_Text'Last),
                                             Replacement_Text,
                                             Suffix_Output,
                                             Suffix_Last,
                                             Status,
                                             Suffix_Count,
                                             Match_Options);
                                       end if;

                                       if Status = Regexp.Replace_Ok then
                                          declare
                                             Built_Output : Boolean := False;
                                          begin
                                             Sedlib.Substitution
                                               .Build_Prefixed_Output
                                                 (Input_Text,
                                                  Prefix_Length,
                                                  Suffix_Output,
                                                  Suffix_Last,
                                                  Output,
                                                  Last,
                                                  Built_Output);

                                             if Built_Output then
                                                Count := Suffix_Count;
                                             else
                                                Status :=
                                                  Regexp.Replace_Output_Too_Small;
                                             end if;
                                          end;
                                       end if;
                                    end;
                                 else
                                    Status := Regexp.Replace_No_Match;
                                 end if;
                              end;
                           end if;

                           if Status = Regexp.Replace_Ok then
                              Sedlib.Substitution.Commit_Output_To_Text
                                (Output, Last, Pattern);
                              Substitution_Succeeded := True;
                              Stats.Substitutions_Succeeded :=
                                Stats.Substitutions_Succeeded + 1;
                              Stats.Replacements_Performed :=
                                Stats.Replacements_Performed + Count;
                              Stats.Max_Pattern_Space_Bytes :=
                                Natural'Max (Stats.Max_Pattern_Space_Bytes, Last);

                              if Sedlib.Programs.Substitution_Has_Write
                                (Program_Snapshot, PC)
                              then
                                 if Resources = null then
                                    Result := Missing_Resource_Provider;
                                    return;
                                 else
                                    declare
                                       Reply : Sedlib.Resources.Resource_Result;
                                       Call_Diagnostic : Diagnostic;
                                    begin
                                       if not
                                         Sedlib.Resource_Operations.Write
                                           (Resources.all,
                                            Sedlib.Programs.Resource_Write,
                                            Sedlib.Programs
                                              .Substitution_Write_Name
                                                (Program_Snapshot, PC),
                                            Pattern,
                                            Pattern_Terminated,
                                            Sedlib.Options.Callback_Policy
                                              (Options) =
                                              Sedlib.Options
                                                .Propagate_Callback_Exceptions,
                                            Reply,
                                            Call_Diagnostic)
                                       then
                                          Append (Diags, Call_Diagnostic);
                                          Result :=
                                            (Succeeded   => False,
                                             Termination => Resource_Failure,
                                             Diagnostics => Diags,
                                             Statistics  => Stats);
                                          return;
                                       end if;

                                       if Reply.Status /=
                                         Sedlib.Resources.Resource_Success
                                       then
                                          Result :=
                                            Resource_Failure_Result
                                              (Reply, Resource_Write_Failed);
                                          return;
                                       end if;
                                    end;
                                 end if;
                              end if;

                              if Sedlib.Programs.Substitution_Print (Program_Snapshot, PC) then
                                 if not Emit_Text
                                   (Sink,
                                    Sedlib.Output.Explicit_Print,
                                    Pattern,
                                    Pattern_Terminated,
                                    Line,
                                    Pattern_Source_Name,
                                    Limits,
                                    Stats,
                                    Diags,
                                    Cancellation)
                                 then
                                    Result :=
                                      (Succeeded   => False,
                                       Termination => Output_Termination,
                                       Diagnostics => Diags,
                                       Statistics  => Stats);
                                    return;
                                 end if;
                              end if;
                           else
                              declare
                                 Failure : constant Sedlib.Regexp_Adapter
                                   .Replacement_Failure_Kind :=
                                     Sedlib.Regexp_Adapter
                                       .Replacement_Failure (Status);
                              begin
                                 if Failure /= Sedlib.Regexp_Adapter
                                      .No_Replacement_Failure
                                 then
                                    if Failure = Sedlib.Regexp_Adapter
                                         .Replacement_Output_Limit_Failure
                                    then
                                       Append
                                         (Diags,
                                          Make
                                            (Sedlib.Regexp_Adapter
                                               .Replacement_Diagnostic_Code
                                                 (Failure),
                                             Error,
                                             Sedlib.Regexp_Adapter
                                               .Replacement_Diagnostic_Domain
                                                 (Failure),
                                             Limit   => Sedlib.Regexp_Adapter
                                               .Replacement_Limit_Kind
                                                 (Failure),
                                             Actual  => Output_Max + 1,
                                             Allowed => Output_Max));
                                       Result :=
                                         (Succeeded   => False,
                                          Termination => Limit_Exceeded,
                                          Diagnostics => Diags,
                                          Statistics  => Stats);
                                       return;
                                    elsif Failure = Sedlib.Regexp_Adapter
                                         .Replacement_Regexp_Limit_Failure
                                    then
                                       Append
                                         (Diags,
                                          Make
                                            (Sedlib.Regexp_Adapter
                                               .Replacement_Diagnostic_Code
                                                 (Failure),
                                             Error,
                                             Sedlib.Regexp_Adapter
                                               .Replacement_Diagnostic_Domain
                                                 (Failure),
                                             Limit => Sedlib.Regexp_Adapter
                                               .Replacement_Limit_Kind
                                                 (Failure)));
                                       Result :=
                                         (Succeeded   => False,
                                          Termination => Limit_Exceeded,
                                          Diagnostics => Diags,
                                          Statistics  => Stats);
                                       return;
                                    else
                                       Append
                                         (Diags,
                                          Make
                                            (Sedlib.Regexp_Adapter
                                               .Replacement_Diagnostic_Code
                                                 (Failure),
                                             Error,
                                             Sedlib.Regexp_Adapter
                                               .Replacement_Diagnostic_Domain
                                                 (Failure),
                                             Detail => Sedlib.Regexp_Adapter
                                               .Replacement_Status_Detail
                                                 (Status)));
                                       Result :=
                                         (Succeeded   => False,
                                          Termination => Execution_Failure,
                                          Diagnostics => Diags,
                                          Statistics  => Stats);
                                       return;
                                    end if;
                                 end if;
                              end;
                           end if;

                           PC := PC + 1;
                        end;

                  end case;
               elsif Sedlib.Programs.Kind (Program_Snapshot, PC) =
                 Sedlib.Programs.Group_Guard
               then
                  declare
                     End_Of_Script : Boolean := False;
                  begin
                     Sedlib.Control_Flow.Resolve_Target
                       (Program_Snapshot, PC, Next_PC, End_Of_Script);
                     if End_Of_Script then
                        exit;
                     end if;
                  end;
               end if;
            end;
            PC := Next_PC;
         end loop;

         if (not Deleted) and then Sedlib.Options.Automatic_Output (Options) then
            declare
               Event : constant Sedlib.Output.Output_Event :=
                 (Kind           => Sedlib.Output.Automatic_Print,
                  Text           => Pattern,
                  Has_Terminator => Pattern_Terminated,
                  Input_Line     => Line,
                  Source_Name    => Pattern_Source_Name);
            begin
               if not Emit_Checked
                 (Sink, Event, Limits, Stats, Diags, Cancellation)
               then
                  Result :=
                    (Succeeded   => False,
                     Termination => Output_Termination,
                     Diagnostics => Diags,
                     Statistics  => Stats);
                  return;
               end if;
            end;
         end if;

         if not Flush_Pending
           (Sink, Pending, Pending_Bytes, Limits, Stats, Diags, Cancellation)
         then
            Result :=
              (Succeeded   => False,
               Termination => Output_Termination,
               Diagnostics => Diags,
               Statistics  => Stats);
            return;
         end if;
      end loop;
   end Execute;

   function To_Transform_Result
     (Result : Execution_Result;
      Sink   : Sedlib.Output.Strings.String_Sink)
      return Transform_Result is
   begin
      return
        (Execution => Result,
         Output    => Sedlib.Output.Strings.Output_Text (Sink));
   end To_Transform_Result;

   function From_Compilation_Failure
     (Result : Sedlib.Compilation.Compilation_Result) return Transform_Result is
   begin
      return
        (Execution =>
           (Succeeded   => False,
            Termination => Invalid_Program,
            Diagnostics => Sedlib.Compilation.Diagnostics (Result),
            Statistics  => (others => <>)),
         Output => Sedlib.Text.Empty_Text);
   end From_Compilation_Failure;
end Sedlib.Execution;
