with Sedlib.Diagnostics;
with Sedlib.Text;

package Sedlib.Resources is
   type Provider_Status is
     (Resource_Success,
      Unknown_Resource,
      Access_Denied,
      Operation_Failed);

   type Resource_Result is record
      Status         : Provider_Status := Resource_Success;
      Text           : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Has_Terminator : Boolean := False;
      Diagnostic     : Sedlib.Diagnostics.Diagnostic :=
        Sedlib.Diagnostics.Make
          (Sedlib.Diagnostics.Resource_Read_Failed,
           Sedlib.Diagnostics.Error,
           Sedlib.Diagnostics.Resource_Access);
   end record;

   type Resource_Provider is limited interface;

   function Read_All
     (Provider : in out Resource_Provider; Name : String) return Resource_Result
      is abstract;
   function Read_Record
     (Provider : in out Resource_Provider; Name : String) return Resource_Result
      is abstract;
   function Write_All
     (Provider       : in out Resource_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Resource_Result is abstract;
   function Write_First_Line
     (Provider       : in out Resource_Provider;
      Name           : String;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean) return Resource_Result is abstract;
end Sedlib.Resources;
