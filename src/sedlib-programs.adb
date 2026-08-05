package body Sedlib.Programs is
   function Is_Valid (Value : Program) return Boolean is
   begin
      return Value.Valid;
   end Is_Valid;

   function Script (Value : Program) return Sedlib.Text.Text_Value is
   begin
      return Value.Script_Text;
   end Script;

   function Compile_Mode (Value : Program) return Sedlib.Options.Language_Mode is
   begin
      return Value.Mode_Value;
   end Compile_Mode;

   function Program_Text_Mode (Value : Program) return Sedlib.Options.Text_Mode is
   begin
      return Value.Text_Value;
   end Program_Text_Mode;

   function Static_Diagnostics (Value : Program)
      return Sedlib.Diagnostics.Diagnostic_List is
   begin
      return Value.Diags;
   end Static_Diagnostics;

   function Instruction_Count (Value : Program) return Natural is
   begin
      return Natural (Value.Instructions.Length);
   end Instruction_Count;

   function Kind (Value : Program; Index : Positive) return Operation_Kind is
   begin
      return Value.Instructions.Element (Index).Kind;
   end Kind;

   function Substitution_Expression
     (Value : Program; Index : Positive) return Regexp.Regexp is
   begin
      return Value.Instructions.Element (Index).Expression;
   end Substitution_Expression;

   function Substitution_Replacement
     (Value : Program; Index : Positive) return Sedlib.Text.Text_Value is
   begin
      return Value.Instructions.Element (Index).Replacement;
   end Substitution_Replacement;

   function Substitution_Global (Value : Program; Index : Positive) return Boolean is
   begin
      return Value.Instructions.Element (Index).Global;
   end Substitution_Global;

   function Substitution_Print (Value : Program; Index : Positive) return Boolean is
   begin
      return Value.Instructions.Element (Index).Print;
   end Substitution_Print;

   function Substitution_Case_Insensitive
     (Value : Program; Index : Positive) return Boolean is
   begin
      return Value.Instructions.Element (Index).Case_Insensitive;
   end Substitution_Case_Insensitive;

   function Substitution_Occurrence
     (Value : Program; Index : Positive) return Natural is
   begin
      return Value.Instructions.Element (Index).Occurrence;
   end Substitution_Occurrence;

   function Substitution_Has_Write
     (Value : Program; Index : Positive) return Boolean is
   begin
      return Value.Instructions.Element (Index).Has_Write;
   end Substitution_Has_Write;

   function Substitution_Write_Name
     (Value : Program; Index : Positive) return Sedlib.Text.Text_Value is
   begin
      return Value.Instructions.Element (Index).Write_Name;
   end Substitution_Write_Name;

   function Has_Numeric_Address (Value : Program; Index : Positive) return Boolean is
   begin
      return Value.Instructions.Element (Index).Has_Address;
   end Has_Numeric_Address;

   function Numeric_Address (Value : Program; Index : Positive) return Natural is
   begin
      return Value.Instructions.Element (Index).Address;
   end Numeric_Address;

   function Has_Final_Address (Value : Program; Index : Positive) return Boolean is
   begin
      return Value.Instructions.Element (Index).Has_Final_Address;
   end Has_Final_Address;

   function Has_Regexp_Address (Value : Program; Index : Positive) return Boolean is
   begin
      return Value.Instructions.Element (Index).Has_Regexp_Address;
   end Has_Regexp_Address;

   function Regexp_Address
     (Value : Program; Index : Positive) return Regexp.Regexp is
   begin
      return Value.Instructions.Element (Index).Address_Expression;
   end Regexp_Address;

   function Periodic_First (Value : Program; Index : Positive) return Natural is
   begin
      return Value.Instructions.Element (Index).Periodic_First_Value;
   end Periodic_First;

   function Periodic_Step (Value : Program; Index : Positive) return Positive is
   begin
      return Value.Instructions.Element (Index).Periodic_Step_Value;
   end Periodic_Step;

   function Is_Negated (Value : Program; Index : Positive) return Boolean is
   begin
      return Value.Instructions.Element (Index).Negated;
   end Is_Negated;

   function First_Address_Kind
     (Value : Program; Index : Positive) return Compiled_Address_Kind is
      Item : constant Instruction := Value.Instructions.Element (Index);
   begin
      if Item.Has_Address then
         return Line_Address;
      elsif Item.Has_Zero_Address then
         return Zero_Address;
      elsif Item.Has_Final_Address then
         return Final_Record_Address;
      elsif Item.Has_Regexp_Address then
         return Regexp_Pattern_Address;
      elsif Item.Has_Periodic_Address then
         return Periodic_Address;
      else
         return No_Address;
      end if;
   end First_Address_Kind;

   function Second_Address_Kind
     (Value : Program; Index : Positive) return Compiled_Address_Kind is
   begin
      return Value.Instructions.Element (Index).Second_Kind;
   end Second_Address_Kind;

   function Second_Numeric_Address
     (Value : Program; Index : Positive) return Natural is
   begin
      return Value.Instructions.Element (Index).Second_Address;
   end Second_Numeric_Address;

   function Second_Regexp_Address
     (Value : Program; Index : Positive) return Regexp.Regexp is
   begin
      return Value.Instructions.Element (Index).Second_Address_Expression;
   end Second_Regexp_Address;

   function Text_Operand
     (Value : Program; Index : Positive) return Sedlib.Text.Text_Value is
   begin
      return Value.Instructions.Element (Index).Text;
   end Text_Operand;

   function Translation
     (Value : Program; Index : Positive) return Byte_Translation_Table is
   begin
      return Value.Instructions.Element (Index).Table;
   end Translation;

   function Transliteration_Source
     (Value : Program; Index : Positive) return Sedlib.Text.Text_Value is
   begin
      return Value.Instructions.Element (Index).Transliteration_Source_Text;
   end Transliteration_Source;

   function Transliteration_Destination
     (Value : Program; Index : Positive) return Sedlib.Text.Text_Value is
   begin
      return Value.Instructions.Element (Index)
        .Transliteration_Destination_Text;
   end Transliteration_Destination;

   function Branch_Target (Value : Program; Index : Positive) return Natural is
   begin
      return Value.Instructions.Element (Index).Target;
   end Branch_Target;

   function Create
     (Script      : Sedlib.Text.Text_Value;
      Mode        : Sedlib.Options.Language_Mode;
      Text_Mode   : Sedlib.Options.Text_Mode;
      Diagnostics : Sedlib.Diagnostics.Diagnostic_List)
      return Program is
   begin
      return
        (Valid       => True,
         Script_Text => Script,
         Mode_Value  => Mode,
         Text_Value  => Text_Mode,
         Diags       => Diagnostics,
         Instructions => Instruction_Vectors.Empty_Vector);
   end Create;

   procedure Append_Command
     (Value       : in out Program;
      Kind        : Operation_Kind;
      Has_Address : Boolean := False;
      Address     : Natural := 0) is
   begin
      Value.Instructions.Append
        (Instruction'
           (Kind        => Kind,
            Expression  => <>,
            Replacement => Sedlib.Text.Empty_Text,
            Global      => False,
            Print       => False,
            Case_Insensitive => False,
            Occurrence  => 0,
            Has_Write   => False,
            Write_Name  => Sedlib.Text.Empty_Text,
            Text        => Sedlib.Text.Empty_Text,
            Table       => [others => 0],
            Transliteration_Source_Text => Sedlib.Text.Empty_Text,
            Transliteration_Destination_Text => Sedlib.Text.Empty_Text,
            Target      => 0,
            Has_Address => Has_Address,
            Address     => Address,
            Has_Final_Address => False,
            Has_Zero_Address => False,
            Has_Regexp_Address => False,
            Address_Expression => <>,
            Has_Periodic_Address => False,
            Periodic_First_Value => 0,
            Periodic_Step_Value => 1,
            Second_Kind => No_Address,
            Second_Address => 0,
            Second_Address_Expression => <>,
            Negated     => False));
   end Append_Command;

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
      Write_Name  : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text) is
   begin
      Value.Instructions.Append
        (Instruction'
           (Kind        => Substitute,
            Expression  => Expression,
            Replacement => Replacement,
            Global      => Global,
            Print       => Print,
            Case_Insensitive => Case_Insensitive,
            Occurrence  => Occurrence,
            Has_Write   => Has_Write,
            Write_Name  => Write_Name,
            Text        => Sedlib.Text.Empty_Text,
            Table       => [others => 0],
            Transliteration_Source_Text => Sedlib.Text.Empty_Text,
            Transliteration_Destination_Text => Sedlib.Text.Empty_Text,
            Target      => 0,
            Has_Address => Has_Address,
            Address     => Address,
            Has_Final_Address => False,
            Has_Zero_Address => False,
            Has_Regexp_Address => False,
            Address_Expression => <>,
            Has_Periodic_Address => False,
            Periodic_First_Value => 0,
            Periodic_Step_Value => 1,
            Second_Kind => No_Address,
            Second_Address => 0,
            Second_Address_Expression => <>,
            Negated     => False));
   end Append_Substitution;

   procedure Append_Text_Command
     (Value       : in out Program;
      Kind        : Operation_Kind;
      Text        : Sedlib.Text.Text_Value;
      Has_Address : Boolean := False;
      Address     : Natural := 0) is
   begin
      Value.Instructions.Append
        (Instruction'
           (Kind        => Kind,
            Expression  => <>,
            Replacement => Sedlib.Text.Empty_Text,
            Global      => False,
            Print       => False,
            Case_Insensitive => False,
            Occurrence  => 0,
            Has_Write   => False,
            Write_Name  => Sedlib.Text.Empty_Text,
            Text        => Text,
            Table       => [others => 0],
            Transliteration_Source_Text => Sedlib.Text.Empty_Text,
            Transliteration_Destination_Text => Sedlib.Text.Empty_Text,
            Target      => 0,
            Has_Address => Has_Address,
            Address     => Address,
            Has_Final_Address => False,
            Has_Zero_Address => False,
            Has_Regexp_Address => False,
            Address_Expression => <>,
            Has_Periodic_Address => False,
            Periodic_First_Value => 0,
            Periodic_Step_Value => 1,
            Second_Kind => No_Address,
            Second_Address => 0,
            Second_Address_Expression => <>,
            Negated     => False));
   end Append_Text_Command;

   procedure Append_Transliteration
     (Value       : in out Program;
      Table       : Byte_Translation_Table;
      Source      : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Destination : Sedlib.Text.Text_Value := Sedlib.Text.Empty_Text;
      Has_Address : Boolean := False;
      Address     : Natural := 0) is
   begin
      Value.Instructions.Append
        (Instruction'
           (Kind        => Transliterate,
            Expression  => <>,
            Replacement => Sedlib.Text.Empty_Text,
            Global      => False,
            Print       => False,
            Case_Insensitive => False,
            Occurrence  => 0,
            Has_Write   => False,
            Write_Name  => Sedlib.Text.Empty_Text,
            Text        => Sedlib.Text.Empty_Text,
            Table       => Table,
            Transliteration_Source_Text => Source,
            Transliteration_Destination_Text => Destination,
            Target      => 0,
            Has_Address => Has_Address,
            Address     => Address,
            Has_Final_Address => False,
            Has_Zero_Address => False,
            Has_Regexp_Address => False,
            Address_Expression => <>,
            Has_Periodic_Address => False,
            Periodic_First_Value => 0,
            Periodic_Step_Value => 1,
            Second_Kind => No_Address,
            Second_Address => 0,
            Second_Address_Expression => <>,
            Negated     => False));
   end Append_Transliteration;

   procedure Append_Branch
     (Value       : in out Program;
      Kind        : Operation_Kind;
      Target      : Natural := 0;
      Has_Address : Boolean := False;
      Address     : Natural := 0) is
   begin
      Value.Instructions.Append
        (Instruction'
           (Kind        => Kind,
            Expression  => <>,
            Replacement => Sedlib.Text.Empty_Text,
            Global      => False,
            Print       => False,
            Case_Insensitive => False,
            Occurrence  => 0,
            Has_Write   => False,
            Write_Name  => Sedlib.Text.Empty_Text,
            Text        => Sedlib.Text.Empty_Text,
            Table       => [others => 0],
            Transliteration_Source_Text => Sedlib.Text.Empty_Text,
            Transliteration_Destination_Text => Sedlib.Text.Empty_Text,
            Target      => Target,
            Has_Address => Has_Address,
            Address     => Address,
            Has_Final_Address => False,
            Has_Zero_Address => False,
            Has_Regexp_Address => False,
            Address_Expression => <>,
            Has_Periodic_Address => False,
            Periodic_First_Value => 0,
            Periodic_Step_Value => 1,
            Second_Kind => No_Address,
            Second_Address => 0,
            Second_Address_Expression => <>,
            Negated     => False));
   end Append_Branch;

   procedure Set_Branch_Target
     (Value  : in out Program;
      Index  : Positive;
      Target : Natural)
   is
      Item : Instruction := Value.Instructions.Element (Index);
   begin
      Item.Target := Target;
      Value.Instructions.Replace_Element (Index, Item);
   end Set_Branch_Target;

   procedure Set_Regexp_Address
     (Value      : in out Program;
      Index      : Positive;
      Expression : Regexp.Regexp)
   is
      Item : Instruction := Value.Instructions.Element (Index);
   begin
      Item.Has_Regexp_Address := True;
      Item.Address_Expression := Expression;
      Value.Instructions.Replace_Element (Index, Item);
   end Set_Regexp_Address;

   procedure Set_Final_Address
     (Value : in out Program;
      Index : Positive)
   is
      Item : Instruction := Value.Instructions.Element (Index);
   begin
      Item.Has_Final_Address := True;
      Value.Instructions.Replace_Element (Index, Item);
   end Set_Final_Address;

   procedure Set_Zero_Address
     (Value : in out Program;
      Index : Positive)
   is
      Item : Instruction := Value.Instructions.Element (Index);
   begin
      Item.Has_Zero_Address := True;
      Value.Instructions.Replace_Element (Index, Item);
   end Set_Zero_Address;

   procedure Set_Periodic_Address
     (Value : in out Program;
      Index : Positive;
      First : Natural;
      Step  : Positive)
   is
      Item : Instruction := Value.Instructions.Element (Index);
   begin
      Item.Has_Periodic_Address := True;
      Item.Periodic_First_Value := First;
      Item.Periodic_Step_Value := Step;
      Value.Instructions.Replace_Element (Index, Item);
   end Set_Periodic_Address;

   procedure Set_Negated
     (Value : in out Program;
      Index : Positive)
   is
      Item : Instruction := Value.Instructions.Element (Index);
   begin
      Item.Negated := True;
      Value.Instructions.Replace_Element (Index, Item);
   end Set_Negated;

   procedure Set_Second_Numeric_Address
     (Value   : in out Program;
      Index   : Positive;
      Address : Natural)
   is
      Item : Instruction := Value.Instructions.Element (Index);
   begin
      Item.Second_Kind := Line_Address;
      Item.Second_Address := Address;
      Value.Instructions.Replace_Element (Index, Item);
   end Set_Second_Numeric_Address;

   procedure Set_Second_Final_Address
     (Value : in out Program;
      Index : Positive)
   is
      Item : Instruction := Value.Instructions.Element (Index);
   begin
      Item.Second_Kind := Final_Record_Address;
      Value.Instructions.Replace_Element (Index, Item);
   end Set_Second_Final_Address;

   procedure Set_Second_Regexp_Address
     (Value      : in out Program;
      Index      : Positive;
      Expression : Regexp.Regexp)
   is
      Item : Instruction := Value.Instructions.Element (Index);
   begin
      Item.Second_Kind := Regexp_Pattern_Address;
      Item.Second_Address_Expression := Expression;
      Value.Instructions.Replace_Element (Index, Item);
   end Set_Second_Regexp_Address;

   procedure Set_Second_Relative_Count_Address
     (Value   : in out Program;
      Index   : Positive;
      Address : Natural)
   is
      Item : Instruction := Value.Instructions.Element (Index);
   begin
      Item.Second_Kind := Relative_Count_Address;
      Item.Second_Address := Address;
      Value.Instructions.Replace_Element (Index, Item);
   end Set_Second_Relative_Count_Address;

   procedure Set_Second_Next_Multiple_Address
     (Value   : in out Program;
      Index   : Positive;
      Address : Natural)
   is
      Item : Instruction := Value.Instructions.Element (Index);
   begin
      Item.Second_Kind := Next_Multiple_Address;
      Item.Second_Address := Address;
      Value.Instructions.Replace_Element (Index, Item);
   end Set_Second_Next_Multiple_Address;
end Sedlib.Programs;
