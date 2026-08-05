with Ada.Exceptions;

package body Sedlib.Resource_Operations is
   use type Sedlib.Programs.Operation_Kind;

   function Exception_Diagnostic
     (Occurrence : Ada.Exceptions.Exception_Occurrence;
      Code       : Sedlib.Diagnostics.Diagnostic_Code)
      return Sedlib.Diagnostics.Diagnostic is
   begin
      return Sedlib.Diagnostics.Make
        (Code,
         Sedlib.Diagnostics.Error,
         Sedlib.Diagnostics.Resource_Access,
         Detail => Ada.Exceptions.Exception_Name (Occurrence));
   end Exception_Diagnostic;

   function Read
     (Provider  : in out Sedlib.Resources.Resource_Provider'Class;
      Kind      : Sedlib.Programs.Operation_Kind;
      Name      : Sedlib.Text.Text_Value;
      Propagate : Boolean;
      Reply     : out Sedlib.Resources.Resource_Result;
      Diagnostic : out Sedlib.Diagnostics.Diagnostic) return Boolean
   is
      Resource_Name : constant String := Sedlib.Text.To_String (Name);
   begin
      if Kind = Sedlib.Programs.Resource_Read then
         Reply := Provider.Read_All (Resource_Name);
      else
         Reply := Provider.Read_Record (Resource_Name);
      end if;

      Diagnostic := Sedlib.Diagnostics.Make
        (Sedlib.Diagnostics.Resource_Read_Failed,
         Sedlib.Diagnostics.Error,
         Sedlib.Diagnostics.Resource_Access);
      return True;
   exception
      when Occurrence : others =>
         if Propagate then
            Ada.Exceptions.Reraise_Occurrence (Occurrence);
         end if;

         Diagnostic :=
           Exception_Diagnostic
             (Occurrence, Sedlib.Diagnostics.Resource_Read_Failed);
         return False;
   end Read;

   function Write
     (Provider       : in out Sedlib.Resources.Resource_Provider'Class;
      Kind           : Sedlib.Programs.Operation_Kind;
      Name           : Sedlib.Text.Text_Value;
      Text           : Sedlib.Text.Text_Value;
      Has_Terminator : Boolean;
      Propagate      : Boolean;
      Reply          : out Sedlib.Resources.Resource_Result;
      Diagnostic     : out Sedlib.Diagnostics.Diagnostic) return Boolean
   is
      Resource_Name : constant String := Sedlib.Text.To_String (Name);
   begin
      if Kind = Sedlib.Programs.Resource_Write_First_Line then
         Reply :=
           Provider.Write_First_Line
             (Resource_Name, Text, Has_Terminator);
      else
         Reply :=
           Provider.Write_All
             (Resource_Name, Text, Has_Terminator);
      end if;

      Diagnostic := Sedlib.Diagnostics.Make
        (Sedlib.Diagnostics.Resource_Write_Failed,
         Sedlib.Diagnostics.Error,
         Sedlib.Diagnostics.Resource_Access);
      return True;
   exception
      when Occurrence : others =>
         if Propagate then
            Ada.Exceptions.Reraise_Occurrence (Occurrence);
         end if;

         Diagnostic :=
           Exception_Diagnostic
             (Occurrence, Sedlib.Diagnostics.Resource_Write_Failed);
         return False;
   end Write;
end Sedlib.Resource_Operations;
