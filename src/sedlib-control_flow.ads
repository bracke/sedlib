with Sedlib.Diagnostics;
with Sedlib.Execution;
with Sedlib.Options;
with Sedlib.Programs;

private package Sedlib.Control_Flow is
   procedure Resolve_Target
     (Program       : Sedlib.Programs.Program;
      PC            : Positive;
      Next_PC       : out Positive;
      End_Of_Script : out Boolean);

   function Execute_Branch
     (Program                  : Sedlib.Programs.Program;
      PC                       : Positive;
      Kind                     : Sedlib.Programs.Operation_Kind;
      Limits                   : Sedlib.Options.Execution_Limits;
      Diagnostics              : in out Sedlib.Diagnostics.Diagnostic_List;
      Stats                    : in out Sedlib.Execution.Execution_Statistics;
      Branches_This_Cycle      : in out Natural;
      Substitution_Succeeded   : in out Boolean;
      Next_PC                  : out Positive;
      End_Of_Script            : out Boolean) return Boolean;
end Sedlib.Control_Flow;
