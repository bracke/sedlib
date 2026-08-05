package body Sedlib.Options is
   function Default_Compile_Options return Compile_Options is
   begin
      return (others => <>);
   end Default_Compile_Options;

   function Default_Execution_Options return Execution_Options is
   begin
      return (others => <>);
   end Default_Execution_Options;

   function Mode (Options : Compile_Options) return Language_Mode is
   begin
      return Options.Mode_Value;
   end Mode;

   function Text (Options : Compile_Options) return Text_Mode is
   begin
      return Options.Text_Value;
   end Text;

   function UTF8_Policy (Options : Compile_Options) return Invalid_UTF8_Policy is
   begin
      return Options.UTF8_Policy_Value;
   end UTF8_Policy;

   function Resource_Policy
     (Options : Compile_Options) return Resource_Command_Policy is
   begin
      return Options.Resource_Policy_Value;
   end Resource_Policy;

   function Limits (Options : Compile_Options) return Compile_Limits is
   begin
      return Options.Limit_Value;
   end Limits;

   procedure Set_Mode (Options : in out Compile_Options; Value : Language_Mode) is
   begin
      Options.Mode_Value := Value;
   end Set_Mode;

   procedure Set_Text_Mode (Options : in out Compile_Options; Value : Text_Mode) is
   begin
      Options.Text_Value := Value;
   end Set_Text_Mode;

   procedure Set_UTF8_Policy
     (Options : in out Compile_Options; Value : Invalid_UTF8_Policy) is
   begin
      Options.UTF8_Policy_Value := Value;
   end Set_UTF8_Policy;

   procedure Set_Resource_Policy
     (Options : in out Compile_Options; Value : Resource_Command_Policy) is
   begin
      Options.Resource_Policy_Value := Value;
   end Set_Resource_Policy;

   procedure Set_Limits (Options : in out Compile_Options; Value : Compile_Limits) is
   begin
      Options.Limit_Value := Value;
   end Set_Limits;

   function Regexp_Dialect
     (Options : Compile_Options) return Regexp_Dialect_Kind is
   begin
      return Options.Dialect_Value;
   end Regexp_Dialect;

   procedure Set_Regexp_Dialect
     (Options : in out Compile_Options; Value : Regexp_Dialect_Kind) is
   begin
      Options.Dialect_Value := Value;
   end Set_Regexp_Dialect;

   function Automatic_Output (Options : Execution_Options) return Boolean is
   begin
      return Options.Automatic_Output_Value;
   end Automatic_Output;

   function Text (Options : Execution_Options) return Text_Mode is
   begin
      return Options.Text_Value;
   end Text;

   function UTF8_Policy (Options : Execution_Options) return Invalid_UTF8_Policy is
   begin
      return Options.UTF8_Policy_Value;
   end UTF8_Policy;

   function Resource_Preflight
     (Options : Execution_Options) return Resource_Preflight_Policy is
   begin
      return Options.Resource_Policy_Value;
   end Resource_Preflight;

   function Callback_Policy
     (Options : Execution_Options) return Callback_Exception_Policy is
   begin
      return Options.Callback_Policy_Value;
   end Callback_Policy;

   function Multiline_Anchors (Options : Execution_Options) return Boolean is
   begin
      return Options.Multiline_Anchors_Value;
   end Multiline_Anchors;

   function Dot_Matches_Newline (Options : Execution_Options) return Boolean is
   begin
      return Options.Dot_Matches_LF_Value;
   end Dot_Matches_Newline;

   function Limits (Options : Execution_Options) return Execution_Limits is
   begin
      return Options.Limit_Value;
   end Limits;

   procedure Set_Automatic_Output
     (Options : in out Execution_Options; Value : Boolean) is
   begin
      Options.Automatic_Output_Value := Value;
   end Set_Automatic_Output;

   procedure Set_Text_Mode (Options : in out Execution_Options; Value : Text_Mode) is
   begin
      Options.Text_Value := Value;
   end Set_Text_Mode;

   procedure Set_UTF8_Policy
     (Options : in out Execution_Options; Value : Invalid_UTF8_Policy) is
   begin
      Options.UTF8_Policy_Value := Value;
   end Set_UTF8_Policy;

   procedure Set_Resource_Preflight
     (Options : in out Execution_Options; Value : Resource_Preflight_Policy) is
   begin
      Options.Resource_Policy_Value := Value;
   end Set_Resource_Preflight;

   procedure Set_Callback_Policy
     (Options : in out Execution_Options; Value : Callback_Exception_Policy) is
   begin
      Options.Callback_Policy_Value := Value;
   end Set_Callback_Policy;

   procedure Set_Multiline_Anchors
     (Options : in out Execution_Options; Value : Boolean) is
   begin
      Options.Multiline_Anchors_Value := Value;
   end Set_Multiline_Anchors;

   procedure Set_Dot_Matches_Newline
     (Options : in out Execution_Options; Value : Boolean) is
   begin
      Options.Dot_Matches_LF_Value := Value;
   end Set_Dot_Matches_Newline;

   procedure Set_Limits
     (Options : in out Execution_Options; Value : Execution_Limits) is
   begin
      Options.Limit_Value := Value;
   end Set_Limits;
end Sedlib.Options;
