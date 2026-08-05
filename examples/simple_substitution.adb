with Ada.Text_IO;
with Sedlib.Convenience;
with Sedlib.Text;

procedure Simple_Substitution is
   Result : constant Sedlib.Convenience.Transform_Result :=
     Sedlib.Convenience.Transform
       ("s/world/sedlib/", "hello world" & ASCII.LF);
begin
   if Result.Execution.Succeeded then
      Ada.Text_IO.Put (Sedlib.Text.To_String (Result.Output));
   else
      Ada.Text_IO.Put_Line ("execution failed");
   end if;
end Simple_Substitution;
