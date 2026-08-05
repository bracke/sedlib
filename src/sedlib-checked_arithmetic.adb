package body Sedlib.Checked_Arithmetic is
   function Can_Add (Left, Right, Maximum : Natural) return Boolean is
   begin
      return Left <= Maximum and then Right <= Maximum - Left;
   end Can_Add;

   function Checked_Add
     (Left, Right, Maximum : Natural; Result : out Natural) return Boolean is
   begin
      if Can_Add (Left, Right, Maximum) then
         Result := Left + Right;
         return True;
      else
         Result := Left;
         return False;
      end if;
   end Checked_Add;
end Sedlib.Checked_Arithmetic;
