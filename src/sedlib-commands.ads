with Sedlib.Options;

private package Sedlib.Commands is
   function Is_Portable_Command (Command : Character) return Boolean;
   function Is_Extended_Command (Command : Character) return Boolean;
   function Is_Known
     (Command : Character;
      Mode    : Sedlib.Options.Language_Mode) return Boolean;
end Sedlib.Commands;
