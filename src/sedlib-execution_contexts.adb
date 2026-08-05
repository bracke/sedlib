package body Sedlib.Execution_Contexts is
   use type Sedlib.Programs.Compiled_Address_Kind;

   procedure Initialize_Range_State
     (Program    : Sedlib.Programs.Program;
      Active     : in out Boolean_Vectors.Vector;
      Start_Line : in out Natural_Vectors.Vector)
   is
   begin
      Active.Clear;
      Start_Line.Clear;

      for Index in 1 .. Sedlib.Programs.Instruction_Count (Program) loop
         Boolean_Vectors.Append
           (Active,
            Sedlib.Programs.First_Address_Kind (Program, Index) =
              Sedlib.Programs.Zero_Address);
         Natural_Vectors.Append (Start_Line, Initial_Line_Number);
      end loop;
   end Initialize_Range_State;
end Sedlib.Execution_Contexts;
