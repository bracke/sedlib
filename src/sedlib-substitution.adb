package body Sedlib.Substitution is
   function Replacement_Is_Literal (Replacement : String) return Boolean is
   begin
      for Ch of Replacement loop
         if Ch = '\' then
            return False;
         end if;
      end loop;

      return True;
   end Replacement_Is_Literal;

   function Output_Append_Fits
     (Current_Length : Natural;
      Added_Length   : Natural;
      Maximum_Length : Natural) return Boolean
   is
   begin
      return
        Sedlib.Checked_Arithmetic.Can_Add
          (Current_Length, Added_Length, Maximum_Length);
   end Output_Append_Fits;

   function Output_Length_After_Append
     (Current_Length : Natural;
      Added_Length   : Natural;
      Maximum_Length : Natural) return Natural
   is
      pragma Unreferenced (Maximum_Length);
   begin
      return Current_Length + Added_Length;
   end Output_Length_After_Append;

   procedure Append_Output_Part
     (Part          : String;
      Output_Buffer : in out String;
      Output_Last   : in out Natural;
      Appended      : out Boolean)
   is
      Initial_Last : constant Natural := Output_Last;
   begin
      Appended := False;

      if not
        Output_Append_Fits (Initial_Last, Part'Length, Output_Buffer'Length)
      then
         return;
      end if;

      if Part'Length > 0 then
         Output_Buffer
           (Output_Buffer'First + Initial_Last ..
            Output_Buffer'First + Initial_Last + Part'Length - 1) := Part;
      end if;

      Output_Last :=
        Output_Length_After_Append
          (Initial_Last, Part'Length, Output_Buffer'Length);
      Appended := True;
   end Append_Output_Part;

   function Output_Composition_Fits
     (Prefix_Length : Natural;
      Suffix_Length : Natural;
      Maximum_Length : Natural) return Boolean
   is
   begin
      return
        Sedlib.Checked_Arithmetic.Can_Add
          (Prefix_Length, Suffix_Length, Maximum_Length);
   end Output_Composition_Fits;

   function Output_Length_After_Composition
     (Prefix_Length : Natural;
      Suffix_Length : Natural;
      Maximum_Length : Natural) return Natural
   is
      pragma Unreferenced (Maximum_Length);
   begin
      return Prefix_Length + Suffix_Length;
   end Output_Length_After_Composition;

   procedure Build_Prefixed_Output
     (Input_Text    : String;
      Prefix_Length : Natural;
      Suffix_Output : String;
      Suffix_Length : Natural;
      Output_Buffer : in out String;
      Output_Last   : out Natural;
      Built         : out Boolean)
   is
   begin
      Output_Last := 0;
      Built := False;

      if not
        Output_Composition_Fits
          (Prefix_Length, Suffix_Length, Output_Buffer'Length)
      then
         return;
      end if;

      if Prefix_Length > 0 then
         Output_Buffer
           (Output_Buffer'First .. Output_Buffer'First + Prefix_Length - 1) :=
           Input_Text (Input_Text'First .. Input_Text'First + Prefix_Length - 1);
      end if;

      if Suffix_Length > 0 then
         Output_Buffer
           (Output_Buffer'First + Prefix_Length ..
            Output_Buffer'First + Prefix_Length + Suffix_Length - 1) :=
           Suffix_Output
             (Suffix_Output'First .. Suffix_Output'First + Suffix_Length - 1);
      end if;

      Output_Last :=
        Output_Length_After_Composition
          (Prefix_Length, Suffix_Length, Output_Buffer'Length);
      Built := True;
   end Build_Prefixed_Output;

   procedure Commit_Output_To_Text
     (Output_Buffer : String;
      Output_Last   : Natural;
      Target        : out Sedlib.Text.Text_Value)
   is
   begin
      if Output_Last = 0 then
         Target := Sedlib.Text.Empty_Text;
      else
         Target :=
           Sedlib.Text.To_Text
             (Output_Buffer
                (Output_Buffer'First ..
                 Output_Buffer'First + Output_Last - 1));
      end if;
   end Commit_Output_To_Text;
end Sedlib.Substitution;
