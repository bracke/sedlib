package Sedlib.Checked_Arithmetic is
   function Can_Add (Left, Right, Maximum : Natural) return Boolean
     with Post =>
       Can_Add'Result =
         (Left <= Maximum and then Right <= Maximum - Left);

   function Checked_Add
     (Left, Right, Maximum : Natural; Result : out Natural) return Boolean
     with Post =>
       Checked_Add'Result = Can_Add (Left, Right, Maximum)
       and then
         (if Checked_Add'Result
          then Result = Left + Right and then Result <= Maximum
          else Result = Left);
end Sedlib.Checked_Arithmetic;
