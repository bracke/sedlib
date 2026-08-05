with Sedlib.Diagnostics;
with Sedlib.Programs;
with Sedlib.Resources;
with Sedlib.Text;

private package Sedlib.Resource_Operations is
   function Read
     (Provider  : in out Sedlib.Resources.Resource_Provider'Class;
      Kind      : Sedlib.Programs.Operation_Kind;
      Name      : Sedlib.Text.Text_Value;
      Propagate : Boolean;
      Reply     : out Sedlib.Resources.Resource_Result;
      Diagnostic : out Sedlib.Diagnostics.Diagnostic) return Boolean;

   function Write
     (Provider       : in out Sedlib.Resources.Resource_Provider'Class;
      Kind           : Sedlib.Programs.Operation_Kind;
      Name           : Sedlib.Text.Text_Value;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean;
      Propagate      : Boolean;
      Reply          : out Sedlib.Resources.Resource_Result;
      Diagnostic     : out Sedlib.Diagnostics.Diagnostic) return Boolean;
end Sedlib.Resource_Operations;
