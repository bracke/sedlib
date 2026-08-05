with Sedlib_Test_Suite.Addresses;
with Sedlib_Test_Suite.Control_Flow;
with Sedlib_Test_Suite.Convenience;
with Sedlib_Test_Suite.Cycle_Control;
with Sedlib_Test_Suite.Diagnostics;
with Sedlib_Test_Suite.Foundation;
with Sedlib_Test_Suite.IO;
with Sedlib_Test_Suite.List_Command;
with Sedlib_Test_Suite.Limits;
with Sedlib_Test_Suite.Output_Ordering;
with Sedlib_Test_Suite.Pattern_Spaces;
with Sedlib_Test_Suite.Properties;
with Sedlib_Test_Suite.Regexp_Adapter;
with Sedlib_Test_Suite.Resources;
with Sedlib_Test_Suite.Smoke;
with Sedlib_Test_Suite.Substitution;
with Sedlib_Test_Suite.Text_Commands;
with Sedlib_Test_Suite.Transliteration;

package body Sedlib_Test_Suite is
   function Suite return AUnit.Test_Suites.Access_Test_Suite is
      Result : constant AUnit.Test_Suites.Access_Test_Suite :=
        new AUnit.Test_Suites.Test_Suite;
   begin
      Result.Add_Test (new Sedlib_Test_Suite.Addresses.Test_Case);
      Result.Add_Test (new Sedlib_Test_Suite.Control_Flow.Test_Case);
      Result.Add_Test (new Sedlib_Test_Suite.Convenience.Test_Case);
      Result.Add_Test (new Sedlib_Test_Suite.Cycle_Control.Test_Case);
      Result.Add_Test (new Sedlib_Test_Suite.Diagnostics.Test_Case);
      Result.Add_Test (new Sedlib_Test_Suite.Foundation.Test_Case);
      Result.Add_Test (new Sedlib_Test_Suite.IO.Test_Case);
      Result.Add_Test (new Sedlib_Test_Suite.List_Command.Test_Case);
      Result.Add_Test (new Sedlib_Test_Suite.Limits.Test_Case);
      Result.Add_Test (new Sedlib_Test_Suite.Output_Ordering.Test_Case);
      Result.Add_Test (new Sedlib_Test_Suite.Pattern_Spaces.Test_Case);
      Result.Add_Test (new Sedlib_Test_Suite.Properties.Test_Case);
      Result.Add_Test (new Sedlib_Test_Suite.Regexp_Adapter.Test_Case);
      Result.Add_Test (new Sedlib_Test_Suite.Resources.Test_Case);
      Result.Add_Test (new Sedlib_Test_Suite.Smoke.Test_Case);
      Result.Add_Test (new Sedlib_Test_Suite.Substitution.Test_Case);
      Result.Add_Test (new Sedlib_Test_Suite.Text_Commands.Test_Case);
      Result.Add_Test (new Sedlib_Test_Suite.Transliteration.Test_Case);
      return Result;
   end Suite;
end Sedlib_Test_Suite;
