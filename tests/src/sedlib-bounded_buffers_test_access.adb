with AUnit.Assertions;
with Sedlib.Bounded_Buffers;
with Sedlib.Text;

package body Sedlib.Bounded_Buffers_Test_Access is
   use AUnit.Assertions;
   use type Sedlib.Text.Text_Value;

   procedure Assert_Boundary_Behavior is
      Value : Sedlib.Bounded_Buffers.Buffer :=
        Sedlib.Bounded_Buffers.Create (3);
   begin
      Assert
        (Sedlib.Bounded_Buffers.Length (Value) = 0,
         "bounded buffer starts empty");
      Assert
        (Sedlib.Bounded_Buffers.Maximum (Value) = 3,
         "bounded buffer records maximum bytes");
      Assert
        (Sedlib.Bounded_Buffers.Can_Append (Value, 3),
         "bounded buffer reports exact append capacity");
      Assert
        (not Sedlib.Bounded_Buffers.Can_Append (Value, 4),
         "bounded buffer rejects one byte beyond capacity");

      Assert
        (Sedlib.Bounded_Buffers.Append (Value, "abc"),
         "bounded buffer appends at exact capacity");
      Assert
        (Sedlib.Bounded_Buffers.Length (Value) = 3,
         "bounded buffer length reaches capacity");
      Assert
        (not Sedlib.Bounded_Buffers.Can_Append (Value, 1),
         "bounded buffer has no remaining capacity");
      Assert
        (not Sedlib.Bounded_Buffers.Append (Value, "d"),
         "bounded buffer rejects overflow append");
      Assert
        (Sedlib.Bounded_Buffers.To_Text (Value) = Sedlib.Text.To_Text ("abc"),
         "bounded buffer overflow append leaves content unchanged");
   end Assert_Boundary_Behavior;

   procedure Assert_Delete_Prefix_Behavior is
      Value : Sedlib.Bounded_Buffers.Buffer :=
        Sedlib.Bounded_Buffers.Create (8);
   begin
      Assert
        (Sedlib.Bounded_Buffers.Append (Value, "abcdef"),
         "bounded buffer setup append succeeds");

      Sedlib.Bounded_Buffers.Delete_Prefix (Value, 0);
      Assert
        (Sedlib.Bounded_Buffers.To_Text (Value) =
         Sedlib.Text.To_Text ("abcdef"),
         "bounded buffer zero prefix deletion preserves content");

      Sedlib.Bounded_Buffers.Delete_Prefix (Value, 2);
      Assert
        (Sedlib.Bounded_Buffers.To_Text (Value) =
         Sedlib.Text.To_Text ("cdef"),
         "bounded buffer prefix deletion removes requested bytes");

      Sedlib.Bounded_Buffers.Delete_Prefix (Value, 99);
      Assert
        (Sedlib.Bounded_Buffers.Length (Value) = 0,
         "bounded buffer oversized prefix deletion clears content");
   end Assert_Delete_Prefix_Behavior;

   procedure Assert_Find_First_LF_Behavior is
      Value : Sedlib.Bounded_Buffers.Buffer :=
        Sedlib.Bounded_Buffers.Create (8);
   begin
      Assert
        (Sedlib.Bounded_Buffers.Find_First_LF (Value) = 0,
         "bounded buffer empty LF search returns zero");
      Assert
        (Sedlib.Bounded_Buffers.Append
           (Value, "ab" & ASCII.LF & "cd"),
         "bounded buffer LF setup append succeeds");
      Assert
        (Sedlib.Bounded_Buffers.Find_First_LF (Value) = 3,
         "bounded buffer LF search returns one-based byte position");
   end Assert_Find_First_LF_Behavior;
end Sedlib.Bounded_Buffers_Test_Access;
