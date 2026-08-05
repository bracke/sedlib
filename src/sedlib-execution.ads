with Sedlib.Compilation;
with Sedlib.Diagnostics;
with Sedlib.Input;
with Sedlib.Options;
with Sedlib.Output;
with Sedlib.Output.Strings;
with Sedlib.Programs;
with Sedlib.Resources;
with Sedlib.Text;

package Sedlib.Execution is
   type Termination_Reason is
     (Completed_Input,
      Quit_Command,
      Quit_Without_Output_Command,
      Cancelled,
      Invalid_Program,
      Input_Failure,
      Output_Failure,
      Resource_Failure,
      Limit_Exceeded,
      Execution_Failure);

   type Execution_Statistics is record
      Input_Records_Read       : Natural := 0;
      Cycles_Completed         : Natural := 0;
      Instructions_Executed    : Natural := 0;
      Branches_Executed        : Natural := 0;
      Address_Matches          : Natural := 0;
      Substitutions_Attempted  : Natural := 0;
      Substitutions_Succeeded  : Natural := 0;
      Replacements_Performed   : Natural := 0;
      Output_Events_Emitted    : Natural := 0;
      Output_Bytes_Emitted     : Natural := 0;
      Max_Pattern_Space_Bytes  : Natural := 0;
      Max_Hold_Space_Bytes     : Natural := 0;
      Max_Pending_Output_Bytes : Natural := 0;
   end record;

   type Execution_Result is record
      Succeeded    : Boolean := False;
      Termination  : Termination_Reason := Execution_Failure;
      Diagnostics  : Sedlib.Diagnostics.Diagnostic_List :=
        Sedlib.Diagnostics.Empty_List;
      Statistics   : Execution_Statistics := (others => <>);
   end record;

   type Transform_Result is record
      Execution : Execution_Result;
      Output    : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
   end record;

   type Cancellation_Source is limited interface;
   function Is_Cancelled (Source : Cancellation_Source) return Boolean is abstract;

   procedure Execute
     (Program      : Sedlib.Programs.Program;
      Source       : in out Sedlib.Input.Record_Source'Class;
      Sink         : in out Sedlib.Output.Event_Sink'Class;
      Options      : Sedlib.Options.Execution_Options :=
        Sedlib.Options.Default_Execution_Options;
      Result       : out Execution_Result;
      Resources    : access Sedlib.Resources.Resource_Provider'Class := null;
      Cancellation : access Cancellation_Source'Class := null);

   function To_Transform_Result
     (Result : Execution_Result;
      Sink   : Sedlib.Output.Strings.String_Sink)
      return Transform_Result;

   function From_Compilation_Failure
     (Result : Sedlib.Compilation.Compilation_Result) return Transform_Result;
end Sedlib.Execution;
