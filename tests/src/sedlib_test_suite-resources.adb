with AUnit.Assertions;
with Sedlib.Compilation;
with Sedlib.Diagnostics;
with Sedlib.Execution;
with Sedlib.Input;
with Sedlib.Input.Strings;
with Sedlib.Options;
with Sedlib.Output;
with Sedlib.Output.Strings;
with Sedlib.Resources;
with Sedlib.Text;
with Sedlib_Test_Suite.Support;

package body Sedlib_Test_Suite.Resources is
   use AUnit.Assertions;
   use type Sedlib.Diagnostics.Diagnostic_Code;
   use type Sedlib.Diagnostics.Domain;
   use type Sedlib.Diagnostics.Severity;
   use type Sedlib.Execution.Termination_Reason;
   use type Sedlib.Output.Event_Kind;
   use type Sedlib.Resources.Provider_Status;
   use type Sedlib.Text.Text_Value;
   use Sedlib_Test_Suite.Support;

   type Reject_After_Accepting_Sink is new Sedlib.Output.Event_Sink with record
      Calls         : Natural := 0;
      Accept_Before : Natural := 1;
      Accepted_Kind : Sedlib.Output.Event_Kind := Sedlib.Output.Automatic_Print;
      Rejected_Kind : Sedlib.Output.Event_Kind := Sedlib.Output.Automatic_Print;
      Rejected_Line : Natural := 0;
      Rejected_Source : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
   end record;

   overriding function Emit
     (Sink  : in out Reject_After_Accepting_Sink;
      Event : Sedlib.Output.Output_Event) return Sedlib.Output.Sink_Result;

   type Flag_After_Accepting_Sink is new Sedlib.Output.Event_Sink with record
      Flag        : Boolean_Access;
      Events      : Natural := 0;
      Flag_After  : Natural := 1;
      Last_Kind   : Sedlib.Output.Event_Kind := Sedlib.Output.Automatic_Print;
      Last_Line   : Natural := 0;
      Last_Source : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
   end record;

   overriding function Emit
     (Sink  : in out Flag_After_Accepting_Sink;
      Event : Sedlib.Output.Output_Event) return Sedlib.Output.Sink_Result;

   overriding function Emit
     (Sink  : in out Reject_After_Accepting_Sink;
      Event : Sedlib.Output.Output_Event) return Sedlib.Output.Sink_Result is
   begin
      Sink.Calls := Sink.Calls + 1;
      if Sink.Calls <= Sink.Accept_Before then
         Sink.Accepted_Kind := Event.Kind;
         return (Status => Sedlib.Output.Accepted, Diagnostic => <>);
      end if;

      Sink.Rejected_Kind := Event.Kind;
      Sink.Rejected_Line := Event.Input_Line;
      Sink.Rejected_Source := Event.Source_Name;
      return
        (Status     => Sedlib.Output.Rejected,
         Diagnostic =>
           Sedlib.Diagnostics.Make
             (Sedlib.Diagnostics.Output_Write_Failed,
              Sedlib.Diagnostics.Error,
              Sedlib.Diagnostics.Output_Processing));
   end Emit;

   overriding function Emit
     (Sink  : in out Flag_After_Accepting_Sink;
      Event : Sedlib.Output.Output_Event) return Sedlib.Output.Sink_Result is
   begin
      Sink.Events := Sink.Events + 1;
      Sink.Last_Kind := Event.Kind;
      Sink.Last_Line := Event.Input_Line;
      Sink.Last_Source := Event.Source_Name;
      if Sink.Flag /= null and then Sink.Events >= Sink.Flag_After then
         Sink.Flag.all := True;
      end if;
      return (Status => Sedlib.Output.Accepted, Diagnostic => <>);
   end Emit;

   type Two_Source_Record_Source is new Sedlib.Input.Record_Source with record
      Index : Natural := 0;
   end record;

   overriding function Read
     (Source : in out Two_Source_Record_Source) return Sedlib.Input.Read_Result;

   overriding function Read
     (Source : in out Two_Source_Record_Source) return Sedlib.Input.Read_Result is
   begin
      Source.Index := Source.Index + 1;
      case Source.Index is
         when 1 =>
            return
              (Status => Sedlib.Input.Record_Available,
               Item   =>
                 (Text           => Sedlib.Text.To_Text ("first"),
                  Has_Terminator => True,
                  Source_Name    => Sedlib.Text.To_Text ("source-one")),
               Diagnostic => <>);
         when 2 =>
            return
              (Status => Sedlib.Input.Record_Available,
               Item   =>
                 (Text           => Sedlib.Text.To_Text ("second"),
                  Has_Terminator => True,
                  Source_Name    => Sedlib.Text.To_Text ("source-two")),
               Diagnostic => <>);
         when others =>
            return (Status => Sedlib.Input.End_Of_Input, others => <>);
      end case;
   end Read;

   type Cursor_Provider is new Sedlib.Resources.Resource_Provider with record
      Alpha_Cursor : Natural := 1;
      Beta_Cursor  : Natural := 1;
   end record;

   overriding function Read_All
     (Provider : in out Cursor_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result;

   overriding function Read_Record
     (Provider : in out Cursor_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result;

   overriding function Write_All
     (Provider       : in out Cursor_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result;

   overriding function Write_First_Line
     (Provider       : in out Cursor_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result;

   type Named_Read_Provider is new Sedlib.Resources.Resource_Provider with null record;

   overriding function Read_All
     (Provider : in out Named_Read_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result;

   overriding function Read_Record
     (Provider : in out Named_Read_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result;

   overriding function Write_All
     (Provider       : in out Named_Read_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result;

   overriding function Write_First_Line
     (Provider       : in out Named_Read_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result;

   type Provider_Call_Kind is
     (Read_All_Call,
      Read_Record_Call,
      Write_All_Call,
      Write_First_Line_Call);

   type Provider_Call is record
      Kind           : Provider_Call_Kind := Read_All_Call;
      Name           : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Text           : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Has_Terminator : Boolean := False;
   end record;

   type Provider_Call_Array is array (Positive range <>) of Provider_Call;

   type Recording_Provider is new Sedlib.Resources.Resource_Provider with record
      Count   : Natural := 0;
      Fail_On : Natural := 0;
      Calls   : Provider_Call_Array (1 .. 8);
   end record;

   overriding function Read_All
     (Provider : in out Recording_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result;

   overriding function Read_Record
     (Provider : in out Recording_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result;

   overriding function Write_All
     (Provider       : in out Recording_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result;

   overriding function Write_First_Line
     (Provider       : in out Recording_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result;

   type Exhausting_Record_Provider is new Sedlib.Resources.Resource_Provider with record
      Calls       : Natural := 0;
      Empty_After : Natural := 0;
      Fail_On     : Natural := 0;
   end record;

   overriding function Read_All
     (Provider : in out Exhausting_Record_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result;

   overriding function Read_Record
     (Provider : in out Exhausting_Record_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result;

   overriding function Write_All
     (Provider       : in out Exhausting_Record_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result;

   overriding function Write_First_Line
     (Provider       : in out Exhausting_Record_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result;

   type Status_Provider is new Sedlib.Resources.Resource_Provider with record
      Read_Status  : Sedlib.Resources.Provider_Status :=
        Sedlib.Resources.Resource_Success;
      Write_Status : Sedlib.Resources.Provider_Status :=
        Sedlib.Resources.Resource_Success;
   end record;

   type Counting_Write_Provider is new Sedlib.Resources.Resource_Provider with record
      Writes          : Natural := 0;
      Fail_On         : Natural := 0;
      Last_Write_Text : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Last_Terminated : Boolean := False;
   end record;

   overriding function Read_All
     (Provider : in out Status_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result;

   overriding function Read_Record
     (Provider : in out Status_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result;

   overriding function Write_All
     (Provider       : in out Status_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result;

   overriding function Write_First_Line
     (Provider       : in out Status_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result;

   overriding function Read_All
     (Provider : in out Counting_Write_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result;

   overriding function Read_Record
     (Provider : in out Counting_Write_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result;

   overriding function Write_All
     (Provider       : in out Counting_Write_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result;

   overriding function Write_First_Line
     (Provider       : in out Counting_Write_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result;

   function Cursor_Record
     (Prefix : String;
      Cursor : in out Natural) return Sedlib.Resources.Resource_Result;

   function Cursor_Record
     (Prefix : String;
      Cursor : in out Natural) return Sedlib.Resources.Resource_Result
   is
      Suffix : constant String := Natural'Image (Cursor);
   begin
      Cursor := Cursor + 1;
      return
        (Status         => Sedlib.Resources.Resource_Success,
         Text           =>
           Sedlib.Text.To_Text (Prefix & Suffix (Suffix'First + 1 .. Suffix'Last)),
         Has_Terminator => True,
         Diagnostic     => <>);
   end Cursor_Record;

   overriding function Read_All
     (Provider : in out Cursor_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result
   is
      pragma Unreferenced (Provider, Name);
   begin
      return
        (Status         => Sedlib.Resources.Resource_Success,
         Text           => Sedlib.Text.To_Text ("all"),
         Has_Terminator => True,
         Diagnostic     => <>);
   end Read_All;

   overriding function Read_Record
     (Provider : in out Cursor_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result is
   begin
      if Name = "alpha" then
         return Cursor_Record ("alpha-", Provider.Alpha_Cursor);
      elsif Name = "beta" then
         return Cursor_Record ("beta-", Provider.Beta_Cursor);
      else
         return
           (Status     => Sedlib.Resources.Unknown_Resource,
            Diagnostic =>
              Sedlib.Diagnostics.Make
                (Sedlib.Diagnostics.Resource_Read_Failed,
                 Sedlib.Diagnostics.Error,
                 Sedlib.Diagnostics.Resource_Access),
            others => <>);
      end if;
   end Read_Record;

   overriding function Write_All
     (Provider       : in out Cursor_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result
   is
      pragma Unreferenced (Provider, Name, Text, Has_Terminator);
   begin
      return (Status => Sedlib.Resources.Resource_Success, others => <>);
   end Write_All;

   overriding function Write_First_Line
     (Provider       : in out Cursor_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result is
   begin
      return Write_All (Provider, Name, Text, Has_Terminator);
   end Write_First_Line;

   overriding function Read_All
     (Provider : in out Named_Read_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result
   is
      pragma Unreferenced (Provider);
   begin
      if Name = "before" then
         return
           (Status         => Sedlib.Resources.Resource_Success,
            Text           => Sedlib.Text.To_Text ("resource-before"),
            Has_Terminator => True,
            Diagnostic     => <>);
      elsif Name = "after" then
         return
           (Status         => Sedlib.Resources.Resource_Success,
            Text           => Sedlib.Text.To_Text ("resource-after"),
            Has_Terminator => True,
            Diagnostic     => <>);
      else
         return
           (Status     => Sedlib.Resources.Unknown_Resource,
            Diagnostic =>
              Sedlib.Diagnostics.Make
                (Sedlib.Diagnostics.Resource_Read_Failed,
                 Sedlib.Diagnostics.Error,
                 Sedlib.Diagnostics.Resource_Access),
            others => <>);
      end if;
   end Read_All;

   overriding function Read_Record
     (Provider : in out Named_Read_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result is
   begin
      return Read_All (Provider, Name);
   end Read_Record;

   overriding function Write_All
     (Provider       : in out Named_Read_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result
   is
      pragma Unreferenced (Provider, Name, Text, Has_Terminator);
   begin
      return (Status => Sedlib.Resources.Resource_Success, others => <>);
   end Write_All;

   overriding function Write_First_Line
     (Provider       : in out Named_Read_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result is
   begin
      return Write_All (Provider, Name, Text, Has_Terminator);
   end Write_First_Line;

   procedure Record_Provider_Call
     (Provider       : in out Recording_Provider;
      Kind           : Provider_Call_Kind;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean)
   is
   begin
      if Provider.Count < Provider.Calls'Length then
         Provider.Count := Provider.Count + 1;
         Provider.Calls (Provider.Count) :=
           (Kind           => Kind,
            Name           => Sedlib.Text.To_Text (Name),
            Text           => Text,
            Has_Terminator => Has_Terminator);
      end if;
   end Record_Provider_Call;

   function Recording_Provider_Result
     (Provider : Recording_Provider;
      Kind     : Provider_Call_Kind;
      Text     : Sedlib.Text.Text_Value) return Sedlib.Resources.Resource_Result
   is
      Code : constant Sedlib.Diagnostics.Diagnostic_Code :=
        (case Kind is
           when Read_All_Call | Read_Record_Call =>
             Sedlib.Diagnostics.Resource_Read_Failed,
           when Write_All_Call | Write_First_Line_Call =>
             Sedlib.Diagnostics.Resource_Write_Failed);
   begin
      if Provider.Fail_On > 0 and then Provider.Count = Provider.Fail_On then
         return
           (Status     => Sedlib.Resources.Operation_Failed,
            Diagnostic =>
              Sedlib.Diagnostics.Make
                (Code,
                 Sedlib.Diagnostics.Error,
                 Sedlib.Diagnostics.Resource_Access),
            others => <>);
      end if;

      return
        (Status         => Sedlib.Resources.Resource_Success,
         Text           => Text,
         Has_Terminator => True,
         Diagnostic     => <>);
   end Recording_Provider_Result;

   overriding function Read_All
     (Provider : in out Recording_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result
   is
   begin
      Record_Provider_Call
        (Provider,
         Read_All_Call,
         Name,
         Sedlib.Text.Empty_Text,
         False);
      return Recording_Provider_Result
        (Provider,
         Read_All_Call,
         Sedlib.Text.To_Text ("resource-" & Name));
   end Read_All;

   overriding function Read_Record
     (Provider : in out Recording_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result
   is
   begin
      Record_Provider_Call
        (Provider,
         Read_Record_Call,
         Name,
         Sedlib.Text.Empty_Text,
         False);
      return Recording_Provider_Result
        (Provider,
         Read_Record_Call,
         Sedlib.Text.To_Text ("record-" & Name));
   end Read_Record;

   overriding function Write_All
     (Provider       : in out Recording_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result
   is
   begin
      Record_Provider_Call
        (Provider, Write_All_Call, Name, Text, Has_Terminator);
      return Recording_Provider_Result
        (Provider, Write_All_Call, Sedlib.Text.Empty_Text);
   end Write_All;

   overriding function Write_First_Line
     (Provider       : in out Recording_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result
   is
   begin
      Record_Provider_Call
        (Provider, Write_First_Line_Call, Name, Text, Has_Terminator);
      return Recording_Provider_Result
        (Provider, Write_First_Line_Call, Sedlib.Text.Empty_Text);
   end Write_First_Line;

   overriding function Read_All
     (Provider : in out Exhausting_Record_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result is
   begin
      return Read_Record (Provider, Name);
   end Read_All;

   overriding function Read_Record
     (Provider : in out Exhausting_Record_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result
   is
      pragma Unreferenced (Name);
      Image : constant String := Natural'Image (Provider.Calls + 1);
   begin
      Provider.Calls := Provider.Calls + 1;

      if Provider.Fail_On > 0 and then Provider.Calls = Provider.Fail_On then
         return
           (Status     => Sedlib.Resources.Operation_Failed,
            Diagnostic =>
              Sedlib.Diagnostics.Make
                (Sedlib.Diagnostics.Resource_Read_Failed,
                 Sedlib.Diagnostics.Error,
                 Sedlib.Diagnostics.Resource_Access),
            others => <>);
      end if;

      if Provider.Empty_After > 0 and then Provider.Calls > Provider.Empty_After then
         return
           (Status         => Sedlib.Resources.Resource_Success,
            Text           => Sedlib.Text.Empty_Text,
            Has_Terminator => False,
            Diagnostic     => <>);
      end if;

      declare
         Suffix : constant String := Image (Image'First + 1 .. Image'Last);
      begin
         return
           (Status         => Sedlib.Resources.Resource_Success,
            Text           => Sedlib.Text.To_Text ("record-" & Suffix),
            Has_Terminator => True,
            Diagnostic     => <>);
      end;
   end Read_Record;

   overriding function Write_All
     (Provider       : in out Exhausting_Record_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result
   is
      pragma Unreferenced (Provider, Name, Text, Has_Terminator);
   begin
      return (Status => Sedlib.Resources.Resource_Success, others => <>);
   end Write_All;

   overriding function Write_First_Line
     (Provider       : in out Exhausting_Record_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result is
   begin
      return Write_All (Provider, Name, Text, Has_Terminator);
   end Write_First_Line;

   overriding function Read_All
     (Provider : in out Status_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result
   is
      pragma Unreferenced (Name);
   begin
      if Provider.Read_Status = Sedlib.Resources.Resource_Success then
         return
           (Status         => Sedlib.Resources.Resource_Success,
            Text           => Sedlib.Text.To_Text ("read"),
            Has_Terminator => True,
            Diagnostic     => <>);
      end if;

      return
        (Status     => Provider.Read_Status,
         Diagnostic =>
           Sedlib.Diagnostics.Make
             (Sedlib.Diagnostics.Resource_Read_Failed,
              Sedlib.Diagnostics.Error,
              Sedlib.Diagnostics.Resource_Access),
         others => <>);
   end Read_All;

   overriding function Read_Record
     (Provider : in out Status_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result is
   begin
      return Read_All (Provider, Name);
   end Read_Record;

   overriding function Write_All
     (Provider       : in out Status_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result
   is
      pragma Unreferenced (Name, Text, Has_Terminator);
   begin
      if Provider.Write_Status = Sedlib.Resources.Resource_Success then
         return (Status => Sedlib.Resources.Resource_Success, others => <>);
      end if;

      return
        (Status     => Provider.Write_Status,
         Diagnostic =>
           Sedlib.Diagnostics.Make
             (Sedlib.Diagnostics.Resource_Write_Failed,
              Sedlib.Diagnostics.Error,
              Sedlib.Diagnostics.Resource_Access),
         others => <>);
   end Write_All;

   overriding function Write_First_Line
     (Provider       : in out Status_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result is
   begin
      return Write_All (Provider, Name, Text, Has_Terminator);
   end Write_First_Line;

   overriding function Read_All
     (Provider : in out Counting_Write_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result
   is
      pragma Unreferenced (Provider, Name);
   begin
      return
        (Status         => Sedlib.Resources.Resource_Success,
         Text           => Sedlib.Text.To_Text ("read"),
         Has_Terminator => True,
         Diagnostic     => <>);
   end Read_All;

   overriding function Read_Record
     (Provider : in out Counting_Write_Provider;
      Name     : String) return Sedlib.Resources.Resource_Result is
   begin
      return Read_All (Provider, Name);
   end Read_Record;

   overriding function Write_All
     (Provider       : in out Counting_Write_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result
   is
      pragma Unreferenced (Name);
   begin
      Provider.Writes := Provider.Writes + 1;
      Provider.Last_Write_Text := Text;
      Provider.Last_Terminated := Has_Terminator;
      if Provider.Fail_On > 0 and then Provider.Writes = Provider.Fail_On then
         return
           (Status     => Sedlib.Resources.Operation_Failed,
            Diagnostic =>
              Sedlib.Diagnostics.Make
                (Sedlib.Diagnostics.Resource_Write_Failed,
                 Sedlib.Diagnostics.Error,
                 Sedlib.Diagnostics.Resource_Access),
            others => <>);
      end if;

      return (Status => Sedlib.Resources.Resource_Success, others => <>);
   end Write_All;

   overriding function Write_First_Line
     (Provider       : in out Counting_Write_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Sedlib.Resources.Resource_Result is
   begin
      return Write_All (Provider, Name, Text, Has_Terminator);
   end Write_First_Line;

   overriding function Name (Test : Test_Case) return AUnit.Message_String is
      pragma Unreferenced (Test);
   begin
      return AUnit.Format ("sedlib resources");
   end Name;

   procedure Assert_Resource_Diagnostic
     (Result : Sedlib.Execution.Execution_Result;
      Code   : Sedlib.Diagnostics.Diagnostic_Code;
      Label  : String);

   procedure Assert_Missing_Resource_Provider
     (Result : Sedlib.Execution.Execution_Result;
      Label  : String);

   procedure Extended_R_Reads_Resource_Record
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options  : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider :=
        (Read_Text       => Sedlib.Text.To_Text ("record"),
         Read_Terminated => True,
         others          => <>);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Mode (Options, Sedlib.Options.Extended_Mode);
      Compiled := Sedlib.Compilation.Compile ("R res", Options);
      Assert (Sedlib.Compilation.Succeeded (Compiled), "R compiles in extended mode");
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);
      Assert (Result.Succeeded, "R succeeds with provider");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) =
           "a" & ASCII.LF & "record" & ASCII.LF,
         "R emits one provider record after automatic output");
   end Extended_R_Reads_Resource_Record;

   procedure Repeated_R_Uses_Provider_Cursor_For_Same_Resource
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options  : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("input" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Cursor_Provider;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Mode (Options, Sedlib.Options.Extended_Mode);
      Compiled :=
        Sedlib.Compilation.Compile ("R alpha;R alpha;R alpha", Options);
      Assert (Sedlib.Compilation.Succeeded (Compiled), "repeated R compiles");
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);
      Assert (Result.Succeeded, "repeated R succeeds");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) =
           "input" & ASCII.LF
           & "alpha-1" & ASCII.LF
           & "alpha-2" & ASCII.LF
           & "alpha-3" & ASCII.LF,
         "repeated R reads advance the provider cursor");
   end Repeated_R_Uses_Provider_Cursor_For_Same_Resource;

   procedure Repeated_R_Uses_Independent_Named_Resource_Cursors
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options  : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("input" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Cursor_Provider;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Mode (Options, Sedlib.Options.Extended_Mode);
      Compiled :=
        Sedlib.Compilation.Compile
          ("R alpha;R beta;R alpha;R beta", Options);
      Assert (Sedlib.Compilation.Succeeded (Compiled), "interleaved R compiles");
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);
      Assert (Result.Succeeded, "interleaved R succeeds");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) =
           "input" & ASCII.LF
           & "alpha-1" & ASCII.LF
           & "beta-1" & ASCII.LF
           & "alpha-2" & ASCII.LF
           & "beta-2" & ASCII.LF,
         "provider cursors are independent for each resource name");
   end Repeated_R_Uses_Independent_Named_Resource_Cursors;

   procedure Extended_R_Empty_Successful_Record_Is_Emitted
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options  : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("input" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Exhausting_Record_Provider :=
        (Calls => 0, Empty_After => 1, Fail_On => 0);
      Result   : Sedlib.Execution.Execution_Result;
      Event    : Sedlib.Output.Output_Event;
   begin
      Sedlib.Options.Set_Mode (Options, Sedlib.Options.Extended_Mode);
      Compiled := Sedlib.Compilation.Compile ("R alpha;R alpha", Options);
      Assert (Sedlib.Compilation.Succeeded (Compiled), "empty R compiles");

      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert (Result.Succeeded, "empty successful R result succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 3,
         "empty successful R result is still a structured event");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 2);
      Assert
        (Event.Kind = Sedlib.Output.Resource_Read_Output,
         "first R result is resource output");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("record-1"),
         "first R result has provider text");
      Assert (Event.Has_Terminator, "first R result preserves terminator");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 3);
      Assert
        (Event.Kind = Sedlib.Output.Resource_Read_Output,
         "empty R result is resource output");
      Assert (Event.Text = Sedlib.Text.Empty_Text, "empty R result has no text");
      Assert
        (not Event.Has_Terminator,
         "empty R result preserves absent terminator");
      Assert (Provider.Calls = 2, "provider cursor advances for empty result");
   end Extended_R_Empty_Successful_Record_Is_Emitted;

   procedure Extended_R_Failure_After_Previous_Record_Preserves_Output
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options  : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("one" & ASCII.LF & "two" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Exhausting_Record_Provider :=
        (Calls => 0, Empty_After => 0, Fail_On => 2);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Mode (Options, Sedlib.Options.Extended_Mode);
      Compiled := Sedlib.Compilation.Compile ("R alpha", Options);
      Assert
        (Sedlib.Compilation.Succeeded (Compiled),
         "R failure after previous record compiles");

      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert
        (not Result.Succeeded,
         "provider failure on later R fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         "provider failure on later R is resource failure");
      Assert (Provider.Calls = 2, "provider cursor reaches failing read");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) =
           "one" & ASCII.LF & "record-1" & ASCII.LF,
         "previous cycle output remains accepted after later provider failure");
      Assert
        (Result.Statistics.Output_Events_Emitted = 2,
         "later provider failure does not count unflushed output");
      Assert
        (Result.Statistics.Output_Bytes_Emitted = 13,
         "later provider failure counts only accepted output bytes");
   end Extended_R_Failure_After_Previous_Record_Preserves_Output;

   procedure Extended_W_Writes_First_Logical_Line
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options  : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF & "b" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Mode (Options, Sedlib.Options.Extended_Mode);
      Compiled := Sedlib.Compilation.Compile ("N;W out", Options);
      Assert (Sedlib.Compilation.Succeeded (Compiled), "W compiles in extended mode");
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);
      Assert (Result.Succeeded, "W succeeds with provider");
      Assert (Provider.Write_Count = 1, "W writes once");
      Assert
        (Provider.Last_Write_Name = Sedlib.Text.To_Text ("out"),
         "W passes opaque resource name");
      Assert
        (Provider.Last_Write_Text = Sedlib.Text.To_Text ("a"),
         "W writes bytes before the first internal LF");
      Assert (Provider.Last_Terminated, "W writes the first line as terminated");
   end Extended_W_Writes_First_Logical_Line;

   procedure Extended_R_Missing_Provider_Terminates_As_Resource_Failure
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options  : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Mode (Options, Sedlib.Options.Extended_Mode);
      Compiled := Sedlib.Compilation.Compile ("R res", Options);
      Assert (Sedlib.Compilation.Succeeded (Compiled), "R compiles");
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert_Missing_Resource_Provider (Result, "extended R missing provider");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "R missing provider fails before automatic output");
   end Extended_R_Missing_Provider_Terminates_As_Resource_Failure;

   procedure Extended_W_Provider_Failure_Terminates_As_Resource_Failure
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options  : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF & "b" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider := (Fail_Write => True, others => <>);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Mode (Options, Sedlib.Options.Extended_Mode);
      Compiled := Sedlib.Compilation.Compile ("N;W out", Options);
      Assert (Sedlib.Compilation.Succeeded (Compiled), "W compiles");
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);
      Assert_Resource_Diagnostic
        (Result,
         Sedlib.Diagnostics.Resource_Write_Failed,
         "extended W provider failure");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "W failure stops before automatic output");
   end Extended_W_Provider_Failure_Terminates_As_Resource_Failure;

   procedure Resource_Read_Flushes_After_Automatic_Output
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("r data");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider :=
        (Read_Text       => Sedlib.Text.To_Text ("resource"),
         Read_Terminated => True,
         others          => <>);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);
      Assert (Result.Succeeded, "r command succeeds with provider");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) =
           "a" & ASCII.LF & "resource" & ASCII.LF,
         "r output is deferred until after automatic output");
   end Resource_Read_Flushes_After_Automatic_Output;

   procedure Resource_Read_Records_Structured_Event
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("r data");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider :=
        (Read_Text       => Sedlib.Text.To_Text ("resource"),
         Read_Terminated => True,
         others          => <>);
      Result   : Sedlib.Execution.Execution_Result;
      First    : Sedlib.Output.Output_Event;
      Second   : Sedlib.Output.Output_Event;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert (Result.Succeeded, "r event recording execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 2,
         "r records automatic output and deferred resource output");
      First := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Second := Sedlib.Output.Strings.Recorded_Event (Sink, 2);
      Assert
        (First.Kind = Sedlib.Output.Automatic_Print,
         "r preserves automatic print as first event");
      Assert
        (First.Text = Sedlib.Text.To_Text ("a"),
         "r first event contains current pattern");
      Assert (First.Has_Terminator, "r first event is terminated");
      Assert
        (Second.Kind = Sedlib.Output.Resource_Read_Output,
         "r resource event kind is Resource_Read_Output");
      Assert
        (Second.Text = Sedlib.Text.To_Text ("resource"),
         "r resource event contains provider text");
      Assert (Second.Has_Terminator, "r resource event preserves terminator");
   end Resource_Read_Records_Structured_Event;

   procedure Resource_Read_Output_Uses_Selected_Source_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("2r data");
      Source   : Two_Source_Record_Source;
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider :=
        (Read_Text       => Sedlib.Text.To_Text ("resource"),
         Read_Terminated => True,
         others          => <>);
      Result   : Sedlib.Execution.Execution_Result;
      Event    : Sedlib.Output.Output_Event;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert
        (Result.Succeeded,
         "resource output source metadata execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 3,
         "two automatic events and one resource event are recorded");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Automatic_Print,
         "first event is first automatic print");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("first"),
         "first automatic event payload");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("source-one"),
         "first automatic event uses first source name");
      Assert (Event.Input_Line = 1, "first automatic event line");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 2);
      Assert
        (Event.Kind = Sedlib.Output.Automatic_Print,
         "second event is second automatic print");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("second"),
         "second automatic event payload");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("source-two"),
         "second automatic event uses second source name");
      Assert (Event.Input_Line = 2, "second automatic event line");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 3);
      Assert
        (Event.Kind = Sedlib.Output.Resource_Read_Output,
         "third event is resource output");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("resource"),
         "resource event payload");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("source-two"),
         "resource event uses selected source name");
      Assert (Event.Input_Line = 2, "resource event selected line");
   end Resource_Read_Output_Uses_Selected_Source_Metadata;

   procedure Multiple_Resource_Reads_Preserve_Output_Event_Order
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("i inserted;r before;p;a appended;r after");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("pattern" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Named_Read_Provider;
      Result   : Sedlib.Execution.Execution_Result;
      Event    : Sedlib.Output.Output_Event;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert (Result.Succeeded, "multi-resource output ordering succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 6,
         "all immediate automatic and deferred events are recorded");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert (Event.Kind = Sedlib.Output.Inserted_Text, "first event is insert");
      Assert (Event.Text = Sedlib.Text.To_Text ("inserted"), "insert payload");
      Assert (Event.Has_Terminator, "insert terminator");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 2);
      Assert
        (Event.Kind = Sedlib.Output.Explicit_Print,
         "second event is explicit print");
      Assert (Event.Text = Sedlib.Text.To_Text ("pattern"), "p payload");
      Assert (Event.Has_Terminator, "p terminator");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 3);
      Assert
        (Event.Kind = Sedlib.Output.Automatic_Print,
         "third event is automatic print");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("pattern"),
         "automatic payload");
      Assert (Event.Has_Terminator, "automatic terminator");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 4);
      Assert
        (Event.Kind = Sedlib.Output.Resource_Read_Output,
         "fourth event is first resource read");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("resource-before"),
         "first resource payload");
      Assert (Event.Has_Terminator, "first resource terminator");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 5);
      Assert
        (Event.Kind = Sedlib.Output.Appended_Text,
         "fifth event is append");
      Assert (Event.Text = Sedlib.Text.To_Text ("appended"), "append payload");
      Assert (Event.Has_Terminator, "append terminator");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 6);
      Assert
        (Event.Kind = Sedlib.Output.Resource_Read_Output,
         "sixth event is second resource read");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("resource-after"),
         "second resource payload");
      Assert (Event.Has_Terminator, "second resource terminator");
   end Multiple_Resource_Reads_Preserve_Output_Event_Order;

   procedure Mixed_Resource_Read_Write_Provider_Calls_Preserve_Script_Order
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("r before;w first;s/p/P/w sub;r after");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("p" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Recording_Provider;
      Result   : Sedlib.Execution.Execution_Result;
      Event    : Sedlib.Output.Output_Event;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert (Result.Succeeded, "mixed provider call-order execution succeeds");
      Assert (Provider.Count = 4, "four provider calls are recorded");

      Assert
        (Provider.Calls (1).Kind = Read_All_Call,
         "first provider call is r before");
      Assert
        (Provider.Calls (1).Name = Sedlib.Text.To_Text ("before"),
         "first provider call resource name");

      Assert
        (Provider.Calls (2).Kind = Write_All_Call,
         "second provider call is command w");
      Assert
        (Provider.Calls (2).Name = Sedlib.Text.To_Text ("first"),
         "command w resource name");
      Assert
        (Provider.Calls (2).Text = Sedlib.Text.To_Text ("p"),
         "command w sees original pattern before substitution");
      Assert (Provider.Calls (2).Has_Terminator, "command w terminator");

      Assert
        (Provider.Calls (3).Kind = Write_All_Call,
         "third provider call is substitution w");
      Assert
        (Provider.Calls (3).Name = Sedlib.Text.To_Text ("sub"),
         "substitution w resource name");
      Assert
        (Provider.Calls (3).Text = Sedlib.Text.To_Text ("P"),
         "substitution w sees changed pattern");
      Assert (Provider.Calls (3).Has_Terminator, "substitution w terminator");

      Assert
        (Provider.Calls (4).Kind = Read_All_Call,
         "fourth provider call is r after");
      Assert
        (Provider.Calls (4).Name = Sedlib.Text.To_Text ("after"),
         "fourth provider call resource name");

      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 3,
         "automatic output and two deferred resource outputs are recorded");
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Automatic_Print,
         "mixed provider calls still output automatic print first");
      Assert (Event.Text = Sedlib.Text.To_Text ("P"), "automatic payload");
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 2);
      Assert
        (Event.Kind = Sedlib.Output.Resource_Read_Output,
         "first deferred output is r before");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("resource-before"),
         "r before output payload");
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 3);
      Assert
        (Event.Kind = Sedlib.Output.Resource_Read_Output,
         "second deferred output is r after");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("resource-after"),
         "r after output payload");
   end Mixed_Resource_Read_Write_Provider_Calls_Preserve_Script_Order;

   procedure Extended_Mixed_Resource_Provider_Calls_Preserve_Script_Order
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options  : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("p" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Recording_Provider;
      Result   : Sedlib.Execution.Execution_Result;
      Event    : Sedlib.Output.Output_Event;
   begin
      Sedlib.Options.Set_Mode (Options, Sedlib.Options.Extended_Mode);
      Compiled := Sedlib.Compilation.Compile ("R rec;W first;w all;r after", Options);
      Assert (Sedlib.Compilation.Succeeded (Compiled), "mixed R W script compiles");

      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert
        (Result.Succeeded,
         "extended mixed provider call-order execution succeeds");
      Assert (Provider.Count = 4, "four extended provider calls are recorded");

      Assert
        (Provider.Calls (1).Kind = Read_Record_Call,
         "first extended provider call is R");
      Assert
        (Provider.Calls (1).Name = Sedlib.Text.To_Text ("rec"),
         "R resource name");

      Assert
        (Provider.Calls (2).Kind = Write_First_Line_Call,
         "second extended provider call is W");
      Assert
        (Provider.Calls (2).Name = Sedlib.Text.To_Text ("first"),
         "W resource name");
      Assert
        (Provider.Calls (2).Text = Sedlib.Text.To_Text ("p"),
         "W writes first logical line");
      Assert (Provider.Calls (2).Has_Terminator, "W terminator");

      Assert
        (Provider.Calls (3).Kind = Write_All_Call,
         "third extended provider call is w");
      Assert
        (Provider.Calls (3).Name = Sedlib.Text.To_Text ("all"),
         "w resource name");
      Assert
        (Provider.Calls (3).Text = Sedlib.Text.To_Text ("p"),
         "w writes complete pattern");
      Assert (Provider.Calls (3).Has_Terminator, "w terminator");

      Assert
        (Provider.Calls (4).Kind = Read_All_Call,
         "fourth extended provider call is r");
      Assert
        (Provider.Calls (4).Name = Sedlib.Text.To_Text ("after"),
         "r resource name");

      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 3,
         "extended mixed provider call-order records three output events");
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Automatic_Print,
         "extended mixed script emits automatic output first");
      Assert (Event.Text = Sedlib.Text.To_Text ("p"), "automatic payload");
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 2);
      Assert
        (Event.Kind = Sedlib.Output.Resource_Read_Output,
         "R output follows automatic output");
      Assert (Event.Text = Sedlib.Text.To_Text ("record-rec"), "R payload");
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 3);
      Assert
        (Event.Kind = Sedlib.Output.Resource_Read_Output,
         "r output follows R output");
      Assert (Event.Text = Sedlib.Text.To_Text ("resource-after"), "r payload");
   end Extended_Mixed_Resource_Provider_Calls_Preserve_Script_Order;

   procedure Resource_Read_After_N_Preserves_Event_Order
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("n;r after");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF & "b" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Named_Read_Provider;
      Result   : Sedlib.Execution.Execution_Result;
      Event    : Sedlib.Output.Output_Event;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert (Result.Succeeded, "resource after n execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 3,
         "n, automatic output, and deferred resource output are recorded");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Automatic_Print,
         "n first emits current pattern");
      Assert (Event.Text = Sedlib.Text.To_Text ("a"), "n output payload");
      Assert (Event.Input_Line = 1, "n output uses first input line");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 2);
      Assert
        (Event.Kind = Sedlib.Output.Automatic_Print,
         "fallthrough emits replacement pattern");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("b"),
         "fallthrough output payload");
      Assert (Event.Input_Line = 2, "fallthrough output uses second input line");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 3);
      Assert
        (Event.Kind = Sedlib.Output.Resource_Read_Output,
         "resource output follows second automatic print");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("resource-after"),
         "resource after n payload");
      Assert (Event.Input_Line = 2, "resource after n uses second input line");
   end Resource_Read_After_N_Preserves_Event_Order;

   procedure Resource_Read_After_Append_Next_Preserves_Event_Order
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("N;r after");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF & "b" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Named_Read_Provider;
      Result   : Sedlib.Execution.Execution_Result;
      Event    : Sedlib.Output.Output_Event;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert (Result.Succeeded, "resource after N execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 2,
         "N fallthrough output and deferred resource output are recorded");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Automatic_Print,
         "N first emits multiline pattern");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("a" & ASCII.LF & "b"),
         "N output payload includes internal LF");
      Assert (Event.Input_Line = 2, "N output uses appended input line");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 2);
      Assert
        (Event.Kind = Sedlib.Output.Resource_Read_Output,
         "resource output follows multiline automatic print");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("resource-after"),
         "resource after N payload");
      Assert (Event.Input_Line = 2, "resource after N uses appended input line");
   end Resource_Read_After_Append_Next_Preserves_Event_Order;

   procedure Resource_Read_After_D_Restart_Uses_Remaining_Line_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("1N;/first/D;r after");
      Source   : Two_Source_Record_Source;
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Named_Read_Provider;
      Result   : Sedlib.Execution.Execution_Result;
      Event    : Sedlib.Output.Output_Event;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert (Result.Succeeded, "resource after D restart execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 2,
         "D restart leaves automatic and deferred resource output");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Automatic_Print,
         "D restart first emits remaining pattern");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("second"),
         "D restart automatic payload is remaining logical line");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("source-two"),
         "D restart automatic output uses remaining source name");
      Assert
        (Event.Input_Line = 2,
         "D restart automatic output uses remaining line number");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 2);
      Assert
        (Event.Kind = Sedlib.Output.Resource_Read_Output,
         "resource after D restart is deferred after automatic print");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("resource-after"),
         "resource after D restart payload");
      Assert
        (Event.Source_Name = Sedlib.Text.To_Text ("source-two"),
         "resource after D restart uses remaining source name");
      Assert
        (Event.Input_Line = 2,
         "resource after D restart uses remaining line number");
   end Resource_Read_After_D_Restart_Uses_Remaining_Line_Metadata;

   procedure Range_Resource_Read_Preserves_Per_Record_Event_Order
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("2,3r after");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          ("a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Named_Read_Provider;
      Result   : Sedlib.Execution.Execution_Result;
      Event    : Sedlib.Output.Output_Event;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert (Result.Succeeded, "range resource output execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 5,
         "range-selected resource output is deferred per selected cycle");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert (Event.Kind = Sedlib.Output.Automatic_Print, "line 1 automatic");
      Assert (Event.Text = Sedlib.Text.To_Text ("a"), "line 1 payload");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 2);
      Assert (Event.Kind = Sedlib.Output.Automatic_Print, "line 2 automatic");
      Assert (Event.Text = Sedlib.Text.To_Text ("b"), "line 2 payload");
      Assert (Event.Input_Line = 2, "line 2 automatic metadata");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 3);
      Assert
        (Event.Kind = Sedlib.Output.Resource_Read_Output,
         "line 2 deferred resource output");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("resource-after"),
         "line 2 resource payload");
      Assert (Event.Input_Line = 2, "line 2 resource metadata");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 4);
      Assert (Event.Kind = Sedlib.Output.Automatic_Print, "line 3 automatic");
      Assert (Event.Text = Sedlib.Text.To_Text ("c"), "line 3 payload");
      Assert (Event.Input_Line = 3, "line 3 automatic metadata");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 5);
      Assert
        (Event.Kind = Sedlib.Output.Resource_Read_Output,
         "line 3 deferred resource output");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("resource-after"),
         "line 3 resource payload");
      Assert (Event.Input_Line = 3, "line 3 resource metadata");
   end Range_Resource_Read_Preserves_Per_Record_Event_Order;

   procedure Range_Change_Skips_Following_Selected_Resource_Read
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("2,3c changed;2,3r after");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          ("a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF
           & "d" & ASCII.LF);
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);

      Assert
        (Result.Succeeded,
         "range c skips following selected resource command without provider");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) =
           "a" & ASCII.LF & "changed" & ASCII.LF & "d" & ASCII.LF,
         "range c output is preserved without deferred resource output");
   end Range_Change_Skips_Following_Selected_Resource_Read;

   procedure Range_Change_Then_Resource_Read_Preserves_Event_Order
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("2,3c changed;4r after");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          ("a" & ASCII.LF & "b" & ASCII.LF & "c" & ASCII.LF
           & "d" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Named_Read_Provider;
      Result   : Sedlib.Execution.Execution_Result;
      Event    : Sedlib.Output.Output_Event;
   begin
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert (Result.Succeeded, "range c then resource execution succeeds");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 4,
         "range c emits once before later resource output");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert (Event.Kind = Sedlib.Output.Automatic_Print, "line 1 automatic");
      Assert (Event.Text = Sedlib.Text.To_Text ("a"), "line 1 payload");
      Assert (Event.Input_Line = 1, "line 1 metadata");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 2);
      Assert (Event.Kind = Sedlib.Output.Changed_Text, "range changed event");
      Assert (Event.Text = Sedlib.Text.To_Text ("changed"), "changed payload");
      Assert (Event.Input_Line = 3, "changed event uses range end line");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 3);
      Assert (Event.Kind = Sedlib.Output.Automatic_Print, "line 4 automatic");
      Assert (Event.Text = Sedlib.Text.To_Text ("d"), "line 4 payload");
      Assert (Event.Input_Line = 4, "line 4 metadata");

      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 4);
      Assert
        (Event.Kind = Sedlib.Output.Resource_Read_Output,
         "line 4 deferred resource output");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("resource-after"),
         "line 4 resource payload");
      Assert (Event.Input_Line = 4, "line 4 resource metadata");
   end Range_Change_Then_Resource_Read_Preserves_Event_Order;

   procedure Range_Resource_Read_Failure_Preserves_Selected_Output
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options  : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          ("one" & ASCII.LF & "two" & ASCII.LF & "three" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Exhausting_Record_Provider :=
        (Calls => 0, Empty_After => 0, Fail_On => 2);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Mode (Options, Sedlib.Options.Extended_Mode);
      Compiled := Sedlib.Compilation.Compile ("2,3R stream", Options);
      Assert
        (Sedlib.Compilation.Succeeded (Compiled),
         "range-selected R failure script compiles");

      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert
        (not Result.Succeeded,
         "second selected R provider failure fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         "second selected R provider failure is resource failure");
      Assert (Provider.Calls = 2, "provider reaches second selected read");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) =
           "one" & ASCII.LF & "two" & ASCII.LF & "record-1" & ASCII.LF,
         "accepted output before failing selected range read is preserved");
      Assert
        (Result.Statistics.Input_Records_Read = 3,
         "failing selected range read occurs on third input record");
      Assert
        (Result.Statistics.Output_Events_Emitted = 3,
         "failed selected range read counts accepted events only");
      Assert
        (Result.Statistics.Output_Bytes_Emitted = 17,
         "failed selected range read counts accepted bytes only");
   end Range_Resource_Read_Failure_Preserves_Selected_Output;

   procedure Range_Resource_Write_Failure_Preserves_Selected_Output
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("2,3w out");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          ("one" & ASCII.LF & "two" & ASCII.LF & "three" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Counting_Write_Provider :=
        (Writes          => 0,
         Fail_On         => 2,
         Last_Write_Text => Sedlib.Text.Empty_Text,
         Last_Terminated => False);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert
        (not Result.Succeeded,
         "second selected w provider failure fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         "second selected w provider failure is resource failure");
      Assert (Provider.Writes = 2, "provider reaches second selected write");
      Assert
        (Provider.Last_Write_Text = Sedlib.Text.To_Text ("three"),
         "failing write sees selected third pattern space");
      Assert (Provider.Last_Terminated, "failing write preserves terminator");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) =
           "one" & ASCII.LF & "two" & ASCII.LF,
         "accepted output before failing selected range write is preserved");
      Assert
        (Result.Statistics.Input_Records_Read = 3,
         "failing selected range write occurs on third input record");
      Assert
        (Result.Statistics.Output_Events_Emitted = 2,
         "failed selected range write counts accepted events only");
      Assert
        (Result.Statistics.Output_Bytes_Emitted = 8,
         "failed selected range write counts accepted bytes only");
   end Range_Resource_Write_Failure_Preserves_Selected_Output;

   procedure Resource_Read_Output_Sink_Rejection_Preserves_Source_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("r data");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF, "named-input");
      Sink     : Reject_After_Accepting_Sink :=
        (Calls           => 0,
         Accept_Before   => 1,
         Accepted_Kind   => Sedlib.Output.Automatic_Print,
         Rejected_Kind   => Sedlib.Output.Automatic_Print,
         Rejected_Line   => 0,
         Rejected_Source => Sedlib.Text.Empty_Text);
      Provider : aliased Fake_Provider :=
        (Read_Text       => Sedlib.Text.To_Text ("resource"),
         Read_Terminated => True,
         others          => <>);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert (not Result.Succeeded, "resource output sink rejection fails");
      Assert
        (Result.Termination = Sedlib.Execution.Output_Failure,
         "resource output rejection terminates as output failure");
      Assert (Sink.Calls = 2, "sink rejects the deferred resource event");
      Assert
        (Sink.Accepted_Kind = Sedlib.Output.Automatic_Print,
         "automatic output is accepted before resource output");
      Assert
        (Sink.Rejected_Kind = Sedlib.Output.Resource_Read_Output,
         "rejected event is the deferred resource output");
      Assert (Sink.Rejected_Line = 1, "rejected resource event has input line");
      Assert
        (Sink.Rejected_Source = Sedlib.Text.To_Text ("named-input"),
         "rejected resource event preserves source name");
      Assert
        (Result.Statistics.Output_Events_Emitted = 1,
         "only accepted automatic output is counted");
   end Resource_Read_Output_Sink_Rejection_Preserves_Source_Metadata;

   procedure Resource_Read_Output_Sink_Rejection_Uses_Second_Source_Metadata
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("2r data");
      Source   : Two_Source_Record_Source;
      Sink     : Reject_After_Accepting_Sink :=
        (Calls           => 0,
         Accept_Before   => 2,
         Accepted_Kind   => Sedlib.Output.Automatic_Print,
         Rejected_Kind   => Sedlib.Output.Automatic_Print,
         Rejected_Line   => 0,
         Rejected_Source => Sedlib.Text.Empty_Text);
      Provider : aliased Fake_Provider :=
        (Read_Text       => Sedlib.Text.To_Text ("resource"),
         Read_Terminated => True,
         others          => <>);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert (not Result.Succeeded, "second-source resource output rejection fails");
      Assert
        (Result.Termination = Sedlib.Execution.Output_Failure,
         "second-source resource output rejection is an output failure");
      Assert (Sink.Calls = 3, "sink rejects deferred resource event");
      Assert
        (Sink.Rejected_Kind = Sedlib.Output.Resource_Read_Output,
         "rejected event is resource output");
      Assert (Sink.Rejected_Line = 2, "rejected resource event has line 2");
      Assert
        (Sink.Rejected_Source = Sedlib.Text.To_Text ("source-two"),
         "rejected resource event uses second source metadata");
      Assert
        (Result.Statistics.Input_Records_Read = 2,
         "both records are read before deferred resource output rejection");
      Assert
        (Result.Statistics.Output_Events_Emitted = 2,
         "only accepted automatic outputs are counted");
   end Resource_Read_Output_Sink_Rejection_Uses_Second_Source_Metadata;

   procedure Resource_Read_Output_Rejection_After_Accepted_Deferred_Event
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("r before;r after");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("p" & ASCII.LF, "named-input");
      Sink     : Reject_After_Accepting_Sink :=
        (Calls           => 0,
         Accept_Before   => 2,
         Accepted_Kind   => Sedlib.Output.Automatic_Print,
         Rejected_Kind   => Sedlib.Output.Automatic_Print,
         Rejected_Line   => 0,
         Rejected_Source => Sedlib.Text.Empty_Text);
      Provider : aliased Named_Read_Provider;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert
        (not Result.Succeeded,
         "second deferred resource output rejection fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Output_Failure,
         "second deferred resource output rejection is output failure");
      Assert (Sink.Calls = 3, "sink rejects the second deferred resource event");
      Assert
        (Sink.Accepted_Kind = Sedlib.Output.Resource_Read_Output,
         "first deferred resource event is accepted before rejection");
      Assert
        (Sink.Rejected_Kind = Sedlib.Output.Resource_Read_Output,
         "second deferred resource event is rejected");
      Assert (Sink.Rejected_Line = 1, "rejected resource event keeps input line");
      Assert
        (Sink.Rejected_Source = Sedlib.Text.To_Text ("named-input"),
         "rejected resource event keeps source metadata");
      Assert
        (Result.Statistics.Output_Events_Emitted = 2,
         "only automatic output and first resource output are counted");
      Assert
        (Result.Statistics.Output_Bytes_Emitted = 18,
         "rejected resource output bytes are not counted");
   end Resource_Read_Output_Rejection_After_Accepted_Deferred_Event;

   procedure Resource_Read_Output_Limit_Fails_After_Automatic_Output
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("r data");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider :=
        (Read_Text       => Sedlib.Text.To_Text ("resource"),
         Read_Terminated => True,
         others          => <>);
      Options  : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Limits   : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Options);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Limits.Output_Bytes := 2;
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Options   => Options,
         Result    => Result,
         Resources => Provider'Access);

      Assert (not Result.Succeeded, "resource output byte limit fails");
      Assert
        (Result.Termination = Sedlib.Execution.Limit_Exceeded,
         "resource output byte limit terminates as limit exceeded");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "a" & ASCII.LF,
         "automatic output is preserved before resource output limit");
      Assert
        (Result.Statistics.Output_Events_Emitted = 1,
         "resource output limit counts only accepted automatic output");
      Assert
        (Result.Statistics.Output_Bytes_Emitted = 2,
         "resource output limit counts only accepted automatic bytes");
   end Resource_Read_Output_Limit_Fails_After_Automatic_Output;

   procedure Resource_Read_Output_Limit_Fails_After_Accepted_Deferred_Event
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("r before;r after");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("p" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Named_Read_Provider;
      Options  : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Limits   : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Options);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Limits.Output_Bytes := 18;
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Options   => Options,
         Result    => Result,
         Resources => Provider'Access);

      Assert
        (not Result.Succeeded,
         "resource output byte limit fails after accepted deferred event");
      Assert
        (Result.Termination = Sedlib.Execution.Limit_Exceeded,
         "resource output byte limit after deferred event is limit exceeded");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) =
           "p" & ASCII.LF & "resource-before" & ASCII.LF,
         "automatic output and first deferred resource output are preserved");
      Assert
        (Result.Statistics.Output_Events_Emitted = 2,
         "limit after deferred event counts accepted events only");
      Assert
        (Result.Statistics.Output_Bytes_Emitted = 18,
         "limit after deferred event counts accepted bytes only");
   end Resource_Read_Output_Limit_Fails_After_Accepted_Deferred_Event;

   procedure Resource_Read_Output_Cancellation_Preserves_Automatic_Output
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Flag : constant Boolean_Access := new Boolean'(False);
      Cancellation : aliased Flag_Cancellation := (Flag => Flag);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("r data");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Flagging_Sink := (Flag => Flag, Events => 0);
      Provider : aliased Fake_Provider :=
        (Read_Text       => Sedlib.Text.To_Text ("resource"),
         Read_Terminated => True,
         others          => <>);
      Result   : Sedlib.Execution.Execution_Result;

      procedure Assert_Cancellation_Diagnostic is
         Diag : Sedlib.Diagnostics.Diagnostic;
      begin
         Assert
           (Sedlib.Diagnostics.Length (Result.Diagnostics) = 1,
            "resource output cancellation records one diagnostic");
         Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
         Assert
           (Diag.Code = Sedlib.Diagnostics.Cancelled,
            "resource output cancellation reports stable diagnostic code");
         Assert
           (Diag.Identifier =
              Sedlib.Text.To_Text
                (Sedlib.Diagnostics.Identifier (Sedlib.Diagnostics.Cancelled)),
            "resource output cancellation reports stable diagnostic identifier");
         Assert
           (Diag.Domain = Sedlib.Diagnostics.Cancellation,
            "resource output cancellation reports cancellation domain");
         Assert
           (Diag.Severity = Sedlib.Diagnostics.Information,
            "resource output cancellation reports information severity");
      end Assert_Cancellation_Diagnostic;
   begin
      Sedlib.Execution.Execute
        (Program      => Sedlib.Compilation.Compiled_Program (Compiled),
         Source       => Source,
         Sink         => Sink,
         Result       => Result,
         Resources    => Provider'Access,
         Cancellation => Cancellation'Access);

      Assert (not Result.Succeeded, "resource output cancellation fails");
      Assert
        (Result.Termination = Sedlib.Execution.Cancelled,
         "resource output cancellation reports cancellation");
      Assert_Cancellation_Diagnostic;
      Assert (Sink.Events = 1, "resource output is not emitted after cancellation");
      Assert
        (Result.Statistics.Output_Events_Emitted = 1,
         "resource output cancellation counts accepted automatic output");
   end Resource_Read_Output_Cancellation_Preserves_Automatic_Output;

   procedure Resource_Read_Output_Cancellation_After_Accepted_Deferred_Event
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Flag : constant Boolean_Access := new Boolean'(False);
      Cancellation : aliased Flag_Cancellation := (Flag => Flag);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("r before;r after");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("p" & ASCII.LF, "named-input");
      Sink     : Flag_After_Accepting_Sink :=
        (Flag        => Flag,
         Events      => 0,
         Flag_After  => 2,
         Last_Kind   => Sedlib.Output.Automatic_Print,
         Last_Line   => 0,
         Last_Source => Sedlib.Text.Empty_Text);
      Provider : aliased Named_Read_Provider;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program      => Sedlib.Compilation.Compiled_Program (Compiled),
         Source       => Source,
         Sink         => Sink,
         Result       => Result,
         Resources    => Provider'Access,
         Cancellation => Cancellation'Access);

      Assert
        (not Result.Succeeded,
         "resource output cancellation after deferred event fails");
      Assert
        (Result.Termination = Sedlib.Execution.Cancelled,
         "resource output cancellation after deferred event is cancelled");
      Assert
        (Sedlib.Diagnostics.Length (Result.Diagnostics) = 1,
         "resource deferred cancellation records one diagnostic");
      Assert
        (Sedlib.Diagnostics.Element (Result.Diagnostics, 1).Code =
           Sedlib.Diagnostics.Cancelled,
         "resource deferred cancellation reports stable diagnostic code");
      Assert
        (Sedlib.Diagnostics.Element (Result.Diagnostics, 1).Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier (Sedlib.Diagnostics.Cancelled)),
         "resource deferred cancellation reports stable diagnostic identifier");
      Assert
        (Sedlib.Diagnostics.Element (Result.Diagnostics, 1).Domain =
           Sedlib.Diagnostics.Cancellation,
         "resource deferred cancellation reports cancellation domain");
      Assert
        (Sink.Events = 2,
         "second deferred resource output is not emitted after cancellation");
      Assert
        (Sink.Last_Kind = Sedlib.Output.Resource_Read_Output,
         "last accepted event is first deferred resource output");
      Assert (Sink.Last_Line = 1, "last accepted event keeps input line");
      Assert
        (Sink.Last_Source = Sedlib.Text.To_Text ("named-input"),
         "last accepted event keeps source metadata");
      Assert
        (Result.Statistics.Output_Events_Emitted = 2,
         "cancellation after deferred event counts accepted events only");
      Assert
        (Result.Statistics.Output_Bytes_Emitted = 18,
         "cancellation after deferred event counts accepted bytes only");
   end Resource_Read_Output_Cancellation_After_Accepted_Deferred_Event;

   procedure Resource_Write_Records_Selected_Pattern
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("2w out");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF & "b" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);
      Assert (Result.Succeeded, "w command succeeds with provider");
      Assert (Provider.Write_Count = 1, "addressed w writes once");
      Assert
        (Provider.Last_Write_Name = Sedlib.Text.To_Text ("out"),
         "w passes opaque resource name");
      Assert
        (Provider.Last_Write_Text = Sedlib.Text.To_Text ("b"),
         "w passes selected pattern space");
      Assert (Provider.Last_Terminated, "w preserves terminator state");
   end Resource_Write_Records_Selected_Pattern;

   procedure Resource_Write_After_Append_Next_Records_Multiline_Pattern
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("N;w joined");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("one" & ASCII.LF & "two" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert (Result.Succeeded, "w after N succeeds with provider");
      Assert (Provider.Write_Count = 1, "w after N writes once");
      Assert
        (Provider.Last_Write_Name = Sedlib.Text.To_Text ("joined"),
         "w after N passes opaque resource name");
      Assert
        (Provider.Last_Write_Text = Sedlib.Text.To_Text ("one" & ASCII.LF & "two"),
         "w after N writes the complete multiline pattern space");
      Assert
        (Provider.Last_Terminated,
         "w after N preserves the appended record terminator");
   end Resource_Write_After_Append_Next_Records_Multiline_Pattern;

   procedure Resource_Write_After_D_Restart_Records_Remaining_Pattern
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("1N;/first/D;w out");
      Source   : Two_Source_Record_Source;
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert (Result.Succeeded, "w after D restart succeeds with provider");
      Assert (Provider.Write_Count = 1, "w after D restart writes once");
      Assert
        (Provider.Last_Write_Name = Sedlib.Text.To_Text ("out"),
         "w after D restart passes opaque resource name");
      Assert
        (Provider.Last_Write_Text = Sedlib.Text.To_Text ("second"),
         "w after D restart writes the remaining pattern space");
      Assert
        (Provider.Last_Terminated,
         "w after D restart preserves remaining terminator state");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "second" & ASCII.LF,
         "w after D restart preserves automatic output");
   end Resource_Write_After_D_Restart_Records_Remaining_Pattern;

   procedure Resource_Command_Missing_Provider_Fails_When_Selected
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("w out");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
      Diag   : Sedlib.Diagnostics.Diagnostic;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (not Result.Succeeded, "selected w without provider fails");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         "missing provider is a resource failure");
      Assert
        (Sedlib.Diagnostics.Length (Result.Diagnostics) = 1,
         "missing provider reports one diagnostic");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Resource_Provider_Missing,
         "missing provider diagnostic code is stable");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text ("sedlib.resource-provider-missing"),
         "missing provider diagnostic identifier is stable");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Resource_Access,
         "missing provider diagnostic domain is resource access");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         "missing provider diagnostic severity is error");
      Assert
        (Diag.Detail =
           Sedlib.Text.To_Text ("resource command selected without provider"),
         "missing provider diagnostic detail is stable");
   end Resource_Command_Missing_Provider_Fails_When_Selected;

   procedure Unselected_Resource_Command_Does_Not_Need_Provider
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("2w out");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);
      Assert (Result.Succeeded, "unselected resource command does not fail");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "a" & ASCII.LF,
         "unselected resource command leaves normal output alone");
   end Unselected_Resource_Command_Does_Not_Need_Provider;

   procedure Resource_Read_Provider_Failure_Fails
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("r data");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider := (Fail_Read => True, others => <>);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);
      Assert_Resource_Diagnostic
        (Result,
         Sedlib.Diagnostics.Resource_Read_Failed,
         "resource read provider failure");
   end Resource_Read_Provider_Failure_Fails;

   procedure Resource_Read_Failure_Records_No_Resource_Event
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p;r data");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider := (Fail_Read => True, others => <>);
      Options  : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result   : Sedlib.Execution.Execution_Result;
      Event    : Sedlib.Output.Output_Event;
   begin
      Assert (Sedlib.Compilation.Succeeded (Compiled), "resource script compiles");
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Output.Strings.Set_Event_Recording (Sink, True);
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Options   => Options,
         Result    => Result,
         Resources => Provider'Access);

      Assert (not Result.Succeeded, "failing r stops execution");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         "failing r terminates as resource failure");
      Assert
        (Sedlib.Output.Strings.Recorded_Event_Count (Sink) = 1,
         "failed r records only already accepted output");
      Event := Sedlib.Output.Strings.Recorded_Event (Sink, 1);
      Assert
        (Event.Kind = Sedlib.Output.Explicit_Print,
         "failed r preserves explicit event kind");
      Assert
        (Event.Text = Sedlib.Text.To_Text ("a"),
         "failed r preserves explicit event text");
      Assert (Event.Has_Terminator, "failed r preserves explicit terminator");
   end Resource_Read_Failure_Records_No_Resource_Event;

   procedure Multi_Record_Resource_Read_Failure_Preserves_Accepted_Output
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Options  : Sedlib.Options.Compile_Options :=
        Sedlib.Options.Default_Compile_Options;
      Compiled : Sedlib.Compilation.Compilation_Result;
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("one" & ASCII.LF & "two" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Exhausting_Record_Provider :=
        (Calls => 0, Empty_After => 0, Fail_On => 2);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Mode (Options, Sedlib.Options.Extended_Mode);
      Compiled := Sedlib.Compilation.Compile ("R stream", Options);
      Assert
        (Sedlib.Compilation.Succeeded (Compiled),
         "multi-record R failure script compiles");

      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert
        (not Result.Succeeded,
         "later R failure fails multi-record execution");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         "later R failure terminates as resource failure");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) =
           "one" & ASCII.LF & "record-1" & ASCII.LF,
         "accepted first-cycle output remains after later R failure");
      Assert (Provider.Calls = 2, "provider read cursor reaches failing call");
      Assert
        (Result.Statistics.Input_Records_Read = 2,
         "later R failure reads the second input record");
      Assert
        (Result.Statistics.Output_Events_Emitted = 2,
         "later R failure counts accepted first-cycle events only");
      Assert
        (Result.Statistics.Output_Bytes_Emitted = 13,
         "later R failure counts accepted first-cycle bytes only");
   end Multi_Record_Resource_Read_Failure_Preserves_Accepted_Output;

   procedure Assert_Resource_Diagnostic
     (Result : Sedlib.Execution.Execution_Result;
      Code   : Sedlib.Diagnostics.Diagnostic_Code;
      Label  : String)
   is
   begin
      Assert (not Result.Succeeded, Label & " fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         Label & " terminates as resource failure");
      Assert
        (Sedlib.Diagnostics.Length (Result.Diagnostics) = 1,
         Label & " reports one diagnostic");
      Assert
        (Sedlib.Diagnostics.Element (Result.Diagnostics, 1).Code = Code,
         Label & " diagnostic code");
      Assert
        (Sedlib.Diagnostics.Element (Result.Diagnostics, 1).Domain =
           Sedlib.Diagnostics.Resource_Access,
         Label & " diagnostic domain");
      Assert
        (Sedlib.Diagnostics.Element (Result.Diagnostics, 1).Severity =
           Sedlib.Diagnostics.Error,
         Label & " diagnostic severity");
      Assert
        (Sedlib.Diagnostics.Element (Result.Diagnostics, 1).Identifier =
         Sedlib.Text.To_Text (Sedlib.Diagnostics.Identifier (Code)),
         Label & " diagnostic identifier");
   end Assert_Resource_Diagnostic;

   procedure Assert_Missing_Resource_Provider
     (Result : Sedlib.Execution.Execution_Result;
      Label  : String)
   is
      Diag : Sedlib.Diagnostics.Diagnostic;
   begin
      Assert (not Result.Succeeded, Label & " fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         Label & " terminates as resource failure");
      Assert
        (Sedlib.Diagnostics.Length (Result.Diagnostics) = 1,
         Label & " reports one diagnostic");
      Diag := Sedlib.Diagnostics.Element (Result.Diagnostics, 1);
      Assert
        (Diag.Code = Sedlib.Diagnostics.Resource_Provider_Missing,
         Label & " diagnostic code");
      Assert
        (Diag.Identifier =
           Sedlib.Text.To_Text
             (Sedlib.Diagnostics.Identifier
                (Sedlib.Diagnostics.Resource_Provider_Missing)),
         Label & " diagnostic identifier");
      Assert
        (Diag.Domain = Sedlib.Diagnostics.Resource_Access,
         Label & " diagnostic domain");
      Assert
        (Diag.Severity = Sedlib.Diagnostics.Error,
         Label & " diagnostic severity");
      Assert
        (Diag.Detail =
           Sedlib.Text.To_Text ("resource command selected without provider"),
         Label & " diagnostic detail");
   end Assert_Missing_Resource_Provider;

   procedure Mixed_Resource_Write_Failure_Reports_Diagnostic_After_Prior_Calls
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p;r before;w first;s/p/P/w sub;r after");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("p" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Recording_Provider := (Fail_On => 3, others => <>);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert_Resource_Diagnostic
        (Result,
         Sedlib.Diagnostics.Resource_Write_Failed,
         "mixed provider write failure");
      Assert (Provider.Count = 3, "mixed write failure stops on third call");
      Assert
        (Provider.Calls (1).Kind = Read_All_Call,
         "mixed write failure first call is r");
      Assert
        (Provider.Calls (2).Kind = Write_All_Call,
         "mixed write failure second call is command w");
      Assert
        (Provider.Calls (3).Kind = Write_All_Call,
         "mixed write failure third call is substitution w");
      Assert
        (Provider.Calls (3).Name = Sedlib.Text.To_Text ("sub"),
         "mixed write failure reports failing resource name in provider trace");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "p" & ASCII.LF,
         "mixed write failure preserves accepted explicit output");
      Assert
        (Result.Statistics.Output_Events_Emitted = 1,
         "mixed write failure counts accepted output only");
   end Mixed_Resource_Write_Failure_Reports_Diagnostic_After_Prior_Calls;

   procedure Mixed_Resource_Read_Failure_Reports_Diagnostic_After_Prior_Calls
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p;r before;w first;s/p/P/w sub;r after");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("p" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Recording_Provider := (Fail_On => 4, others => <>);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert_Resource_Diagnostic
        (Result,
         Sedlib.Diagnostics.Resource_Read_Failed,
         "mixed provider read failure");
      Assert (Provider.Count = 4, "mixed read failure stops on fourth call");
      Assert
        (Provider.Calls (1).Kind = Read_All_Call,
         "mixed read failure first call is r before");
      Assert
        (Provider.Calls (2).Kind = Write_All_Call,
         "mixed read failure second call is command w");
      Assert
        (Provider.Calls (3).Kind = Write_All_Call,
         "mixed read failure third call is substitution w");
      Assert
        (Provider.Calls (4).Kind = Read_All_Call,
         "mixed read failure fourth call is r after");
      Assert
        (Provider.Calls (4).Name = Sedlib.Text.To_Text ("after"),
         "mixed read failure reports failing resource name in provider trace");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "p" & ASCII.LF,
         "mixed read failure preserves accepted explicit output");
      Assert
        (Result.Statistics.Output_Events_Emitted = 1,
         "mixed read failure counts accepted output only");
   end Mixed_Resource_Read_Failure_Reports_Diagnostic_After_Prior_Calls;

   procedure Resource_Read_Unknown_Status_Maps_To_Read_Failure
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("r missing");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Status_Provider :=
        (Read_Status  => Sedlib.Resources.Unknown_Resource,
         Write_Status => Sedlib.Resources.Resource_Success);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);
      Assert_Resource_Diagnostic
        (Result,
         Sedlib.Diagnostics.Resource_Read_Failed,
         "unknown read status");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "unknown read status fails before automatic output");
   end Resource_Read_Unknown_Status_Maps_To_Read_Failure;

   procedure Resource_Read_Access_Denied_Status_Maps_To_Read_Failure
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("r denied");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Status_Provider :=
        (Read_Status  => Sedlib.Resources.Access_Denied,
         Write_Status => Sedlib.Resources.Resource_Success);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);
      Assert_Resource_Diagnostic
        (Result,
         Sedlib.Diagnostics.Resource_Read_Failed,
         "access denied read status");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "access denied read status fails before automatic output");
   end Resource_Read_Access_Denied_Status_Maps_To_Read_Failure;

   procedure Resource_Write_Provider_Failure_Fails
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("w out");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider := (Fail_Write => True, others => <>);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);
      Assert_Resource_Diagnostic
        (Result,
         Sedlib.Diagnostics.Resource_Write_Failed,
         "resource write provider failure");
   end Resource_Write_Provider_Failure_Fails;

   procedure Multi_Record_Resource_Write_Failure_Preserves_Accepted_Output
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("w out");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("one" & ASCII.LF & "two" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Counting_Write_Provider :=
        (Writes          => 0,
         Fail_On         => 2,
         Last_Write_Text => Sedlib.Text.Empty_Text,
         Last_Terminated => False);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert
        (not Result.Succeeded,
         "later w failure fails multi-record execution");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         "later w failure terminates as resource failure");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "one" & ASCII.LF,
         "accepted first-cycle automatic output remains after later w failure");
      Assert (Provider.Writes = 2, "provider write cursor reaches failing call");
      Assert
        (Result.Statistics.Input_Records_Read = 2,
         "later w failure reads the second input record");
      Assert
        (Result.Statistics.Output_Events_Emitted = 1,
         "later w failure counts accepted first-cycle automatic output only");
      Assert
        (Result.Statistics.Output_Bytes_Emitted = 4,
         "later w failure counts accepted first-cycle bytes only");
   end Multi_Record_Resource_Write_Failure_Preserves_Accepted_Output;

   procedure Multiline_Resource_Write_Failure_Preserves_Atomic_Output
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("N;w out");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("one" & ASCII.LF & "two" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Counting_Write_Provider :=
        (Writes          => 0,
         Fail_On         => 1,
         Last_Write_Text => Sedlib.Text.Empty_Text,
         Last_Terminated => False);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert
        (not Result.Succeeded,
         "multiline w provider failure fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         "multiline w provider failure terminates as resource failure");
      Assert (Provider.Writes = 1, "provider sees one full write attempt");
      Assert
        (Provider.Last_Write_Text = Sedlib.Text.To_Text ("one" & ASCII.LF & "two"),
         "multiline w writes the complete pattern space");
      Assert
        (Provider.Last_Terminated,
         "multiline w preserves appended record terminator state");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "multiline w failure stops before automatic output");
      Assert
        (Result.Statistics.Output_Events_Emitted = 0,
         "multiline w failure emits no output events");
      Assert
        (Result.Statistics.Output_Bytes_Emitted = 0,
         "multiline w failure emits no output bytes");
   end Multiline_Resource_Write_Failure_Preserves_Atomic_Output;

   procedure Resource_Write_Unknown_Status_Maps_To_Write_Failure
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("w missing");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Status_Provider :=
        (Read_Status  => Sedlib.Resources.Resource_Success,
         Write_Status => Sedlib.Resources.Unknown_Resource);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);
      Assert_Resource_Diagnostic
        (Result,
         Sedlib.Diagnostics.Resource_Write_Failed,
         "unknown write status");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "unknown write status fails before automatic output");
   end Resource_Write_Unknown_Status_Maps_To_Write_Failure;

   procedure Resource_Write_Access_Denied_Status_Maps_To_Write_Failure
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("w denied");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Status_Provider :=
        (Read_Status  => Sedlib.Resources.Resource_Success,
         Write_Status => Sedlib.Resources.Access_Denied);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);
      Assert_Resource_Diagnostic
        (Result,
         Sedlib.Diagnostics.Resource_Write_Failed,
         "access denied write status");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "access denied write status fails before automatic output");
   end Resource_Write_Access_Denied_Status_Maps_To_Write_Failure;

   procedure Resource_Preflight_Fails_Before_Unselected_Command
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("2r data");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Resource_Preflight
        (Options, Sedlib.Options.Fail_At_Preflight);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);
      Assert (not Result.Succeeded, "resource preflight fails without provider");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         "preflight missing provider is a resource failure");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "preflight failure occurs before input output");
   end Resource_Preflight_Fails_Before_Unselected_Command;

   procedure Resource_Preflight_Fails_Before_Unselected_Range
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("2,3r data");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Resource_Preflight
        (Options, Sedlib.Options.Fail_At_Preflight);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);

      Assert
        (not Result.Succeeded,
         "ranged resource preflight fails without provider");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         "ranged preflight missing provider is resource failure");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "ranged preflight failure occurs before input output");
      Assert
        (Result.Statistics.Input_Records_Read = 0,
         "ranged preflight failure reads no records");
      Assert
        (Result.Statistics.Output_Events_Emitted = 0,
         "ranged preflight failure emits no output");
   end Resource_Preflight_Fails_Before_Unselected_Range;

   procedure Fail_When_Executed_Allows_Unselected_Range_Without_Provider
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("2,3r data");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink   : Sedlib.Output.Strings.String_Sink;
      Result : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Result  => Result);

      Assert
        (Result.Succeeded,
         "default policy allows unselected ranged resource command");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "a" & ASCII.LF,
         "unselected ranged resource command preserves automatic output");
      Assert
        (Result.Statistics.Input_Records_Read = 1,
         "unselected ranged resource command reads input normally");
      Assert
        (Result.Statistics.Output_Events_Emitted = 1,
         "unselected ranged resource command emits automatic output");
   end Fail_When_Executed_Allows_Unselected_Range_Without_Provider;

   procedure Resource_Preflight_Fails_Before_Selected_Range
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("1,2w out");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink    : Sedlib.Output.Strings.String_Sink;
      Options : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result  : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Resource_Preflight
        (Options, Sedlib.Options.Fail_At_Preflight);
      Sedlib.Execution.Execute
        (Program => Sedlib.Compilation.Compiled_Program (Compiled),
         Source  => Source,
         Sink    => Sink,
         Options => Options,
         Result  => Result);

      Assert
        (not Result.Succeeded,
         "selected ranged resource preflight fails without provider");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         "selected ranged preflight missing provider is resource failure");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "",
         "selected ranged preflight failure occurs before input output");
      Assert
        (Result.Statistics.Input_Records_Read = 0,
         "selected ranged preflight failure reads no records");
   end Resource_Preflight_Fails_Before_Selected_Range;

   procedure Resource_Read_Exception_Becomes_Resource_Failure
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("r data");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider := (Raise_Read => True, others => <>);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);
      Assert (not Result.Succeeded, "provider read exception fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         "provider read exception maps to resource failure");
      Assert_Resource_Diagnostic
        (Result,
         Sedlib.Diagnostics.Resource_Read_Failed,
         "resource read exception reports stable diagnostic code");
   end Resource_Read_Exception_Becomes_Resource_Failure;

   procedure Resource_Read_Exception_Preserves_Accepted_Output
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("p;r data");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider := (Raise_Read => True, others => <>);
      Options  : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Options.Set_Automatic_Output (Options, False);
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Options   => Options,
         Result    => Result,
         Resources => Provider'Access);
      Assert (not Result.Succeeded, "provider read exception fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         "provider read exception is a resource failure");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "a" & ASCII.LF,
         "accepted explicit output is preserved after resource failure");
      Assert
        (Result.Statistics.Output_Events_Emitted = 1,
         "statistics count only accepted output before resource failure");
   end Resource_Read_Exception_Preserves_Accepted_Output;

   procedure Resource_Write_Exception_Becomes_Resource_Failure
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("w out");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider := (Raise_Write => True, others => <>);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);
      Assert (not Result.Succeeded, "provider write exception fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         "provider write exception maps to resource failure");
      Assert_Resource_Diagnostic
        (Result,
         Sedlib.Diagnostics.Resource_Write_Failed,
         "resource write exception reports stable diagnostic code");
   end Resource_Write_Exception_Becomes_Resource_Failure;

   procedure Range_Resource_Read_Exception_Preserves_Selected_Output
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("2,3r data");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          ("one" & ASCII.LF & "two" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider := (Raise_Read => True, others => <>);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert
        (not Result.Succeeded,
         "range-selected read callback exception fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         "range-selected read callback exception maps to resource failure");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "one" & ASCII.LF,
         "accepted output before selected read exception is preserved");
      Assert
        (Result.Statistics.Input_Records_Read = 2,
         "selected read exception occurs on second input record");
      Assert
        (Result.Statistics.Output_Events_Emitted = 1,
         "selected read exception counts accepted events only");
      Assert
        (Sedlib.Diagnostics.Length (Result.Diagnostics) = 1,
         "selected read exception records one diagnostic");
      Assert
        (Sedlib.Diagnostics.Element (Result.Diagnostics, 1).Code =
           Sedlib.Diagnostics.Resource_Read_Failed,
         "selected read exception diagnostic code");
   end Range_Resource_Read_Exception_Preserves_Selected_Output;

   procedure Range_Resource_Write_Exception_Preserves_Selected_Output
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("2,3w out");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source
          ("one" & ASCII.LF & "two" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider := (Raise_Write => True, others => <>);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Result    => Result,
         Resources => Provider'Access);

      Assert
        (not Result.Succeeded,
         "range-selected write callback exception fails execution");
      Assert
        (Result.Termination = Sedlib.Execution.Resource_Failure,
         "range-selected write callback exception maps to resource failure");
      Assert
        (Sedlib.Output.Strings.Output_String (Sink) = "one" & ASCII.LF,
         "accepted output before selected write exception is preserved");
      Assert
        (Result.Statistics.Input_Records_Read = 2,
         "selected write exception occurs on second input record");
      Assert
        (Result.Statistics.Output_Events_Emitted = 1,
         "selected write exception counts accepted events only");
      Assert
        (Sedlib.Diagnostics.Length (Result.Diagnostics) = 1,
         "selected write exception records one diagnostic");
      Assert
        (Sedlib.Diagnostics.Element (Result.Diagnostics, 1).Code =
           Sedlib.Diagnostics.Resource_Write_Failed,
         "selected write exception diagnostic code");
   end Range_Resource_Write_Exception_Preserves_Selected_Output;

   procedure Resource_Callback_Exception_Can_Propagate
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("r data");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider := (Raise_Read => True, others => <>);
      Options  : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result   : Sedlib.Execution.Execution_Result;
      Raised   : Boolean := False;
   begin
      Sedlib.Options.Set_Callback_Policy
        (Options, Sedlib.Options.Propagate_Callback_Exceptions);
      begin
         Sedlib.Execution.Execute
           (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
            Source    => Source,
            Sink      => Sink,
            Options   => Options,
            Result    => Result,
            Resources => Provider'Access);
      exception
         when Program_Error =>
            Raised := True;
      end;

      Assert (Raised, "provider exception propagates when configured");
   end Resource_Callback_Exception_Can_Propagate;

   procedure Resource_Read_Pending_Event_Limit_Fails_Execution
     (Test : in out AUnit.Test_Cases.Test_Case'Class)
   is
      pragma Unreferenced (Test);
      Compiled : constant Sedlib.Compilation.Compilation_Result :=
        Sedlib.Compilation.Compile ("r data");
      Source : Sedlib.Input.Strings.String_Source :=
        Sedlib.Input.Strings.To_Source ("a" & ASCII.LF);
      Sink     : Sedlib.Output.Strings.String_Sink;
      Provider : aliased Fake_Provider :=
        (Read_Text => Sedlib.Text.To_Text ("resource"), others => <>);
      Options  : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Limits   : Sedlib.Options.Execution_Limits :=
        Sedlib.Options.Limits (Options);
      Result   : Sedlib.Execution.Execution_Result;
   begin
      Limits.Pending_Append_Events := 0;
      Sedlib.Options.Set_Limits (Options, Limits);
      Sedlib.Execution.Execute
        (Program   => Sedlib.Compilation.Compiled_Program (Compiled),
         Source    => Source,
         Sink      => Sink,
         Options   => Options,
         Result    => Result,
         Resources => Provider'Access);
      Assert (not Result.Succeeded, "resource pending event limit fails");
      Assert
        (Result.Termination = Sedlib.Execution.Limit_Exceeded,
         "resource pending event limit terminates with limit exceeded");
   end Resource_Read_Pending_Event_Limit_Fails_Execution;

   overriding procedure Register_Tests (Test : in out Test_Case) is
      use AUnit.Test_Cases.Registration;
   begin
      Register_Routine
        (Test,
         Extended_R_Reads_Resource_Record'Access,
         "R reads resource record");
      Register_Routine
        (Test,
         Repeated_R_Uses_Provider_Cursor_For_Same_Resource'Access,
         "R advances provider cursor for same resource");
      Register_Routine
        (Test,
         Repeated_R_Uses_Independent_Named_Resource_Cursors'Access,
         "R keeps independent provider cursors by resource");
      Register_Routine
        (Test,
         Extended_R_Empty_Successful_Record_Is_Emitted'Access,
         "R empty successful record is emitted");
      Register_Routine
        (Test,
         Extended_R_Failure_After_Previous_Record_Preserves_Output'Access,
         "R failure after previous record preserves output");
      Register_Routine
        (Test,
         Extended_W_Writes_First_Logical_Line'Access,
         "W writes first logical line");
      Register_Routine
        (Test,
         Extended_R_Missing_Provider_Terminates_As_Resource_Failure'Access,
         "R missing provider terminates as resource failure");
      Register_Routine
        (Test,
         Extended_W_Provider_Failure_Terminates_As_Resource_Failure'Access,
         "W provider failure terminates as resource failure");
      Register_Routine
        (Test,
         Resource_Read_Flushes_After_Automatic_Output'Access,
         "resource read flushes after automatic output");
      Register_Routine
        (Test,
         Resource_Read_Records_Structured_Event'Access,
         "resource read records structured event");
      Register_Routine
        (Test,
         Resource_Read_Output_Uses_Selected_Source_Metadata'Access,
         "resource read output uses selected source metadata");
      Register_Routine
        (Test,
         Multiple_Resource_Reads_Preserve_Output_Event_Order'Access,
         "multiple resource reads preserve output event order");
      Register_Routine
        (Test,
         Mixed_Resource_Read_Write_Provider_Calls_Preserve_Script_Order'Access,
         "mixed resource read write provider calls preserve script order");
      Register_Routine
        (Test,
         Extended_Mixed_Resource_Provider_Calls_Preserve_Script_Order'Access,
         "extended mixed resource provider calls preserve script order");
      Register_Routine
        (Test,
         Mixed_Resource_Write_Failure_Reports_Diagnostic_After_Prior_Calls'Access,
         "mixed resource write failure reports diagnostic after prior calls");
      Register_Routine
        (Test,
         Mixed_Resource_Read_Failure_Reports_Diagnostic_After_Prior_Calls'Access,
         "mixed resource read failure reports diagnostic after prior calls");
      Register_Routine
        (Test,
         Resource_Read_After_N_Preserves_Event_Order'Access,
         "resource read after n preserves event order");
      Register_Routine
        (Test,
         Resource_Read_After_Append_Next_Preserves_Event_Order'Access,
         "resource read after N preserves event order");
      Register_Routine
        (Test,
         Resource_Read_After_D_Restart_Uses_Remaining_Line_Metadata'Access,
         "resource read after D restart uses remaining line metadata");
      Register_Routine
        (Test,
         Range_Resource_Read_Preserves_Per_Record_Event_Order'Access,
         "range resource read preserves per-record event order");
      Register_Routine
        (Test,
         Range_Change_Skips_Following_Selected_Resource_Read'Access,
         "range change skips following selected resource read");
      Register_Routine
        (Test,
         Range_Change_Then_Resource_Read_Preserves_Event_Order'Access,
         "range change then resource read preserves event order");
      Register_Routine
        (Test,
         Range_Resource_Read_Failure_Preserves_Selected_Output'Access,
         "range resource read failure preserves selected output");
      Register_Routine
        (Test,
         Range_Resource_Write_Failure_Preserves_Selected_Output'Access,
         "range resource write failure preserves selected output");
      Register_Routine
        (Test,
         Resource_Read_Output_Sink_Rejection_Preserves_Source_Metadata'Access,
         "resource read output sink rejection preserves source metadata");
      Register_Routine
        (Test,
         Resource_Read_Output_Sink_Rejection_Uses_Second_Source_Metadata'Access,
         "resource read output sink rejection uses second source metadata");
      Register_Routine
        (Test,
         Resource_Read_Output_Rejection_After_Accepted_Deferred_Event'Access,
         "resource read output rejection after accepted deferred event");
      Register_Routine
        (Test,
         Resource_Read_Output_Limit_Fails_After_Automatic_Output'Access,
         "resource read output limit fails after automatic output");
      Register_Routine
        (Test,
         Resource_Read_Output_Limit_Fails_After_Accepted_Deferred_Event'Access,
         "resource read output limit fails after accepted deferred event");
      Register_Routine
        (Test,
         Resource_Read_Output_Cancellation_Preserves_Automatic_Output'Access,
         "resource read output cancellation preserves automatic output");
      Register_Routine
        (Test,
         Resource_Read_Output_Cancellation_After_Accepted_Deferred_Event'Access,
         "resource read output cancellation after accepted deferred event");
      Register_Routine
        (Test,
         Resource_Write_Records_Selected_Pattern'Access,
         "resource write records selected pattern");
      Register_Routine
        (Test,
         Resource_Write_After_Append_Next_Records_Multiline_Pattern'Access,
         "resource write after N records multiline pattern");
      Register_Routine
        (Test,
         Resource_Write_After_D_Restart_Records_Remaining_Pattern'Access,
         "resource write after D restart records remaining pattern");
      Register_Routine
        (Test,
         Resource_Command_Missing_Provider_Fails_When_Selected'Access,
         "resource command missing provider fails when selected");
      Register_Routine
        (Test,
         Unselected_Resource_Command_Does_Not_Need_Provider'Access,
         "unselected resource command does not need provider");
      Register_Routine
        (Test,
         Resource_Read_Provider_Failure_Fails'Access,
         "resource read provider failure fails");
      Register_Routine
        (Test,
         Resource_Read_Failure_Records_No_Resource_Event'Access,
         "resource read failure records no resource event");
      Register_Routine
        (Test,
         Multi_Record_Resource_Read_Failure_Preserves_Accepted_Output'Access,
         "multi-record resource read failure preserves accepted output");
      Register_Routine
        (Test,
         Resource_Read_Unknown_Status_Maps_To_Read_Failure'Access,
         "resource read unknown status maps to read failure");
      Register_Routine
        (Test,
         Resource_Read_Access_Denied_Status_Maps_To_Read_Failure'Access,
         "resource read access denied status maps to read failure");
      Register_Routine
        (Test,
         Resource_Write_Provider_Failure_Fails'Access,
         "resource write provider failure fails");
      Register_Routine
        (Test,
         Multi_Record_Resource_Write_Failure_Preserves_Accepted_Output'Access,
         "multi-record resource write failure preserves accepted output");
      Register_Routine
        (Test,
         Multiline_Resource_Write_Failure_Preserves_Atomic_Output'Access,
         "multiline resource write failure preserves atomic output");
      Register_Routine
        (Test,
         Resource_Write_Unknown_Status_Maps_To_Write_Failure'Access,
         "resource write unknown status maps to write failure");
      Register_Routine
        (Test,
         Resource_Write_Access_Denied_Status_Maps_To_Write_Failure'Access,
         "resource write access denied status maps to write failure");
      Register_Routine
        (Test,
         Resource_Preflight_Fails_Before_Unselected_Command'Access,
         "resource preflight fails before unselected command");
      Register_Routine
        (Test,
         Resource_Preflight_Fails_Before_Unselected_Range'Access,
         "resource preflight fails before unselected range");
      Register_Routine
        (Test,
         Fail_When_Executed_Allows_Unselected_Range_Without_Provider'Access,
         "fail when executed allows unselected range without provider");
      Register_Routine
        (Test,
         Resource_Preflight_Fails_Before_Selected_Range'Access,
         "resource preflight fails before selected range");
      Register_Routine
        (Test,
         Resource_Read_Exception_Becomes_Resource_Failure'Access,
         "resource read exception becomes resource failure");
      Register_Routine
        (Test,
         Resource_Read_Exception_Preserves_Accepted_Output'Access,
         "resource read exception preserves accepted output");
      Register_Routine
        (Test,
         Resource_Write_Exception_Becomes_Resource_Failure'Access,
         "resource write exception becomes resource failure");
      Register_Routine
        (Test,
         Range_Resource_Read_Exception_Preserves_Selected_Output'Access,
         "range resource read exception preserves selected output");
      Register_Routine
        (Test,
         Range_Resource_Write_Exception_Preserves_Selected_Output'Access,
         "range resource write exception preserves selected output");
      Register_Routine
        (Test,
         Resource_Callback_Exception_Can_Propagate'Access,
         "resource callback exception can propagate");
      Register_Routine
        (Test,
         Resource_Read_Pending_Event_Limit_Fails_Execution'Access,
         "resource read pending event limit fails execution");
   end Register_Tests;
end Sedlib_Test_Suite.Resources;
