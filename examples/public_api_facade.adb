with Ada.Text_IO;
with Sedlib;
with Sedlib.Compilation;
with Sedlib.Convenience;
with Sedlib.Text;

procedure Public_API_Facade is
   Compiled : constant Sedlib.Convenience.Compilation_Result :=
     Sedlib.Convenience.Compile ("s/world/facade/");
   Result   : Sedlib.Convenience.Transform_Result;
begin
   if Sedlib.Library_Name /= "sedlib"
     or else not Sedlib.Compilation.Succeeded (Compiled)
   then
      Ada.Text_IO.Put_Line ("public API failed");
      return;
   end if;

   Result :=
     Sedlib.Convenience.Transform
       (Sedlib.Compilation.Compiled_Program (Compiled),
        "hello world" & ASCII.LF);

   if Result.Execution.Succeeded then
      Ada.Text_IO.Put (Sedlib.Text.To_String (Result.Output));
   else
      Ada.Text_IO.Put_Line ("execution failed");
   end if;
end Public_API_Facade;
