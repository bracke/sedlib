package body Sedlib.Control_Flow is
   use Sedlib.Diagnostics;
   use type Sedlib.Programs.Operation_Kind;

   procedure Resolve_Target
     (Program       : Sedlib.Programs.Program;
      PC            : Positive;
      Next_PC       : out Positive;
      End_Of_Script : out Boolean)
   is
      Target : constant Natural := Sedlib.Programs.Branch_Target (Program, PC);
   begin
      if Target = 0 then
         End_Of_Script := True;
         Next_PC := PC;
      else
         End_Of_Script := False;
         Next_PC := Positive (Target);
      end if;
   end Resolve_Target;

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
      End_Of_Script            : out Boolean) return Boolean
   is
      Should_Branch : Boolean := True;
      Was_Substituted : Boolean;
   begin
      Next_PC := PC + 1;
      End_Of_Script := False;

      case Kind is
         when Sedlib.Programs.Branch =>
            Should_Branch := True;
         when Sedlib.Programs.Branch_If_Substituted =>
            Was_Substituted := Substitution_Succeeded;
            Substitution_Succeeded := False;
            Should_Branch := Was_Substituted;
         when Sedlib.Programs.Branch_If_Not_Substituted =>
            Was_Substituted := Substitution_Succeeded;
            Substitution_Succeeded := False;
            Should_Branch := not Was_Substituted;
         when others =>
            Should_Branch := False;
      end case;

      if Branches_This_Cycle >= Limits.Branches_Per_Cycle then
         Append
           (Diagnostics,
            Make
              (Branch_Limit_Exceeded,
               Error,
               Limit_Enforcement,
               Limit   => Branches_Per_Cycle,
               Actual  => Branches_This_Cycle + 1,
               Allowed => Limits.Branches_Per_Cycle));
         return False;
      end if;

      Branches_This_Cycle := Branches_This_Cycle + 1;
      Stats.Branches_Executed := Stats.Branches_Executed + 1;

      if Should_Branch then
         Resolve_Target (Program, PC, Next_PC, End_Of_Script);
      end if;

      return True;
   end Execute_Branch;
end Sedlib.Control_Flow;
