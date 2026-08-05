with Ada.Containers.Indefinite_Vectors;
with Regexp;
with Sedlib.Diagnostics;
with Sedlib.Options;
with Sedlib.Text;

package Sedlib.Programs is
   type Program is private;

   Invalid_Program : constant Program;

   type Operation_Kind is
     (No_Operation,
      Print_Pattern,
      Print_First_Line,
      Delete_Pattern,
      Delete_First_Line,
      Quit_With_Output,
      Quit_Without_Output,
      Read_Next_Record,
      Append_Next_Record,
      Print_Line_Number,
      List_Pattern,
      Append_Text,
      Insert_Text,
      Change_Text,
      Copy_To_Hold,
      Append_To_Hold,
      Copy_From_Hold,
      Append_From_Hold,
      Exchange_Spaces,
      Transliterate,
      Branch,
      Branch_If_Substituted,
      Branch_If_Not_Substituted,
      Resource_Read,
      Resource_Read_Record,
      Resource_Write,
      Resource_Write_First_Line,
      Group_Guard,
      Substitute);

   type Byte_Value is mod 2 ** 8;
   type Byte_Translation_Table is array (Byte_Value) of Byte_Value;
   type Compiled_Address_Kind is
     (No_Address,
      Line_Address,
      Zero_Address,
      Final_Record_Address,
      Regexp_Pattern_Address,
      Periodic_Address,
      Relative_Count_Address,
      Next_Multiple_Address);

   function Is_Valid (Value : Program) return Boolean;
   function Script (Value : Program) return Sedlib.Text.Text_Value;
   function Compile_Mode (Value : Program) return Sedlib.Options.Language_Mode;
   function Program_Text_Mode (Value : Program) return Sedlib.Options.Text_Mode;
   function Static_Diagnostics (Value : Program)
      return Sedlib.Diagnostics.Diagnostic_List;
   function Instruction_Count (Value : Program) return Natural;
   function Kind (Value : Program; Index : Positive) return Operation_Kind;
   function Substitution_Expression
     (Value : Program; Index : Positive) return Regexp.Regexp;
   function Substitution_Replacement
     (Value : Program; Index : Positive) return Sedlib.Text.Text_Value;
   function Substitution_Global (Value : Program; Index : Positive) return Boolean;
   function Substitution_Print (Value : Program; Index : Positive) return Boolean;
   function Substitution_Case_Insensitive
     (Value : Program; Index : Positive) return Boolean;
   function Substitution_Occurrence
     (Value : Program; Index : Positive) return Natural;
   function Substitution_Has_Write
     (Value : Program; Index : Positive) return Boolean;
   function Substitution_Write_Name
     (Value : Program; Index : Positive) return Sedlib.Text.Text_Value;
   function Has_Numeric_Address (Value : Program; Index : Positive) return Boolean;
   function Numeric_Address (Value : Program; Index : Positive) return Natural;
   function Has_Final_Address (Value : Program; Index : Positive) return Boolean;
   function Has_Regexp_Address (Value : Program; Index : Positive) return Boolean;
   function Regexp_Address
     (Value : Program; Index : Positive) return Regexp.Regexp;
   function Periodic_First (Value : Program; Index : Positive) return Natural;
   function Periodic_Step (Value : Program; Index : Positive) return Positive;
   function Is_Negated (Value : Program; Index : Positive) return Boolean;
   function First_Address_Kind
     (Value : Program; Index : Positive) return Compiled_Address_Kind;
   function Second_Address_Kind
     (Value : Program; Index : Positive) return Compiled_Address_Kind;
   function Second_Numeric_Address
     (Value : Program; Index : Positive) return Natural;
   function Second_Regexp_Address
     (Value : Program; Index : Positive) return Regexp.Regexp;
   function Text_Operand
     (Value : Program; Index : Positive) return Sedlib.Text.Text_Value;
   function Translation
     (Value : Program; Index : Positive) return Byte_Translation_Table;
   function Transliteration_Source
     (Value : Program; Index : Positive) return Sedlib.Text.Text_Value;
   function Transliteration_Destination
     (Value : Program; Index : Positive) return Sedlib.Text.Text_Value;
   function Branch_Target (Value : Program; Index : Positive) return Natural;

   function Create
     (Script      : Sedlib.Text.Text_Value;
      Mode        : Sedlib.Options.Language_Mode;
      Text_Mode   : Sedlib.Options.Text_Mode;
      Diagnostics : Sedlib.Diagnostics.Diagnostic_List)
      return Program;

   procedure Append_Command
     (Value       : in out Program;
      Kind        : Operation_Kind;
      Has_Address : Boolean := False;
      Address     : Natural := 0);
   procedure Append_Substitution
     (Value       : in out Program;
      Expression  : Regexp.Regexp;
      Replacement : Sedlib.Text.Text_Value;
      Global      : Boolean;
      Print       : Boolean;
      Case_Insensitive : Boolean := False;
      Has_Address : Boolean := False;
      Address     : Natural := 0;
      Occurrence  : Natural := 0;
      Has_Write   : Boolean := False;
      Write_Name  : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text);
   procedure Append_Text_Command
     (Value       : in out Program;
      Kind        : Operation_Kind;
      Text        : Sedlib.Text.Text_Value;
      Has_Address : Boolean := False;
      Address     : Natural := 0);
   procedure Append_Transliteration
     (Value       : in out Program;
      Table       : Byte_Translation_Table;
      Source      : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Destination : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Has_Address : Boolean := False;
      Address     : Natural := 0);
   procedure Append_Branch
     (Value       : in out Program;
      Kind        : Operation_Kind;
      Target      : Natural := 0;
      Has_Address : Boolean := False;
      Address     : Natural := 0);
   procedure Set_Branch_Target
     (Value  : in out Program;
      Index  : Positive;
      Target : Natural);
   procedure Set_Regexp_Address
     (Value      : in out Program;
      Index      : Positive;
      Expression : Regexp.Regexp);
   procedure Set_Final_Address
     (Value : in out Program;
      Index : Positive);
   procedure Set_Zero_Address
     (Value : in out Program;
      Index : Positive);
   procedure Set_Periodic_Address
     (Value : in out Program;
      Index : Positive;
      First : Natural;
      Step  : Positive);
   procedure Set_Negated
     (Value : in out Program;
      Index : Positive);
   procedure Set_Second_Numeric_Address
     (Value   : in out Program;
      Index   : Positive;
      Address : Natural);
   procedure Set_Second_Final_Address
     (Value : in out Program;
      Index : Positive);
   procedure Set_Second_Regexp_Address
     (Value      : in out Program;
      Index      : Positive;
      Expression : Regexp.Regexp);
   procedure Set_Second_Relative_Count_Address
     (Value   : in out Program;
      Index   : Positive;
      Address : Natural);
   procedure Set_Second_Next_Multiple_Address
     (Value   : in out Program;
      Index   : Positive;
      Address : Natural);

