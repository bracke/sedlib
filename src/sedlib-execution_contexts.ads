with Ada.Containers.Indefinite_Vectors;
with Sedlib.Programs;

private package Sedlib.Execution_Contexts is
   Initial_Line_Number : constant Natural := 0;
   Initial_Program_Counter : constant Positive := 1;

   package Boolean_Vectors is new Ada.Containers.Indefinite_Vectors
     (Index_Type   => Positive,
      Element_Type => Boolean);

   package Natural_Vectors is new Ada.Containers.Indefinite_Vectors
     (Index_Type   => Positive,
      Element_Type => Natural);

   procedure Initialize_Range_State
     (Program    : Sedlib.Programs.Program;
      Active     : in out Boolean_Vectors.Vector;
      Start_Line : in out Natural_Vectors.Vector);
end Sedlib.Execution_Contexts;
