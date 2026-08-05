with Ada.Exceptions;
with Ada.Strings.Unbounded;
with Sedlib.Diagnostics;
with Sedlib.Text;

package body Sedlib.Input.Streams is
   use type Ada.Streams.Stream_Element_Offset;

   function From_Stream
     (Stream : not null access Ada.Streams.Root_Stream_Type'Class;
      Name   : String := "")
      return Stream_Source is
   begin
      return
        (Stream => Stream,
         Name   => Sedlib.Text.To_Text (Name),
         Done   => False);
   end From_Stream;

   overriding function Read
     (Source : in out Stream_Source) return Sedlib.Input.Read_Result
   is
      Buffer : Ada.Strings.Unbounded.Unbounded_String;
      Byte   : Ada.Streams.Stream_Element_Array (1 .. 1);
      Last   : Ada.Streams.Stream_Element_Offset;
   begin
      if Source.Done then
         return (Status => Sedlib.Input.End_Of_Input, others => <>);
      end if;

      loop
         begin
            Source.Stream.Read (Byte, Last);
         exception
            when Error : others =>
               Source.Done := True;
               return
                 (Status     => Sedlib.Input.Read_Failed,
                  Item       => <>,
                  Diagnostic =>
                    Sedlib.Diagnostics.Make
                      (Sedlib.Diagnostics.Input_Read_Failed,
                       Sedlib.Diagnostics.Error,
                       Sedlib.Diagnostics.Input_Processing,
                       Detail => Ada.Exceptions.Exception_Name (Error)));
         end;

         if Last < Byte'First then
            Source.Done := True;
            if Ada.Strings.Unbounded.Length (Buffer) = 0 then
               return (Status => Sedlib.Input.End_Of_Input, others => <>);
            else
               return
                 (Status => Sedlib.Input.Record_Available,
                  Item =>
                    (Text =>
                       Sedlib.Text.To_Text
                         (Ada.Strings.Unbounded.To_String (Buffer)),
                     Has_Terminator => False,
                     Source_Name    => Source.Name),
                  Diagnostic => <>);
            end if;
         end if;

         declare
            Ch : constant Character :=
              Character'Val (Integer (Byte (Byte'First)));
         begin
            if Ch = ASCII.LF then
               return
                 (Status => Sedlib.Input.Record_Available,
                  Item =>
                    (Text =>
                       Sedlib.Text.To_Text
                         (Ada.Strings.Unbounded.To_String (Buffer)),
                     Has_Terminator => True,
                     Source_Name    => Source.Name),
                  Diagnostic => <>);
            else
               Ada.Strings.Unbounded.Append (Buffer, String'(1 => Ch));
            end if;
         end;
      end loop;
   end Read;
end Sedlib.Input.Streams;