private
   type Instruction is record
      Kind        : Operation_Kind := No_Operation;
      Expression  : Regexp.Regexp;
      Replacement : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Global      : Boolean := False;
      Print       : Boolean := False;
      Case_Insensitive : Boolean := False;
      Occurrence  : Natural := 0;
      Has_Write   : Boolean := False;
      Write_Name  : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Text        : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Table       : Byte_Translation_Table := [others => 0];
      Transliteration_Source_Text : Sedlib.Text.Text_Value :=
        Sedlib.Text.Empty_Text;
      Transliteration_Destination_Text : Sedlib.Text.Text_Value :=
        Sedlib.Text.Empty_Text;
      Target      : Natural := 0;
      Has_Address : Boolean := False;
      Address     : Natural := 0;
      Has_Final_Address : Boolean := False;
      Has_Zero_Address : Boolean := False;
      Has_Regexp_Address : Boolean := False;
      Address_Expression : Regexp.Regexp;
      Has_Periodic_Address : Boolean := False;
      Periodic_First_Value : Natural := 0;
      Periodic_Step_Value  : Positive := 1;
      Second_Kind : Compiled_Address_Kind := No_Address;
      Second_Address : Natural := 0;
      Second_Address_Expression : Regexp.Regexp;
      Negated     : Boolean := False;
   end record;

   package Instruction_Vectors is new Ada.Containers.Indefinite_Vectors
     (Index_Type   => Positive,
      Element_Type => Instruction);

   type Program is record
      Valid       : Boolean := False;
      Script_Text : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Mode_Value  : Sedlib.Options.Language_Mode := Sedlib.Options.Portable_Mode;
      Text_Value  : Sedlib.Options.Text_Mode := Sedlib.Options.Byte_Mode;
      Diags       : Sedlib.Diagnostics.Diagnostic_List :=
        Sedlib.Diagnostics.Empty_List;
      Instructions : Instruction_Vectors.Vector := Instruction_Vectors.Empty_Vector;
   end record;

   Invalid_Program : constant Program := (others => <>);
end Sedlib.Programs;
