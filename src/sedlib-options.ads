package Sedlib.Options is
   type Language_Mode is (Portable_Mode, Extended_Mode);

   --  Which regular-expression syntax a script is written in.
   --
   --  Engine_Dialect passes expressions to the regexp engine unchanged, which
   --  is the historical behaviour of this library. Basic_Dialect reads them as
   --  POSIX basic regular expressions, where \( \) \{ \} introduce groups and
   --  intervals, ( ) { } + ? | are ordinary characters, and * ^ $ are literal
   --  outside the positions in which they quantify or anchor. A POSIX sed
   --  selects Basic_Dialect.
   type Regexp_Dialect_Kind is (Engine_Dialect, Basic_Dialect);
   type Text_Mode is (Byte_Mode, UTF8_Mode);
   type Invalid_UTF8_Policy is (Reject_Invalid_UTF8, Treat_Invalid_As_Bytes);
   type Resource_Command_Policy is (Reject_Resource_Commands, Allow_Resource_Commands);
   type Resource_Preflight_Policy is (Fail_At_Preflight, Fail_When_Executed);
   type Callback_Exception_Policy is
     (Convert_Callback_Exceptions,
      Propagate_Callback_Exceptions);

   type Compile_Limits is record
      Script_Bytes          : Natural := 256 * 1024;
      Command_Count         : Natural := 4096;
      Group_Depth           : Natural := 64;
      Label_Count           : Natural := 1024;
      Label_Length          : Natural := 128;
      Expression_Bytes      : Natural := 8192;
      --  States a single compiled expression may occupy. The regexp engine
      --  bounds the compiled state count as well as the source length, and a
      --  long expression needs proportionately many states, so raising
      --  Expression_Bytes on its own would move the refusal rather than lift
      --  it.
      Expression_States     : Natural := 8192;
      Replacement_Bytes     : Natural := 8192;
      Text_Operand_Bytes    : Natural := 64 * 1024;
      Diagnostic_Count      : Positive := 100;
   end record;

   type Execution_Limits is record
      Input_Record_Bytes        : Natural := 1024 * 1024;
      Pattern_Space_Bytes       : Natural := 4 * 1024 * 1024;
      Hold_Space_Bytes          : Natural := 4 * 1024 * 1024;
      Pending_Append_Bytes      : Natural := 1024 * 1024;
      Pending_Append_Events     : Natural := 4096;
      Output_Bytes              : Natural := 16 * 1024 * 1024;
      Output_Events             : Natural := 1_000_000;
      Total_Instructions        : Natural := 10_000_000;
      Instructions_Per_Cycle    : Natural := 1_000_000;
      Branches_Per_Cycle        : Natural := 100_000;
      Input_Records             : Natural := 1_000_000;
      Cycles                    : Natural := 1_000_000;
      Regexp_Steps              : Natural := 1_000_000;
   end record;

   type Compile_Options is private;
   type Execution_Options is private;

   function Default_Compile_Options return Compile_Options;
   function Default_Execution_Options return Execution_Options;

   function Mode (Options : Compile_Options) return Language_Mode;
   function Text (Options : Compile_Options) return Text_Mode;
   function UTF8_Policy (Options : Compile_Options) return Invalid_UTF8_Policy;
   function Resource_Policy
     (Options : Compile_Options) return Resource_Command_Policy;
   function Limits (Options : Compile_Options) return Compile_Limits;

   function Regexp_Dialect
     (Options : Compile_Options) return Regexp_Dialect_Kind;

   procedure Set_Mode (Options : in out Compile_Options; Value : Language_Mode);
   procedure Set_Text_Mode (Options : in out Compile_Options; Value : Text_Mode);
   procedure Set_UTF8_Policy
     (Options : in out Compile_Options; Value : Invalid_UTF8_Policy);
   procedure Set_Resource_Policy
     (Options : in out Compile_Options; Value : Resource_Command_Policy);
   procedure Set_Limits (Options : in out Compile_Options; Value : Compile_Limits);

   procedure Set_Regexp_Dialect
     (Options : in out Compile_Options; Value : Regexp_Dialect_Kind);

   function Automatic_Output (Options : Execution_Options) return Boolean;
   function Text (Options : Execution_Options) return Text_Mode;
   function UTF8_Policy (Options : Execution_Options) return Invalid_UTF8_Policy;
   function Resource_Preflight
     (Options : Execution_Options) return Resource_Preflight_Policy;
   function Callback_Policy
     (Options : Execution_Options) return Callback_Exception_Policy;
   function Multiline_Anchors (Options : Execution_Options) return Boolean;
   function Dot_Matches_Newline (Options : Execution_Options) return Boolean;
   function Limits (Options : Execution_Options) return Execution_Limits;

   procedure Set_Automatic_Output
     (Options : in out Execution_Options; Value : Boolean);
   procedure Set_Text_Mode (Options : in out Execution_Options; Value : Text_Mode);
   procedure Set_UTF8_Policy
     (Options : in out Execution_Options; Value : Invalid_UTF8_Policy);
   procedure Set_Resource_Preflight
     (Options : in out Execution_Options; Value : Resource_Preflight_Policy);
   procedure Set_Callback_Policy
     (Options : in out Execution_Options; Value : Callback_Exception_Policy);
   procedure Set_Multiline_Anchors
     (Options : in out Execution_Options; Value : Boolean);
   procedure Set_Dot_Matches_Newline
     (Options : in out Execution_Options; Value : Boolean);
   procedure Set_Limits
     (Options : in out Execution_Options; Value : Execution_Limits);

private
   type Compile_Options is record
      Mode_Value             : Language_Mode := Portable_Mode;
      Text_Value             : Text_Mode := Byte_Mode;
      UTF8_Policy_Value      : Invalid_UTF8_Policy := Reject_Invalid_UTF8;
      Resource_Policy_Value  : Resource_Command_Policy := Allow_Resource_Commands;
      Semicolon_Support      : Boolean := True;
      Empty_Commands         : Boolean := True;
      Single_Line_Text       : Boolean := False;
      Duplicate_Flag_Warning : Boolean := True;
      Dialect_Value          : Regexp_Dialect_Kind := Engine_Dialect;
      Limit_Value            : Compile_Limits := (others => <>);
   end record;

   type Execution_Options is record
      Automatic_Output_Value : Boolean := True;
      Text_Value             : Text_Mode := Byte_Mode;
      UTF8_Policy_Value      : Invalid_UTF8_Policy := Reject_Invalid_UTF8;
      Callback_Policy_Value  : Callback_Exception_Policy :=
        Convert_Callback_Exceptions;
      Resource_Policy_Value  : Resource_Preflight_Policy :=
        Fail_When_Executed;
      Multiline_Anchors_Value : Boolean := False;
      Dot_Matches_LF_Value    : Boolean := False;
      Limit_Value            : Execution_Limits := (others => <>);
   end record;
end Sedlib.Options;
