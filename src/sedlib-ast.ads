with Sedlib.Diagnostics;
with Sedlib.Text;

private package Sedlib.AST is
   type Label_Entry is record
      Name   : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Target : Natural := 0;
   end record;

   type Pending_Branch is record
      Name        : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Instruction : Positive := 1;
      Span        : Sedlib.Diagnostics.Source_Span :=
        Sedlib.Diagnostics.No_Source_Span;
   end record;

   type Group_Entry is record
      Instruction : Positive := 1;
      Span        : Sedlib.Diagnostics.Source_Span :=
        Sedlib.Diagnostics.No_Source_Span;
   end record;
end Sedlib.AST;
