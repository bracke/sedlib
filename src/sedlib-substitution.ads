with Sedlib.Checked_Arithmetic;
with Sedlib.Text;

private package Sedlib.Substitution is
   function Replacement_Is_Literal (Replacement : String) return Boolean
     with Post =>
       Replacement_Is_Literal'Result =
         (for all Character of Replacement => Character /= '\');

   function Output_Append_Fits
     (Current_Length : Natural;
      Added_Length   : Natural;
      Maximum_Length : Natural) return Boolean
     with Post =>
       Output_Append_Fits'Result =
         Sedlib.Checked_Arithmetic.Can_Add
           (Current_Length, Added_Length, Maximum_Length);

   function Output_Length_After_Append
     (Current_Length : Natural;
      Added_Length   : Natural;
      Maximum_Length : Natural) return Natural
     with Pre =>
       Output_Append_Fits (Current_Length, Added_Length, Maximum_Length),
     Post =>
       Output_Length_After_Append'Result = Current_Length + Added_Length
       and then Output_Length_After_Append'Result <= Maximum_Length;

   procedure Append_Output_Part
     (Part          : String;
      Output_Buffer : in out String;
      Output_Last   : in out Natural;
      Appended      : out Boolean)
     with Pre =>
       Output_Last <= Output_Buffer'Length,
     Post =>
       (if Appended then
          Output_Append_Fits
            (Output_Last'Old, Part'Length, Output_Buffer'Length)
          and then Output_Last =
            Output_Length_After_Append
              (Output_Last'Old, Part'Length, Output_Buffer'Length)
        else
          Output_Last = Output_Last'Old);

   function Output_Composition_Fits
     (Prefix_Length : Natural;
      Suffix_Length : Natural;
      Maximum_Length : Natural) return Boolean
     with Post =>
       Output_Composition_Fits'Result =
         Sedlib.Checked_Arithmetic.Can_Add
           (Prefix_Length, Suffix_Length, Maximum_Length);

   function Output_Length_After_Composition
     (Prefix_Length : Natural;
      Suffix_Length : Natural;
      Maximum_Length : Natural) return Natural
     with Pre =>
       Output_Composition_Fits (Prefix_Length, Suffix_Length, Maximum_Length),
     Post =>
       Output_Length_After_Composition'Result =
         Prefix_Length + Suffix_Length
       and then Output_Length_After_Composition'Result <= Maximum_Length;

   procedure Build_Prefixed_Output
     (Input_Text    : String;
      Prefix_Length : Natural;
      Suffix_Output : String;
      Suffix_Length : Natural;
      Output_Buffer : in out String;
      Output_Last   : out Natural;
      Built         : out Boolean)
     with Pre =>
       Prefix_Length <= Input_Text'Length
       and then Suffix_Length <= Suffix_Output'Length,
     Post =>
       (if Built then
          Output_Composition_Fits
            (Prefix_Length, Suffix_Length, Output_Buffer'Length)
          and then Output_Last =
            Output_Length_After_Composition
              (Prefix_Length, Suffix_Length, Output_Buffer'Length)
        else
          Output_Last = 0);

   procedure Commit_Output_To_Text
     (Output_Buffer : String;
      Output_Last   : Natural;
      Target        : out Sedlib.Text.Text_Value)
     with Pre =>
       Output_Last <= Output_Buffer'Length,
     Post =>
       Sedlib.Text.Length (Target) = Output_Last;
end Sedlib.Substitution;
