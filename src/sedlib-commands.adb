with Sedlib.Options;

package body Sedlib.Commands is
   use type Sedlib.Options.Language_Mode;

   function Is_Portable_Command (Command : Character) return Boolean is
   begin
      case Command is
         when '{' | '}' | ':' | '#' | '=' | 'a' | 'b' | 'c' | 'd' | 'D'
            | 'g' | 'G' | 'h' | 'H' | 'i' | 'l' | 'n' | 'N' | 'p' | 'P'
            | 'q' | 'r' | 's' | 't' | 'w' | 'x' | 'y' =>
            return True;
         when others =>
            return False;
      end case;
   end Is_Portable_Command;

   function Is_Extended_Command (Command : Character) return Boolean is
   begin
      case Command is
         when 'Q' | 'R' | 'T' | 'W' =>
            return True;
         when others =>
            return False;
      end case;
   end Is_Extended_Command;

   function Is_Known
     (Command : Character;
      Mode    : Sedlib.Options.Language_Mode) return Boolean
   is
   begin
      return Is_Portable_Command (Command)
        or else
          (Mode = Sedlib.Options.Extended_Mode
           and then Is_Extended_Command (Command));
   end Is_Known;
end Sedlib.Commands;
