with Ada.Command_Line;
with Ada.Directories;
with Ada.Strings.Unbounded;
with Ada.Text_IO;
with GNAT.OS_Lib;
with Project_Tools;
with Project_Tools.Ada_Source;
with Project_Tools.Alire_Manifests;
with Project_Tools.Files;
with Project_Tools.Gcov;
with Project_Tools.Processes;
with Project_Tools.TOML;
with Sedlib.Diagnostics;

procedure Sedlib_Tool is
   use Ada.Strings.Unbounded;
   use type Sedlib.Diagnostics.Diagnostic_Code;

   function Command return String is
   begin
      if Ada.Command_Line.Argument_Count = 0 then
         return "help";
      end if;
      return Ada.Command_Line.Argument (1);
   end Command;

   function Is_Workflow_Command (Name : String) return Boolean is
   begin
      return
        Name = "build"
        or else Name = "test"
        or else Name = "check"
        or else Name = "format-check"
        or else Name = "prove"
        or else Name = "docs"
        or else Name = "examples"
        or else Name = "coverage"
        or else Name = "package"
        or else Name = "release-check"
        or else Name = "clean";
   end Is_Workflow_Command;

   procedure Put_Command_List is
   begin
      Ada.Text_IO.Put_Line
        ("build test check format-check prove docs examples coverage package release-check clean");
   end Put_Command_List;

   procedure Gate_Unavailable (Name : String) is
   begin
      Ada.Text_IO.Put_Line
        ("sedlib_tool: command '" & Name & "' is registered but no workflow gate is configured yet");
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end Gate_Unavailable;

   function Tests_Crate_Dir return String is
      Current : constant String := Ada.Directories.Current_Directory;
   begin
      if Ada.Directories.Exists (Current & "/tests.gpr") then
         return Current;
      elsif Ada.Directories.Exists (Current & "/tests/tests.gpr") then
         return Current & "/tests";
      else
         return Current;
      end if;
   end Tests_Crate_Dir;

   function Require_Builder return String is
      Builder : constant String := Project_Tools.Processes.Locate_Command ("gprbuild");
   begin
      if Builder = "" then
         Ada.Text_IO.Put_Line ("sedlib_tool: gprbuild command not found");
      end if;
      return Builder;
   end Require_Builder;

   function Run_Project (Label : String; Project_File : String) return Boolean is
      Builder : constant String := Require_Builder;
      Args : constant GNAT.OS_Lib.Argument_List :=
        [new String'("-P"), new String'(Project_File)];
   begin
      return Builder /= ""
        and then Project_Tools.Processes.Run_Status
          (Label   => Label,
           Dir     => Tests_Crate_Dir,
           Program => Builder,
           Args    => Args) = 0;
   end Run_Project;

   function Run_Alr
     (Label : String;
      Dir   : String;
      Args  : GNAT.OS_Lib.Argument_List) return Boolean
   is
      Alr : constant String := Project_Tools.Processes.Locate_Command ("alr");
   begin
      if Alr = "" then
         Ada.Text_IO.Put_Line ("sedlib_tool: alr command not found");
         return False;
      end if;

      return Project_Tools.Processes.Run_Status
        (Label   => Label,
         Dir     => Dir,
         Program => Alr,
         Args    => Args) = 0;
   end Run_Alr;

   function Run_Program
     (Label   : String;
      Dir     : String;
      Program : String;
      Args    : GNAT.OS_Lib.Argument_List) return Boolean
   is
   begin
      if Program = "" then
         Ada.Text_IO.Put_Line
           ("sedlib_tool: executable missing for " & Label);
         return False;
      end if;

      return Project_Tools.Processes.Run_Status
        (Label   => Label,
         Dir     => Dir,
         Program => Program,
         Args    => Args) = 0;
   end Run_Program;

   function Run_Root_Build return Boolean is
   begin
      return Run_Project ("build", "../sedlib.gpr");
   end Run_Root_Build;

   function Run_Test_Build return Boolean is
   begin
      return Run_Project ("test build", "tests.gpr");
   end Run_Test_Build;

   function Run_Built_Test_Suite return Boolean is
      No_Args : GNAT.OS_Lib.Argument_List (1 .. 0);
   begin
      return Project_Tools.Processes.Run_Status
          (Label   => "test",
           Dir     => Tests_Crate_Dir,
           Program => "./bin/sedlib_tests",
           Args    => No_Args) = 0;
   end Run_Built_Test_Suite;

   function Run_Test_Suite return Boolean is
   begin
      return Run_Test_Build and then Run_Built_Test_Suite;
   end Run_Test_Suite;

   function Run_Examples_Gate return Boolean is

      function Run_Example (Name : String; Expected : String) return Boolean is
         No_Args : GNAT.OS_Lib.Argument_List (1 .. 0);
         Output  : Unbounded_String;
         Reply   : constant Integer :=
           Project_Tools.Processes.Run_Status
             (Label   => "example " & Name,
              Dir     => Tests_Crate_Dir,
              Program => "../examples/bin/" & Name,
              Args    => No_Args,
              Output  => Output);
      begin
         if Reply /= 0 then
            return False;
         elsif To_String (Output) /= Expected then
            Ada.Text_IO.Put_Line
              ("sedlib_tool: example '" & Name & "' output mismatch");
            Ada.Text_IO.Put_Line ("expected:");
            Ada.Text_IO.Put (Expected);
            Ada.Text_IO.Put_Line ("actual:");
            Ada.Text_IO.Put (To_String (Output));
            return False;
         else
            return True;
         end if;
      end Run_Example;
   begin
      return Run_Project ("examples", "../examples/examples.gpr")
        and then Run_Example
          ("simple_substitution", "hello sedlib" & ASCII.LF & ASCII.LF)
        and then Run_Example
          ("public_api_facade", "hello facade" & ASCII.LF & ASCII.LF)
        and then Run_Example
          ("filter_lines", "keep one" & ASCII.LF & "keep two" & ASCII.LF & ASCII.LF)
        and then Run_Example
          ("compile_once", "AlphA" & ASCII.LF & "betA" & ASCII.LF & ASCII.LF)
        and then Run_Example
          ("stream_transform", "One" & ASCII.LF & "twO" & ASCII.LF)
        and then Run_Example
          ("custom_sink", "events: 2" & ASCII.LF & "bytes: 4" & ASCII.LF)
        and then Run_Example
          ("resource_provider", "input" & ASCII.LF & "from resource" & ASCII.LF & ASCII.LF)
        and then Run_Example
          ("cancellation", "cancelled" & ASCII.LF)
      ;
   end Run_Examples_Gate;

   function Check_Text_File (Path : String) return Boolean is
      Text : constant String := Project_Tools.Files.Read_Raw_File (Path);
      OK   : Boolean := True;
   begin
      for Index in Text'Range loop
         if Text (Index) = ASCII.HT then
            Ada.Text_IO.Put_Line
              ("sedlib_tool: tab character in " & Path);
            OK := False;
         end if;

         if Text (Index) = ASCII.LF
           and then Index > Text'First
           and then (Text (Index - 1) = ' ' or else Text (Index - 1) = ASCII.HT)
         then
            Ada.Text_IO.Put_Line
              ("sedlib_tool: trailing whitespace in " & Path);
            OK := False;
         end if;
      end loop;

      if Text'Length > 0
        and then (Text (Text'Last) = ' ' or else Text (Text'Last) = ASCII.HT)
      then
         Ada.Text_IO.Put_Line
           ("sedlib_tool: trailing whitespace at EOF in " & Path);
         OK := False;
      end if;

      return OK;
   end Check_Text_File;

   function Nonempty_File (Path : String) return Boolean is
   begin
      if not Project_Tools.Files.File_Exists (Path) then
         Ada.Text_IO.Put_Line ("sedlib_tool: missing file " & Path);
         return False;
      elsif Project_Tools.Files.Read_Raw_File (Path)'Length = 0 then
         Ada.Text_IO.Put_Line ("sedlib_tool: empty file " & Path);
         return False;
      else
         return True;
      end if;
   end Nonempty_File;

   function Check_Tree (Root : String; Pattern : String) return Boolean is
      Skip : constant Project_Tools.Files.Name_List :=
        [To_Unbounded_String ("obj"), To_Unbounded_String ("bin")];
      Paths : constant Project_Tools.Files.Path_List :=
        Project_Tools.Files.List_Tree (Root, Pattern, Skip);
      OK : Boolean := True;
   begin
      for Path of Paths loop
         OK := Check_Text_File (To_String (Path)) and then OK;
      end loop;
      return OK;
   end Check_Tree;

   function Run_Format_Check return Boolean is
      Root : constant String := Tests_Crate_Dir & "/..";
   begin
      return
        Check_Tree (Root & "/src", "*.ads")
        and then Check_Tree (Root & "/src", "*.adb")
        and then Check_Tree (Root & "/tests/src", "*.ads")
        and then Check_Tree (Root & "/tests/src", "*.adb")
        and then Check_Tree (Root & "/examples", "*.adb")
        and then Check_Tree (Root & "/docs", "*.md")
        and then Check_Text_File (Root & "/README.md")
        and then Check_Text_File (Root & "/alire.toml")
        and then Check_Text_File (Root & "/alire.release.toml")
        and then Check_Text_File (Root & "/tests/alire.toml")
        and then Check_Text_File (Root & "/sedlib.gpr")
        and then Check_Text_File (Root & "/tests/tests.gpr")
        and then Check_Text_File (Root & "/examples/examples.gpr");
   end Run_Format_Check;

   function Reject_Pattern (Root : String; Pattern : String) return Boolean is
      Skip : constant Project_Tools.Files.Name_List :=
        [To_Unbounded_String (".git"),
         To_Unbounded_String ("alire"),
         To_Unbounded_String ("obj"),
         To_Unbounded_String ("bin")];
      Paths : constant Project_Tools.Files.Path_List :=
        Project_Tools.Files.List_Tree (Root, Pattern, Skip);
   begin
      if Paths'Length = 0 then
         return True;
      end if;

      for Path of Paths loop
         Ada.Text_IO.Put_Line
           ("sedlib_tool: forbidden non-Ada tooling file " & To_String (Path));
      end loop;
      return False;
   end Reject_Pattern;

   function Run_Docs_Check return Boolean is
      Root : constant String := Tests_Crate_Dir & "/..";
      OK   : Boolean := True;
   begin
      OK := Nonempty_File (Root & "/README.md") and then OK;
      OK := Nonempty_File (Root & "/CHANGELOG.md") and then OK;
      OK := Nonempty_File (Root & "/CONTRIBUTING.md") and then OK;
      OK := Nonempty_File (Root & "/LICENSE") and then OK;
      OK := Nonempty_File (Root & "/alire.release.toml") and then OK;
      OK := Nonempty_File (Root & "/docs/quickstart.md") and then OK;
      OK := Nonempty_File (Root & "/docs/language-reference.md") and then OK;
      OK := Nonempty_File (Root & "/docs/regexp-semantics.md") and then OK;
      OK := Nonempty_File (Root & "/docs/execution-model.md") and then OK;
      OK := Nonempty_File (Root & "/docs/public-api.md") and then OK;
      OK := Nonempty_File (Root & "/docs/streaming.md") and then OK;
      OK := Nonempty_File (Root & "/docs/resources.md") and then OK;
      OK := Nonempty_File (Root & "/docs/diagnostics.md") and then OK;
      OK := Nonempty_File (Root & "/docs/limits-and-security.md") and then OK;
      OK := Nonempty_File (Root & "/docs/portability.md") and then OK;
      OK := Nonempty_File (Root & "/docs/v1-traceability.md") and then OK;
      OK := Nonempty_File (Root & "/docs/testing.md") and then OK;
      OK := Nonempty_File (Root & "/docs/tooling.md") and then OK;
      OK := Nonempty_File (Root & "/docs/release.md") and then OK;
      OK := Nonempty_File (Root & "/docs/release-status.md") and then OK;
      OK := Nonempty_File (Root & "/docs/release-notes.md") and then OK;
      OK := Nonempty_File (Root & "/docs/accepted-findings.md") and then OK;
      OK := Nonempty_File (Root & "/docs/ai/project-overview.md") and then OK;
      OK := Nonempty_File (Root & "/docs/ai/architecture.md") and then OK;
      OK := Nonempty_File (Root & "/docs/ai/package-map.md") and then OK;
      OK := Nonempty_File (Root & "/docs/ai/invariants.md") and then OK;
      OK := Nonempty_File (Root & "/docs/ai/implementation-rules.md") and then OK;
      OK := Nonempty_File (Root & "/docs/ai/testing-rules.md") and then OK;
      OK := Nonempty_File (Root & "/docs/ai/task-playbook.md") and then OK;

      OK := not Project_Tools.Files.Any_File_Contains (Root & "/docs", "placeholder")
        and then OK;
      OK := not Project_Tools.Files.Any_File_Contains (Root & "/docs", "not implemented")
        and then OK;

      return OK;
   end Run_Docs_Check;

   function Run_Forbidden_Tooling_Check return Boolean is
      Root : constant String := Tests_Crate_Dir & "/..";
   begin
      return
        Reject_Pattern (Root, "*.sh")
        and then Reject_Pattern (Root, "*.py")
        and then Reject_Pattern (Root, "Makefile")
        and then Reject_Pattern (Root, "makefile")
        and then Reject_Pattern (Root, "*.mk")
        and then Reject_Pattern (Root, "*.pl")
        and then Reject_Pattern (Root, "*.rb")
        and then Reject_Pattern (Root, "*.js")
        and then Reject_Pattern (Root, "*.mjs")
        and then Reject_Pattern (Root, "*.cjs")
        and then Reject_Pattern (Root, "*.ts")
        and then Reject_Pattern (Root, "*.ps1")
        and then Reject_Pattern (Root, "*.psm1")
        and then Reject_Pattern (Root, "*.bat")
        and then Reject_Pattern (Root, "*.cmd");
   end Run_Forbidden_Tooling_Check;

   function Count_Tree_Files (Root : String; Pattern : String) return Natural is
      Skip : constant Project_Tools.Files.Name_List :=
        [To_Unbounded_String (".git"),
         To_Unbounded_String ("alire"),
         To_Unbounded_String ("bin")];
      Paths : constant Project_Tools.Files.Path_List :=
        Project_Tools.Files.List_Tree (Root, Pattern, Skip);
   begin
      return Paths'Length;
   end Count_Tree_Files;

   procedure Delete_Files_Matching (Root : String; Pattern : String) is
      Skip  : Project_Tools.Files.Name_List (1 .. 0);
      Paths : constant Project_Tools.Files.Path_List :=
        Project_Tools.Files.List_Tree (Root, Pattern, Skip);
   begin
      for Path of Paths loop
         Project_Tools.Files.Delete_File_If_Present (To_String (Path));
      end loop;
   end Delete_Files_Matching;

   procedure Delete_Local_Files_Matching (Root : String; Pattern : String) is
      Skip  : constant Project_Tools.Files.Name_List :=
        [To_Unbounded_String (".git"),
         To_Unbounded_String ("alire")];
      Paths : constant Project_Tools.Files.Path_List :=
        Project_Tools.Files.List_Tree (Root, Pattern, Skip);
   begin
      for Path of Paths loop
         Project_Tools.Files.Delete_File_If_Present (To_String (Path));
      end loop;
   end Delete_Local_Files_Matching;

   procedure Delete_Release_Build_Artifacts (Root : String) is
   begin
      Project_Tools.Files.Delete_Tree (Root & "/obj");
      Project_Tools.Files.Delete_Tree (Root & "/lib");
      Project_Tools.Files.Delete_Tree (Root & "/bin");
      Project_Tools.Files.Delete_Tree (Root & "/coverage");
      Project_Tools.Files.Delete_Tree (Root & "/tests/obj");
      Project_Tools.Files.Delete_Tree (Root & "/tests/bin");
      Project_Tools.Files.Delete_Tree (Root & "/examples/obj");
      Project_Tools.Files.Delete_Tree (Root & "/examples/bin");
      Project_Tools.Files.Delete_Tree (Root & "/alire");

      Delete_Files_Matching (Root, "*.ali");
      Delete_Files_Matching (Root, "*.o");
      Delete_Files_Matching (Root, "*.gcno");
      Delete_Files_Matching (Root, "*.gcda");
      Delete_Files_Matching (Root, "*.gcov");
      Project_Tools.Files.Delete_File_If_Present (Root & "/diag_dump");
   end Delete_Release_Build_Artifacts;

   procedure Delete_Local_Build_Artifacts (Root : String) is
   begin
      Project_Tools.Files.Delete_Tree (Root & "/obj");
      Project_Tools.Files.Delete_Tree (Root & "/lib");
      Project_Tools.Files.Delete_Tree (Root & "/bin");
      Project_Tools.Files.Delete_Tree (Root & "/tests/obj");
      Project_Tools.Files.Delete_Tree (Root & "/tests/bin");
      Project_Tools.Files.Delete_Tree (Root & "/examples/obj");
      Project_Tools.Files.Delete_Tree (Root & "/examples/bin");
      Project_Tools.Files.Delete_Tree (Root & "/coverage");

      Delete_Local_Files_Matching (Root, "*.ali");
      Delete_Local_Files_Matching (Root, "*.o");
      Delete_Local_Files_Matching (Root, "*.gcno");
      Delete_Local_Files_Matching (Root, "*.gcda");
      Delete_Local_Files_Matching (Root, "*.gcov");
      Delete_Local_Files_Matching (Root, "*.bexch");
      Delete_Local_Files_Matching (Root, "*.stdout");
      Delete_Local_Files_Matching (Root, "*.stderr");
      Project_Tools.Files.Delete_File_If_Present (Root & "/diag_dump");
   end Delete_Local_Build_Artifacts;

   function Run_Release_Archive_Content_Check
     (Root : String; Description : String) return Boolean
   is
      Skip : Project_Tools.Files.Name_List (1 .. 0);
      OK   : Boolean := True;

      function Reject_Directory (Relative : String) return Boolean is
         Path : constant String := Root & "/" & Relative;
      begin
         if Project_Tools.Files.Directory_Exists (Path) then
            Ada.Text_IO.Put_Line
              ("sedlib_tool: " & Description
               & " contains generated directory " & Relative);
            return False;
         else
            return True;
         end if;
      end Reject_Directory;

      function Reject_File_Pattern (Pattern : String) return Boolean is
         Paths : constant Project_Tools.Files.Path_List :=
           Project_Tools.Files.List_Tree (Root, Pattern, Skip);
      begin
         if Paths'Length = 0 then
            return True;
         end if;

         for Path of Paths loop
            Ada.Text_IO.Put_Line
              ("sedlib_tool: " & Description
               & " contains generated file " & To_String (Path));
         end loop;
         return False;
      end Reject_File_Pattern;
   begin
      if not Project_Tools.Files.Directory_Exists (Root) then
         Ada.Text_IO.Put_Line
           ("sedlib_tool: missing release source tree " & Root);
         return False;
      end if;

      OK := Reject_Directory ("obj") and then OK;
      OK := Reject_Directory ("lib") and then OK;
      OK := Reject_Directory ("bin") and then OK;
      OK := Reject_Directory ("coverage") and then OK;
      OK := Reject_Directory ("alire") and then OK;
      OK := Reject_Directory ("tests/obj") and then OK;
      OK := Reject_Directory ("tests/bin") and then OK;
      OK := Reject_Directory ("examples/obj") and then OK;
      OK := Reject_Directory ("examples/bin") and then OK;

      OK := Reject_File_Pattern ("*.ali") and then OK;
      OK := Reject_File_Pattern ("*.o") and then OK;
      OK := Reject_File_Pattern ("*.gcno") and then OK;
      OK := Reject_File_Pattern ("*.gcda") and then OK;
      OK := Reject_File_Pattern ("*.gcov") and then OK;
      OK := Reject_File_Pattern ("diag_dump") and then OK;
      OK := Reject_File_Pattern ("alire.publish.toml") and then OK;
      OK := Reject_File_Pattern ("alire.build.toml") and then OK;

      return OK;
   end Run_Release_Archive_Content_Check;

   function Run_Static_Analysis_Check return Boolean is
      Root : constant String := Tests_Crate_Dir & "/..";
      Skip : constant Project_Tools.Files.Name_List :=
        [To_Unbounded_String ("obj"), To_Unbounded_String ("bin")];
      Branch_Tokens : constant Project_Tools.Ada_Source.String_List :=
        [To_Unbounded_String ("go" & "to")];
      Unsafe_Tokens : constant Project_Tools.Ada_Source.String_List :=
        [To_Unbounded_String ("unchecked_conversion"),
         To_Unbounded_String ("unchecked_deallocation")];
      OK   : Boolean := True;

      function Check
        (Dir     : String;
         Tokens  : Project_Tools.Ada_Source.String_List;
         Purpose : String) return Boolean
      is
         Found : constant String :=
           Project_Tools.Ada_Source.First_Source_File_With_Code_Token
             (Dir, Tokens, Skip);
      begin
         if Found = "" then
            return True;
         else
            Ada.Text_IO.Put_Line
              ("sedlib_tool: forbidden Ada code token for "
               & Purpose & " in " & Found);
            return False;
         end if;
      end Check;
   begin
      OK := Check (Root & "/src", Branch_Tokens, "no " & "go" & "to")
        and then OK;
      OK := Check (Root & "/tests/src", Branch_Tokens, "no " & "go" & "to")
        and then OK;
      OK := Check (Root & "/examples", Branch_Tokens, "no " & "go" & "to")
        and then OK;

      OK := Check (Root & "/src", Unsafe_Tokens, "unsafe Ada features")
        and then OK;

      return OK;
   end Run_Static_Analysis_Check;

   function Run_Alire_Manifest_Validation return Boolean is
      Root : constant String := Tests_Crate_Dir & "/..";
      Show_Args : constant GNAT.OS_Lib.Argument_List :=
        [new String'("show")];
   begin
      Project_Tools.Alire_Manifests.Require_Pin_Free_Crate_Manifest
        (Root & "/alire.release.toml", "sedlib");
      Project_Tools.Alire_Manifests.Require_Release_Dependency
        (Root & "/alire.release.toml", "regexp");

      return Run_Alr ("root manifest validation", Root, Show_Args)
        and then Run_Alr
          ("tests manifest validation", Tests_Crate_Dir, Show_Args);
   end Run_Alire_Manifest_Validation;

   function Require_Contains
     (Path : String; Text : String; Description : String) return Boolean
   is
   begin
      if not Project_Tools.Files.File_Contains (Path, Text) then
         Ada.Text_IO.Put_Line
           ("sedlib_tool: " & Description & " missing from " & Path);
         return False;
      else
         return True;
      end if;
   end Require_Contains;

   function Manifest_Value (Path : String; Key : String) return String is
      Text : constant String := Project_Tools.Files.Read_Raw_File (Path);
   begin
      return Project_Tools.TOML.String_Value_After (Text, Key & " =", Text'First);
   end Manifest_Value;

   function Require_Equal
     (Left : String; Right : String; Description : String) return Boolean
   is
   begin
      if Left /= Right then
         Ada.Text_IO.Put_Line
           ("sedlib_tool: " & Description & " mismatch: '" & Left
            & "' /= '" & Right & "'");
         return False;
      else
         return True;
      end if;
   end Require_Equal;

   function Run_Release_Metadata_Check return Boolean is
      Root          : constant String := Tests_Crate_Dir & "/..";
      Root_Manifest : constant String := Root & "/alire.toml";
      Test_Manifest : constant String := Root & "/tests/alire.toml";
      Root_Version  : constant String :=
        Manifest_Value (Root_Manifest, "version");
      Test_Version  : constant String :=
        Manifest_Value (Test_Manifest, "version");
      OK            : Boolean := True;
   begin
      OK := Nonempty_File (Root & "/README.md") and then OK;
      OK := Nonempty_File (Root & "/CHANGELOG.md") and then OK;
      OK := Nonempty_File (Root & "/CONTRIBUTING.md") and then OK;
      OK := Nonempty_File (Root & "/LICENSE") and then OK;

      OK := Require_Equal
        (Root_Version, Test_Version, "root/tests manifest version")
        and then OK;
      OK := Require_Contains
        (Root & "/CHANGELOG.md", "## " & Root_Version, "current changelog entry")
        and then OK;
      OK := Require_Contains
        (Root & "/LICENSE", "MIT License", "MIT license header") and then OK;
      OK := Require_Contains
        (Root & "/README.md",
         "deterministic, bounded, embeddable sed-like",
         "README purpose statement") and then OK;
      OK := Require_Contains
        (Root & "/README.md",
         "does not claim complete POSIX sed compatibility",
         "README compatibility statement") and then OK;
      OK := Require_Contains
        (Root & "/README.md", "alr build", "README build command")
        and then OK;
      OK := Require_Contains
        (Root & "/README.md", "sedlib_tool test", "README test command")
        and then OK;
      OK := Require_Contains
        (Root & "/README.md",
         "Sedlib.Convenience.Transform",
         "README minimal API example") and then OK;
      OK := Require_Contains
        (Root & "/README.md",
         "docs/release-status.md",
         "README release status link") and then OK;
      OK := Require_Contains
        (Root & "/README.md",
         "executable convenience operations live in `Sedlib.Convenience`",
         "README public API facade decision") and then OK;
      OK := Require_Contains
        (Root & "/README.md", "MIT", "README license") and then OK;
      OK := Require_Contains
        (Root & "/CONTRIBUTING.md",
         "All authoritative repository tooling must be implemented in Ada",
         "CONTRIBUTING Ada-only tooling rule") and then OK;
      OK := Require_Equal
        (Root_Version,
         Manifest_Value (Root & "/alire.release.toml", "version"),
         "root/release manifest version") and then OK;

      return OK;
   end Run_Release_Metadata_Check;

   function Run_Release_Notes_Check return Boolean is
      Root          : constant String := Tests_Crate_Dir & "/..";
      Root_Version  : constant String :=
        Manifest_Value (Root & "/alire.toml", "version");
      Notes         : constant String := Root & "/docs/release-notes.md";
      Status        : constant String := Root & "/docs/release-status.md";
      Findings      : constant String := Root & "/docs/accepted-findings.md";
      Changelog     : constant String := Root & "/CHANGELOG.md";
      OK            : Boolean := True;
   begin
      OK := Nonempty_File (Notes) and then OK;
      OK := Nonempty_File (Status) and then OK;
      OK := Nonempty_File (Findings) and then OK;

      OK := Require_Contains
        (Notes, "## " & Root_Version, "current release notes entry")
        and then OK;
      OK := Require_Contains
        (Notes, "Status:", "release notes status") and then OK;
      OK := Require_Contains
        (Notes, "Status: development baseline, not V1 complete.",
         "release notes non-V1 status") and then OK;
      OK := Require_Contains
        (Notes, "Summary:", "release notes summary") and then OK;
      OK := Require_Contains
        (Notes, "Verification:", "release notes verification") and then OK;
      OK := Require_Contains
        (Notes, "`sedlib_tool check`", "release notes check gate")
        and then OK;
      OK := Require_Contains
        (Notes, "`sedlib_tool prove`", "release notes prove gate")
        and then OK;
      OK := Require_Contains
        (Notes, "`sedlib_tool coverage`", "release notes coverage gate")
        and then OK;
      OK := Require_Contains
        (Notes, "`sedlib_tool release-check`", "release notes release gate")
        and then OK;
      OK := Require_Contains
        (Notes, "docs/release-status.md", "release notes status document")
        and then OK;
      OK := Require_Contains
        (Notes, "not a V1 completeness declaration",
         "release notes non-completion declaration") and then OK;
      OK := Require_Contains
        (Notes, "Release-check success is an automation health signal",
         "release notes release-check status boundary") and then OK;

      OK := Require_Contains
        (Status, "Current status: development baseline, not V1 complete.",
         "release status current state")
        and then OK;
      OK := Require_Contains
        (Status, "Release status classification: development snapshot.",
         "release status classification") and then OK;
      OK := Require_Contains
        (Status, "sedlib_tool release-check", "release status release gate")
        and then OK;
      OK := Require_Contains
        (Status, "Release-check is an automation health gate, not a V1 completion gate.",
         "release status release-check boundary")
        and then OK;
      OK := Require_Contains
        (Status, "must not be described as full V1 completion",
         "release status non-completion policy") and then OK;
      OK := Require_Contains
        (Status, "Release status gate requirements:",
         "release status checked gate requirements") and then OK;
      OK := Require_Contains
        (Status, "release-check success alone must never be used as the V1 declaration criterion",
         "release status declaration criterion") and then OK;
      OK := Require_Contains
        (Status, "every documented command, address form, range form, resource operation",
         "release status semantic prerequisite") and then OK;
      OK := Require_Contains
        (Status, "proof-readiness work has moved beyond legality checks",
         "release status proof prerequisite") and then OK;

      OK := Require_Contains
        (Findings, "Policy:", "accepted findings policy") and then OK;
      OK := Require_Contains
        (Findings, "## " & Root_Version, "current accepted findings entry")
        and then OK;
      OK := Require_Contains
        (Findings, "No accepted findings for " & Root_Version & ".",
         "current accepted findings status") and then OK;

      OK := Require_Contains
        (Changelog, "## " & Root_Version, "matching changelog entry")
        and then OK;
      OK := Require_Contains
        (Changelog, "Initial repository baseline for sedlib",
         "release changelog summary") and then OK;

      return OK;
   end Run_Release_Notes_Check;

   function Run_Documentation_Coverage_Check return Boolean is
      Root     : constant String := Tests_Crate_Dir & "/..";
      Language : constant String := Root & "/docs/language-reference.md";
      Invars   : constant String := Root & "/docs/ai/invariants.md";
      API      : constant String := Root & "/docs/public-api.md";
      Tooling  : constant String := Root & "/docs/tooling.md";
      Trace    : constant String := Root & "/docs/v1-traceability.md";
      OK       : Boolean := True;
   begin
      OK := Require_Contains (Language, "`p`", "language p command")
        and then OK;
      OK := Require_Contains (Language, "`P`", "language P command")
        and then OK;
      OK := Require_Contains (Language, "`d`", "language d command")
        and then OK;
      OK := Require_Contains (Language, "`D`", "language D command")
        and then OK;
      OK := Require_Contains (Language, "`n`", "language n command")
        and then OK;
      OK := Require_Contains (Language, "`N`", "language N command")
        and then OK;
      OK := Require_Contains (Language, "`s`", "language substitution command")
        and then OK;
      OK := Require_Contains (Language, "`y/src/dst/`", "language y command")
        and then OK;
      OK := Require_Contains (Language, "`0,/regexp/`", "language zero range")
        and then OK;
      OK := Require_Contains (Language, "Resource names are opaque strings",
                              "resource opacity docs")
        and then OK;

      OK := Require_Contains (Invars, "INV-EXEC-001", "execution invariant")
        and then OK;
      OK := Require_Contains (Invars, "INV-RANGE-001", "range invariant")
        and then OK;
      OK := Require_Contains (Invars, "INV-SUB-001", "substitution invariant")
        and then OK;
      OK := Require_Contains (Invars, "INV-IO-001", "I/O invariant")
        and then OK;
      OK := Require_Contains (Invars, "INV-REGEXP-001", "regexp invariant")
        and then OK;
      OK := Require_Contains (Invars, "INV-LIMIT-001", "limit invariant")
        and then OK;
      OK := Require_Contains (Invars, "INV-TOOL-001", "tooling invariant")
        and then OK;

      OK := Require_Contains
        (API, "Sedlib.Convenience", "public API convenience package")
        and then OK;
      OK := Require_Contains
        (API, "settled Ada API decision", "public API root facade decision")
        and then OK;
      OK := Require_Contains
        (API, "illegal circular library-unit dependency",
         "public API circular dependency rationale")
        and then OK;
      OK := Require_Contains
        (API, "Sedlib.Execution", "public API execution package")
        and then OK;
      OK := Require_Contains
        (API, "Sedlib.Resources", "public API resources package")
        and then OK;
      OK := Require_Contains
        (Tooling, "leaves Alire dependency state alone",
         "tooling clean local dependency state")
        and then OK;
      OK := Require_Contains
        (Tooling, "`*.gcda`", "tooling clean coverage byproduct scope")
        and then OK;
      OK := Require_Contains
        (Trace, "V1-EXEC-001", "traceability execution separation")
        and then OK;
      OK := Require_Contains
        (Trace, "V1-LANG-007", "traceability substitution audit")
        and then OK;
      OK := Require_Contains
        (Trace, "V1-IO-003", "traceability resource provider audit")
        and then OK;
      OK := Require_Contains
        (Trace, "V1-TOOL-001", "traceability tooling audit")
        and then OK;
      OK := Require_Contains
        (Trace, "Current Highest-Value Gaps", "traceability gap list")
        and then OK;

      return OK;
   end Run_Documentation_Coverage_Check;

   function Run_Diagnostic_Code_Inventory_Check return Boolean is
      Root               : constant String := Tests_Crate_Dir & "/..";
      Diagnostics_Doc    : constant String := Root & "/docs/diagnostics.md";
      OK                 : Boolean := True;

      function Has_Prefix (Text : String; Prefix : String) return Boolean is
      begin
         return Text'Length >= Prefix'Length
           and then Text (Text'First .. Text'First + Prefix'Length - 1) = Prefix;
      end Has_Prefix;

      function Is_Stable_Identifier (Text : String) return Boolean is
      begin
         if not Has_Prefix (Text, "sedlib.") then
            return False;
         end if;

         for Character of Text loop
            if not
              (Character in 'a' .. 'z'
               or else Character in '0' .. '9'
               or else Character = '.'
               or else Character = '-')
            then
               return False;
            end if;
         end loop;

         return True;
      end Is_Stable_Identifier;

      function Is_Unique
        (Code : Sedlib.Diagnostics.Diagnostic_Code) return Boolean
      is
         Identifier : constant String := Sedlib.Diagnostics.Identifier (Code);
      begin
         for Other in Sedlib.Diagnostics.Diagnostic_Code loop
            exit when Other = Code;

            if Sedlib.Diagnostics.Identifier (Other) = Identifier then
               return False;
            end if;
         end loop;

         return True;
      end Is_Unique;
   begin
      for Code in Sedlib.Diagnostics.Diagnostic_Code loop
         declare
            Identifier : constant String := Sedlib.Diagnostics.Identifier (Code);
            Raw_Image  : constant String :=
              Sedlib.Diagnostics.Diagnostic_Code'Image (Code);
         begin
            if not Is_Stable_Identifier (Identifier) then
               Ada.Text_IO.Put_Line
                 ("sedlib_tool: invalid diagnostic identifier "
                  & Identifier);
               OK := False;
            end if;

            if Identifier = Raw_Image then
               Ada.Text_IO.Put_Line
                 ("sedlib_tool: diagnostic identifier exposes enum image "
                  & Raw_Image);
               OK := False;
            end if;

            if not Is_Unique (Code) then
               Ada.Text_IO.Put_Line
                 ("sedlib_tool: duplicate diagnostic identifier "
                  & Identifier);
               OK := False;
            end if;

            OK := Require_Contains
              (Diagnostics_Doc, Identifier, "diagnostic identifier inventory")
              and then OK;
         end;
      end loop;

      return OK;
   end Run_Diagnostic_Code_Inventory_Check;

   function Run_Example_Inventory_Check return Boolean is
      Root : constant String := Tests_Crate_Dir & "/..";
      OK   : Boolean := True;
   begin
      OK := Nonempty_File (Root & "/examples/simple_substitution.adb")
        and then OK;
      OK := Nonempty_File (Root & "/examples/public_api_facade.adb")
        and then OK;
      OK := Nonempty_File (Root & "/examples/filter_lines.adb") and then OK;
      OK := Nonempty_File (Root & "/examples/compile_once.adb") and then OK;
      OK := Nonempty_File (Root & "/examples/stream_transform.adb") and then OK;
      OK := Nonempty_File (Root & "/examples/custom_sink.adb") and then OK;
      OK := Nonempty_File (Root & "/examples/resource_provider.adb") and then OK;
      OK := Nonempty_File (Root & "/examples/cancellation.adb") and then OK;
      OK := Nonempty_File (Root & "/examples/examples.gpr") and then OK;

      OK := Require_Contains
        (Root & "/examples/examples.gpr",
         "simple_substitution.adb",
         "simple substitution example project entry") and then OK;
      OK := Require_Contains
        (Root & "/examples/examples.gpr",
         "public_api_facade.adb",
         "public API facade example project entry") and then OK;
      OK := Require_Contains
        (Root & "/examples/examples.gpr",
         "resource_provider.adb",
         "resource provider example project entry") and then OK;
      OK := Require_Contains
        (Root & "/examples/examples.gpr",
         "cancellation.adb",
         "cancellation example project entry") and then OK;

      return OK;
   end Run_Example_Inventory_Check;

   function Run_Test_Inventory_Check return Boolean is
      Root  : constant String := Tests_Crate_Dir & "/..";
      Smoke : constant String := Root & "/tests/src/sedlib_test_suite-smoke.adb";
      Addresses : constant String :=
        Root & "/tests/src/sedlib_test_suite-addresses.adb";
      Addresses_Spec : constant String := Root & "/src/sedlib-addresses.ads";
      Addresses_Test_Access : constant String :=
        Root & "/tests/src/sedlib-addresses_test_access.adb";
      Internal_Text_Spec : constant String :=
        Root & "/src/sedlib-internal_text.ads";
      Control_Flow : constant String :=
        Root & "/tests/src/sedlib_test_suite-control_flow.adb";
      Cycle_Control : constant String :=
        Root & "/tests/src/sedlib_test_suite-cycle_control.adb";
      Diagnostics : constant String :=
        Root & "/tests/src/sedlib_test_suite-diagnostics.adb";
      Diagnostics_Spec : constant String := Root & "/src/sedlib-diagnostics.ads";
      Lexer_Test_Access : constant String :=
        Root & "/tests/src/sedlib-lexer_test_access.adb";
      Bounded_Buffers_Spec : constant String :=
        Root & "/src/sedlib-bounded_buffers.ads";
      Bounded_Buffers_Test_Access : constant String :=
        Root & "/tests/src/sedlib-bounded_buffers_test_access.adb";
      Foundation : constant String :=
        Root & "/tests/src/sedlib_test_suite-foundation.adb";
      IO_Suite : constant String := Root & "/tests/src/sedlib_test_suite-io.adb";
      List_Command : constant String :=
        Root & "/tests/src/sedlib_test_suite-list_command.adb";
      Event_Queues_Spec : constant String := Root & "/src/sedlib-event_queues.ads";
      Event_Queues_Test_Access : constant String :=
        Root & "/tests/src/sedlib-event_queues_test_access.adb";
      Limits : constant String :=
        Root & "/tests/src/sedlib_test_suite-limits.adb";
      Output_Ordering : constant String :=
        Root & "/tests/src/sedlib_test_suite-output_ordering.adb";
      Pattern_Spaces : constant String :=
        Root & "/tests/src/sedlib_test_suite-pattern_spaces.adb";
      Properties : constant String :=
        Root & "/tests/src/sedlib_test_suite-properties.adb";
      Resources : constant String :=
        Root & "/tests/src/sedlib_test_suite-resources.adb";
      Regexp_Adapter_Spec : constant String :=
        Root & "/src/sedlib-regexp_adapter.ads";
      Regexp_Adapter_Tests : constant String :=
        Root & "/tests/src/sedlib_test_suite-regexp_adapter.adb";
      Regexp_Adapter_Test_Access : constant String :=
        Root & "/tests/src/sedlib-regexp_adapter_test_access.adb";
      Substitution_Spec : constant String :=
        Root & "/src/sedlib-substitution.ads";
      Substitution : constant String :=
        Root & "/tests/src/sedlib_test_suite-substitution.adb";
      Text_Commands : constant String :=
        Root & "/tests/src/sedlib_test_suite-text_commands.adb";
      Transliteration : constant String :=
        Root & "/tests/src/sedlib_test_suite-transliteration.adb";
      OK    : Boolean := True;
   begin
      OK := Nonempty_File (Root & "/tests/src/sedlib_tests.adb") and then OK;
      OK := Nonempty_File (Root & "/tests/src/sedlib_test_suite.adb")
        and then OK;
      OK := Nonempty_File (Root & "/tests/src/sedlib_test_suite-smoke.adb")
        and then OK;
      OK := Nonempty_File
        (Root & "/tests/src/sedlib_test_suite-addresses.adb") and then OK;
      OK := Nonempty_File
        (Root & "/tests/src/sedlib_test_suite-control_flow.adb") and then OK;
      OK := Nonempty_File
        (Root & "/tests/src/sedlib_test_suite-cycle_control.adb") and then OK;
      OK := Nonempty_File
        (Root & "/tests/src/sedlib_test_suite-diagnostics.adb") and then OK;
      OK := Nonempty_File
        (Root & "/tests/src/sedlib_test_suite-foundation.adb") and then OK;
      OK := Nonempty_File
        (Root & "/tests/src/sedlib_test_suite-io.adb") and then OK;
      OK := Nonempty_File
        (Root & "/tests/src/sedlib_test_suite-list_command.adb")
        and then OK;
      OK := Nonempty_File
        (Root & "/tests/src/sedlib_test_suite-limits.adb") and then OK;
      OK := Nonempty_File
        (Root & "/tests/src/sedlib_test_suite-output_ordering.adb")
        and then OK;
      OK := Nonempty_File
        (Root & "/tests/src/sedlib_test_suite-pattern_spaces.adb") and then OK;
      OK := Nonempty_File
        (Root & "/tests/src/sedlib_test_suite-properties.adb") and then OK;
      OK := Nonempty_File
        (Root & "/tests/src/sedlib_test_suite-resources.adb") and then OK;
      OK := Nonempty_File
        (Root & "/tests/src/sedlib_test_suite-substitution.adb") and then OK;
      OK := Nonempty_File
        (Root & "/tests/src/sedlib_test_suite-text_commands.adb") and then OK;
      OK := Nonempty_File
        (Root & "/tests/src/sedlib_test_suite-transliteration.adb")
        and then OK;
      OK := Nonempty_File (Addresses_Test_Access) and then OK;
      OK := Nonempty_File (Lexer_Test_Access) and then OK;
      OK := Nonempty_File (Bounded_Buffers_Test_Access) and then OK;
      OK := Nonempty_File (Event_Queues_Test_Access) and then OK;
      OK := Nonempty_File (Root & "/tests/src/sedlib_tool.adb") and then OK;

      OK := Require_Contains
        (Root & "/tests/src/sedlib_test_suite.adb",
         "Sedlib_Test_Suite.Addresses",
         "address suite registration") and then OK;
      OK := Require_Contains
        (Root & "/tests/src/sedlib_test_suite.adb",
         "Sedlib_Test_Suite.Control_Flow",
         "control-flow suite registration") and then OK;
      OK := Require_Contains
        (Root & "/tests/src/sedlib_test_suite.adb",
         "Sedlib_Test_Suite.Cycle_Control",
         "cycle-control suite registration") and then OK;
      OK := Require_Contains
        (Root & "/tests/src/sedlib_test_suite.adb",
         "Sedlib_Test_Suite.Diagnostics",
         "diagnostics suite registration") and then OK;
      OK := Require_Contains
        (Root & "/tests/src/sedlib_test_suite.adb",
         "Sedlib_Test_Suite.Foundation",
         "foundation suite registration") and then OK;
      OK := Require_Contains
        (Root & "/tests/src/sedlib_test_suite.adb",
         "Sedlib_Test_Suite.IO",
         "IO suite registration") and then OK;
      OK := Require_Contains
        (Root & "/tests/src/sedlib_test_suite.adb",
         "Sedlib_Test_Suite.List_Command",
         "list-command suite registration") and then OK;
      OK := Require_Contains
        (Root & "/tests/src/sedlib_test_suite.adb",
         "Sedlib_Test_Suite.Limits",
         "limits suite registration") and then OK;
      OK := Require_Contains
        (Root & "/tests/src/sedlib_test_suite.adb",
         "Sedlib_Test_Suite.Output_Ordering",
         "output-ordering suite registration") and then OK;
      OK := Require_Contains
        (Root & "/tests/src/sedlib_test_suite.adb",
         "Sedlib_Test_Suite.Pattern_Spaces",
         "pattern-space suite registration") and then OK;
      OK := Require_Contains
        (Root & "/tests/src/sedlib_test_suite.adb",
         "Sedlib_Test_Suite.Resources",
         "resource suite registration") and then OK;
      OK := Require_Contains
        (Root & "/tests/src/sedlib_test_suite.adb",
         "Sedlib_Test_Suite.Properties",
         "properties suite registration") and then OK;
      OK := Require_Contains
        (Root & "/tests/src/sedlib_test_suite.adb",
         "Sedlib_Test_Suite.Substitution",
         "substitution suite registration") and then OK;
      OK := Require_Contains
        (Root & "/tests/src/sedlib_test_suite.adb",
         "Sedlib_Test_Suite.Text_Commands",
         "text-command suite registration") and then OK;
      OK := Require_Contains
        (Root & "/tests/src/sedlib_test_suite.adb",
         "Sedlib_Test_Suite.Transliteration",
         "transliteration suite registration") and then OK;
      OK := Require_Contains
        (Foundation, "Checked_Add_Fails_One_Beyond_Limit",
         "checked arithmetic boundary tests") and then OK;
      OK := Require_Contains
        (Internal_Text_Spec, "First_Invalid_UTF8_Offset'Result <= Value'Length",
         "UTF-8 invalid-offset proof contract") and then OK;
      OK := Require_Contains
        (Internal_Text_Spec, "UTF8_Scalar_Count'Result <= Value'Length",
         "UTF-8 scalar-count proof contract") and then OK;
      OK := Require_Contains
        (Internal_Text_Spec, "Value'Last - Index + 1",
         "UTF-8 sequence progress proof contract") and then OK;
      OK := Require_Contains
        (Substitution_Spec, "for all Character of Replacement",
         "substitution literal proof contract") and then OK;
      OK := Require_Contains
        (Substitution_Spec, "Output_Append_Fits",
         "substitution output append proof contract") and then OK;
      OK := Require_Contains
        (Substitution_Spec, "Output_Length_After_Append'Result",
         "substitution output length proof contract") and then OK;
      OK := Require_Contains
        (Substitution_Spec, "Append_Output_Part",
         "substitution output append proof boundary") and then OK;
      OK := Require_Contains
        (Substitution_Spec, "Output_Composition_Fits",
         "substitution output composition proof contract") and then OK;
      OK := Require_Contains
        (Substitution_Spec, "Build_Prefixed_Output",
         "substitution prefixed-output proof boundary") and then OK;
      OK := Require_Contains
        (Substitution_Spec, "Commit_Output_To_Text",
         "substitution output commit proof boundary") and then OK;
      OK := Require_Contains
        (Regexp_Adapter_Spec, "Compile_Status_Detail",
         "regexp compile stable status detail boundary") and then OK;
      OK := Require_Contains
        (Regexp_Adapter_Spec, "Compile_Diagnostic_Code",
         "regexp compile diagnostic-code boundary") and then OK;
      OK := Require_Contains
        (Regexp_Adapter_Spec, "Compile_Diagnostic_Domain",
         "regexp compile diagnostic-domain boundary") and then OK;
      OK := Require_Contains
        (Regexp_Adapter_Spec, "Replacement_Validation_Status_Detail",
         "regexp replacement validation stable status detail boundary")
        and then OK;
      OK := Require_Contains
        (Regexp_Adapter_Spec, "Replacement_Validation_Diagnostic_Code",
         "regexp replacement validation diagnostic-code boundary") and then OK;
      OK := Require_Contains
        (Regexp_Adapter_Spec, "Match_Failure",
         "regexp match failure classification boundary") and then OK;
      OK := Require_Contains
        (Regexp_Adapter_Spec, "Match_Status_Detail",
         "regexp match stable status detail boundary") and then OK;
      OK := Require_Contains
        (Regexp_Adapter_Spec, "Replacement_Failure",
         "regexp replacement failure classification boundary") and then OK;
      OK := Require_Contains
        (Regexp_Adapter_Spec, "Replacement_Status_Detail",
         "regexp replacement stable status detail boundary") and then OK;
      OK := Require_Contains
        (Regexp_Adapter_Tests, "Compile_Status_Mappings_Are_Stable",
         "direct regexp compile status mapping tests") and then OK;
      OK := Require_Contains
        (Regexp_Adapter_Tests, "Replacement_Validation_Status_Mappings_Are_Stable",
         "direct regexp replacement validation mapping tests") and then OK;
      OK := Require_Contains
        (Regexp_Adapter_Test_Access, "Replacement_Invalid_Escape",
         "direct regexp invalid replacement escape mapping tests") and then OK;
      OK := Require_Contains
        (Regexp_Adapter_Test_Access, "Replacement_Unterminated_Case_Conversion",
         "direct regexp unterminated replacement case conversion mapping tests")
        and then OK;
      OK := Require_Contains
        (Regexp_Adapter_Tests, "Match_Status_Mappings_Are_Stable",
         "direct regexp match status mapping tests") and then OK;
      OK := Require_Contains
        (Regexp_Adapter_Tests, "Replacement_Status_Mappings_Are_Stable",
         "direct regexp replacement status mapping tests") and then OK;
      OK := Require_Contains
        (Foundation, "Convenience_Facade_Compiles_And_Transforms",
         "convenience facade tests") and then OK;
      OK := Require_Contains
        (Bounded_Buffers_Spec, "Can_Append",
         "bounded buffer capacity contract") and then OK;
      OK := Require_Contains
        (Bounded_Buffers_Test_Access, "Assert_Boundary_Behavior",
         "direct bounded buffer boundary helper tests") and then OK;
      OK := Require_Contains
        (Foundation, "Bounded_Buffer_Append_Respects_Capacity",
         "bounded buffer append capacity tests") and then OK;
      OK := Require_Contains
        (Foundation, "Bounded_Buffer_Delete_Prefix_Is_Bounded",
         "bounded buffer delete prefix tests") and then OK;
      OK := Require_Contains
        (Foundation, "Bounded_Buffer_Find_First_LF_Is_One_Based",
         "bounded buffer LF indexing tests") and then OK;
      OK := Require_Contains
        (Properties, "Property_Compile_And_Execution_Determinism",
         "deterministic property tests") and then OK;
      OK := Require_Contains
        (Properties, "Parser_Fuzz_Generated_Scripts_Are_Bounded",
         "parser fuzz tests") and then OK;
      OK := Require_Contains
        (Limits, "Resource_Command_Policy_Rejects_Read_Command",
         "resource command policy tests") and then OK;
      OK := Require_Contains
        (Limits, "Script_Byte_Limit_Succeeds_At_Exact_Boundary",
         "script byte exact-boundary compile limit tests") and then OK;
      OK := Require_Contains
        (Limits, "Regexp_Address_Expression_Limit_Succeeds_At_Exact_Boundary",
         "regexp address expression exact-boundary compile limit tests")
        and then OK;
      OK := Require_Contains
        (Limits, "Substitution_Expression_Limit_Succeeds_At_Exact_Boundary",
         "substitution expression exact-boundary compile limit tests")
        and then OK;
      OK := Require_Contains
        (Limits, "Substitution_Replacement_Limit_Succeeds_At_Exact_Boundary",
         "substitution replacement exact-boundary compile limit tests")
        and then OK;
      OK := Require_Contains
        (Limits, "Text_Operand_Limit_Succeeds_At_Exact_Boundary",
         "text operand exact-boundary compile limit tests") and then OK;
      OK := Require_Contains
        (Control_Flow, "Command_Count_Limit_Succeeds_At_Exact_Boundary",
         "command count exact-boundary compile limit tests") and then OK;
      OK := Require_Contains
        (Control_Flow, "Label_Length_Limit_Succeeds_At_Exact_Boundary",
         "label length exact-boundary compile limit tests") and then OK;
      OK := Require_Contains
        (Control_Flow, "Label_Count_Limit_Succeeds_At_Exact_Boundary",
         "label count exact-boundary compile limit tests") and then OK;
      OK := Require_Contains
        (Control_Flow, "Group_Depth_Limit_Succeeds_At_Exact_Boundary",
         "group depth exact-boundary compile limit tests") and then OK;
      OK := Require_Contains
        (Limits, "Output_Byte_Limit_Succeeds_At_Exact_Boundary",
         "output limit boundary tests") and then OK;
      OK := Require_Contains
        (Limits, "oversized input record reports stable diagnostic code",
         "input record limit diagnostic-code tests") and then OK;
      OK := Require_Contains
        (Limits, "oversized input record reports stable diagnostic identifier",
         "input record limit diagnostic-identifier tests") and then OK;
      OK := Require_Contains
        (Limits, "Input_Record_Byte_Limit_Succeeds_At_Exact_Boundary",
         "input record exact-boundary limit tests") and then OK;
      OK := Require_Contains
        (Limits, "pattern space limit reports stable diagnostic code",
         "pattern-space limit diagnostic-code tests") and then OK;
      OK := Require_Contains
        (Limits, "pattern space limit reports stable diagnostic identifier",
         "pattern-space limit diagnostic-identifier tests") and then OK;
      OK := Require_Contains
        (Limits, "hold space limit reports stable diagnostic code",
         "hold-space limit diagnostic-code tests") and then OK;
      OK := Require_Contains
        (Limits, "hold space limit reports stable diagnostic identifier",
         "hold-space limit diagnostic-identifier tests") and then OK;
      OK := Require_Contains
        (Limits, "text mode mismatch reports program-not-executable code",
         "program-not-executable text-mode diagnostic tests") and then OK;
      OK := Require_Contains
        (Limits, "text mode mismatch reports stable diagnostic identifier",
         "program-not-executable text-mode diagnostic-identifier tests")
        and then OK;
      OK := Require_Contains
        (Limits, "invalid UTF-8 input reports stable diagnostic identifier",
         "invalid UTF-8 input diagnostic-identifier tests") and then OK;
      OK := Require_Contains
        (IO_Suite, "Total_Instruction_Limit_Fails_Execution",
         "total instruction limit execution tests") and then OK;
      OK := Require_Contains
        (IO_Suite, "total instruction limit reports stable diagnostic code",
         "total instruction limit diagnostic-code tests") and then OK;
      OK := Require_Contains
        (IO_Suite, "stream exception reports stable diagnostic code",
         "stream input exception diagnostic-code tests") and then OK;
      OK := Require_Contains
        (IO_Suite, "source exception reports stable diagnostic code",
         "input callback exception diagnostic-code tests") and then OK;
      OK := Require_Contains
        (IO_Suite, "sink rejection reports stable diagnostic code",
         "output write failure diagnostic-code tests") and then OK;
      OK := Require_Contains
        (IO_Suite, "sink exception reports stable diagnostic code",
         "output callback exception diagnostic-code tests") and then OK;
      OK := Require_Contains
        (Limits, "output event limit reports stable diagnostic code",
         "output event limit diagnostic-code tests") and then OK;
      OK := Require_Contains
        (Limits, "output event limit reports stable diagnostic identifier",
         "output event limit diagnostic-identifier tests") and then OK;
      OK := Require_Contains
        (Limits, "Output_Event_Limit_Succeeds_At_Exact_Boundary",
         "output event exact-boundary limit tests") and then OK;
      OK := Require_Contains
        (Limits, "output byte limit reports stable diagnostic code",
         "output byte limit diagnostic-code tests") and then OK;
      OK := Require_Contains
        (Limits, "output byte limit reports stable diagnostic identifier",
         "output byte limit diagnostic-identifier tests") and then OK;
      OK := Require_Contains
        (Limits, "pending append event limit reports stable diagnostic code",
         "pending append event limit diagnostic-code tests") and then OK;
      OK := Require_Contains
        (Limits, "pending append event limit reports stable diagnostic identifier",
         "pending append event limit diagnostic-identifier tests") and then OK;
      OK := Require_Contains
        (Limits, "Pending_Append_Event_Limit_Succeeds_At_Exact_Boundary",
         "pending append exact-boundary event limit tests") and then OK;
      OK := Require_Contains
        (Limits, "pending append byte limit reports stable diagnostic code",
         "pending append byte limit diagnostic-code tests") and then OK;
      OK := Require_Contains
        (Limits, "pending append byte limit reports stable diagnostic identifier",
         "pending append byte limit diagnostic-identifier tests") and then OK;
      OK := Require_Contains
        (Event_Queues_Spec, "Can_Queue_Pending",
         "pending output queue capacity contract") and then OK;
      OK := Require_Contains
        (Event_Queues_Test_Access, "Assert_Pending_Queue_Failure_Is_Atomic",
         "direct pending output atomic-failure helper tests") and then OK;
      OK := Require_Contains
        (Limits, "Event_Queue_Size_Accounting_Is_Bounded",
         "direct event queue byte accounting tests") and then OK;
      OK := Require_Contains
        (Limits, "Event_Queue_Accepts_Exact_Pending_Boundary",
         "direct event queue exact-boundary tests") and then OK;
      OK := Require_Contains
        (Limits, "Event_Queue_Rejects_Overflow_Atomically",
         "direct event queue atomic overflow tests") and then OK;
      OK := Require_Contains
        (Limits, "Invalid_Program_Execution_Fails_Structurally",
         "invalid program execution tests") and then OK;
      OK := Require_Contains
        (Limits, "invalid program reports program-not-executable code",
         "invalid program diagnostic-code tests") and then OK;
      OK := Require_Contains
        (Limits, "invalid program reports stable diagnostic identifier",
         "invalid program diagnostic-identifier tests") and then OK;
      OK := Require_Contains
        (Limits, "Execution_Statistics_Count_Input_Output_And_Hold",
         "execution statistics tests") and then OK;

      OK := Require_Contains
        (Addresses, "Final_Address_Does_Not_Create_Synthetic_Record",
         "final address record-model tests") and then OK;
      OK := Require_Contains
        (Addresses, "Range_Negation_Selects_Outside_Range",
         "range negation tests") and then OK;
      OK := Require_Contains
        (Addresses, "Regexp_Range_Persists_Across_Source_Boundary",
         "regexp range source-boundary tests") and then OK;
      OK := Require_Contains
        (Addresses,
         "Numeric_Range_Line_Numbers_Continue_Across_Source_Boundary",
         "numeric range source-boundary tests") and then OK;
      OK := Require_Contains
        (Addresses, "Range_After_N_Preserves_Selected_Source_Metadata",
         "range n source metadata tests") and then OK;
      OK := Require_Contains
        (Addresses, "Extended_Zero_Regexp_Range_Deletes_Through_Match",
         "extended zero regexp range tests") and then OK;
      OK := Require_Contains
        (Addresses_Spec, "Relative_End_Line",
         "relative range endpoint contract") and then OK;
      OK := Require_Contains
        (Addresses_Test_Access, "Assert_Relative_End_Arithmetic",
         "direct relative range endpoint arithmetic tests") and then OK;
      OK := Require_Contains
        (Addresses, "Address_Periodic_Arithmetic_Is_Bounded",
         "direct periodic address arithmetic tests") and then OK;
      OK := Require_Contains
        (Addresses, "Address_Relative_End_Arithmetic_Is_Bounded",
         "direct relative range arithmetic tests") and then OK;
      OK := Require_Contains
        (Addresses, "Address_Next_Multiple_End_Arithmetic_Is_Bounded",
         "direct next-multiple range arithmetic tests") and then OK;

      OK := Require_Contains
        (Control_Flow, "Branch_Can_Enter_Group_After_Guard",
         "group branch-entry tests") and then OK;
      OK := Require_Contains
        (Control_Flow, "Branch_Can_Enter_Nested_Group_After_Guards",
         "nested group branch-entry tests") and then OK;
      OK := Require_Contains
        (Control_Flow, "Branch_Into_Nested_Group_Continues_After_Inner_Group",
         "nested group linear continuation tests") and then OK;
      OK := Require_Contains
        (Control_Flow, "Branch_To_End_From_Inside_Nested_Group",
         "nested group branch-to-end tests") and then OK;
      OK := Require_Contains
        (Control_Flow, "Test_Branch_Resets_Substitution_State",
         "branch substitution-state tests") and then OK;
      OK := Require_Contains
        (Control_Flow, "Branch_Limit_Fails_Execution",
         "branch limit tests") and then OK;
      OK := Require_Contains
        (Control_Flow, "branch limit reports stable diagnostic code",
         "branch limit diagnostic-code tests") and then OK;

      OK := Require_Contains
        (Cycle_Control, "Automatic_Output_Can_Be_Disabled",
         "automatic-output suppression tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "automatic output uses selected source metadata",
         "automatic-output source metadata tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "automatic output preserves unterminated source metadata",
         "automatic-output unterminated source metadata tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Print_Command_Emits_Explicit_And_Automatic",
         "explicit print cycle tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "p output events use selected source metadata",
         "explicit print source metadata tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Line_Number_Command_Uses_Decimal_Event",
         "line-number command tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "= output events use selected source metadata",
         "line-number source metadata tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Line_Number_After_Read_Next_Uses_New_Record_Metadata",
         "line-number source metadata after n tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Quit_Command_Prints_And_Stops",
         "quit command cycle tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Quit_Terminates_With_Quit_Command_Metadata",
         "quit termination metadata tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "q output uses selected source metadata",
         "quit output source metadata tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Quit_Pending_Output_Failure_Terminates_As_Output_Failure",
         "quit pending-output failure tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "q pending output uses selected source metadata",
         "quit pending-output source metadata tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Addressed_Quit_Stops_Only_When_Selected",
         "addressed q cycle-control tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Append_Next_Record_Builds_Multiline_Pattern",
         "N cycle-control tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Append_Next_Record_At_End_Discards_Pattern",
         "N end-of-input cycle-control tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Append_Next_Record_At_End_Reports_Completed_Input",
         "N completed-input termination tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "N EOF output uses current source metadata",
         "N EOF source metadata tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Delete_Pending_Output_Failure_Terminates_As_Output_Failure",
         "d pending-output failure tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "d pending output uses selected source metadata",
         "d pending-output source metadata tests") and then OK;
      OK := Require_Contains
        (Cycle_Control,
         "Delete_First_Line_Without_Internal_LF_Behaves_Like_Delete",
         "D delete fallback cycle-control tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Delete_First_Line_Restarts_With_Remainder",
         "D restart cycle-control tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "D restart output uses remaining source metadata",
         "D restart source metadata tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Delete_First_Line_Restart_Counts_Toward_Instruction_Limit",
         "D restart limit tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "D restart instruction limit reports stable diagnostic code",
         "D restart limit diagnostic-code tests") and then OK;
      OK := Require_Contains
        (Cycle_Control,
         "D restart instruction limit reports stable diagnostic identifier",
         "D restart limit diagnostic-identifier tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "D restart instruction limit reports per-cycle limit kind",
         "D restart limit-kind tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Addressed_Delete_First_Line_Only_Restarts_When_Selected",
         "addressed D cycle-control tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Quit_Without_Output_Terminates_With_Extended_Metadata",
         "Q termination metadata tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Q pending output uses selected source metadata",
         "Q pending-output source metadata tests") and then OK;
      OK := Require_Contains
        (Cycle_Control,
         "Quit_Without_Output_Pending_Output_Failure_Terminates_As_Output_Failure",
         "Q pending-output failure tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Read_Next_Record_Prints_Current_When_Automatic",
         "n automatic-output cycle-control tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "n output uses source metadata before and after read",
         "n automatic-output source metadata tests") and then OK;
      OK := Require_Contains
        (Cycle_Control,
         "Read_Next_Record_Skips_Print_When_Automatic_Disabled",
         "n disabled automatic-output cycle-control tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Read_Next_Record_At_End_Terminates",
         "n end-of-input cycle-control tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Read_Next_Record_At_End_Reports_Completed_Input",
         "n completed-input termination tests") and then OK;
      OK := Require_Contains
        (Cycle_Control,
         "Read_Next_Record_Output_Failure_Terminates_As_Output_Failure",
         "n automatic-output failure tests") and then OK;
      OK := Require_Contains
        (Cycle_Control,
         "Read_Next_Record_Pending_Output_Failure_Terminates_As_Output_Failure",
         "n pending-output failure tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Addressed_Read_Next_Record_Only_When_Selected",
         "addressed n cycle-control tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Addressed_Append_Next_Record_Only_When_Selected",
         "addressed N cycle-control tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Range_State_Persists_Across_Read_Next_Record",
         "range state across n tests") and then OK;
      OK := Require_Contains
        (Cycle_Control, "Range_State_Persists_Across_Append_Next_Record",
         "range state across N tests") and then OK;
      OK := Require_Contains
        (Cycle_Control,
         "Range_State_Persists_Across_Delete_First_Line_Restart",
         "range state across D tests") and then OK;
      OK := Require_Contains
        (Smoke, "Empty_Script_Replays_Input",
         "smoke identity test") and then OK;

      OK := Require_Contains
        (Output_Ordering, "Immediate_Explicit_Automatic_Then_Append",
         "immediate and deferred output ordering tests") and then OK;
      OK := Require_Contains
        (Output_Ordering, "source name metadata",
         "output ordering source metadata tests") and then OK;
      OK := Require_Contains
        (Output_Ordering, "Delete_Flushes_Append_Without_Automatic",
         "delete output ordering tests") and then OK;
      OK := Require_Contains
        (Output_Ordering, "Change_Text_Precedes_Pending_Appends",
         "change output ordering tests") and then OK;
      OK := Require_Contains
        (Output_Ordering, "Quit_Prints_Current_Before_Pending_Appends",
         "quit output ordering tests") and then OK;

      OK := Require_Contains
        (Diagnostics, "Diagnostic_Make_Fills_Structured_Fields",
         "structured diagnostic value tests") and then OK;
      OK := Require_Contains
        (Diagnostics_Spec, "Span_Byte_Length",
         "source span byte length contract") and then OK;
      OK := Require_Contains
        (Lexer_Test_Access, "Assert_Position_At_Multiline_Bytes",
         "direct source position multiline helper tests") and then OK;
      OK := Require_Contains
        (Diagnostics, "Source_Position_Tracks_Multiline_Byte_Columns",
         "source position multiline byte-column tests") and then OK;
      OK := Require_Contains
        (Diagnostics, "Source_Span_Length_Is_Half_Open",
         "source span half-open length tests") and then OK;
      OK := Require_Contains
        (Diagnostics, "Source_Position_Sentinel_Clamps_To_End",
         "source position sentinel clamp tests") and then OK;
      OK := Require_Contains
        (Diagnostics, "Unknown_Command_Diagnostic_Has_Source_Span",
         "diagnostic source span tests") and then OK;
      OK := Require_Contains
        (Diagnostics, "Comment_Address_Diagnostic_Has_Command_Span",
         "comment address diagnostic tests") and then OK;
      OK := Require_Contains
        (Diagnostics, "Comment_Negation_Diagnostic_Has_Command_Span",
         "comment negation diagnostic tests") and then OK;
      OK := Require_Contains
        (Diagnostics, "Label_Negation_Diagnostic_Has_Command_Span",
         "label negation diagnostic tests") and then OK;
      OK := Require_Contains
        (Diagnostics, "Group_End_Negation_Diagnostic_Has_Command_Span",
         "group end negation diagnostic tests") and then OK;
      OK := Require_Contains
        (Diagnostics, "Semicolon_After_Negation_Diagnostic_Has_Separator_Span",
         "negation separator diagnostic tests") and then OK;
      OK := Require_Contains
        (Diagnostics, "Newline_After_Negation_Diagnostic_Has_Separator_Span",
         "negation newline diagnostic tests") and then OK;
      OK := Require_Contains
        (Diagnostics, "Compilation_Diagnostics_Are_Sorted_By_Source",
         "diagnostic ordering tests") and then OK;
      OK := Require_Contains
        (Diagnostics, "Ordinary_Replacement_Escape_Is_Literal",
         "invalid replacement span tests") and then OK;
      OK := Require_Contains
        (Diagnostics,
         "Invalid_Replacement_Capture_Diagnostic_Has_Reference_Span",
         "invalid replacement capture span tests") and then OK;
      OK := Require_Contains
        (Diagnostics, "Invalid_Replacement_Name_Diagnostic_Has_Stable_Detail",
         "invalid replacement name detail tests") and then OK;
      OK := Require_Contains
        (Diagnostics,
         "Invalid_Replacement_Malformed_Name_Escape_Has_Stable_Detail",
         "invalid replacement malformed name escape tests") and then OK;
      OK := Require_Contains
        (Diagnostics,
         "Invalid_Replacement_Unknown_Named_Capture_Has_Stable_Detail",
         "invalid replacement unknown named capture tests") and then OK;
      OK := Require_Contains
        (Diagnostics,
         "Invalid_Replacement_Empty_Named_Capture_Has_Stable_Detail",
         "invalid replacement empty named capture tests") and then OK;
      OK := Require_Contains
        (Diagnostics,
         "Invalid_Replacement_Case_Conversion_Has_Stable_Detail",
         "invalid replacement case conversion detail tests") and then OK;
      OK := Require_Contains
        (Diagnostics, "Regexp_Address_Error_Maps_To_Regexp_Diagnostic",
         "regexp address diagnostic mapping tests") and then OK;
      OK := Require_Contains
        (Diagnostics,
         "Substitution_Expression_Error_Maps_To_Regexp_Diagnostic",
         "substitution regexp diagnostic mapping tests") and then OK;
      OK := Require_Contains
        (Diagnostics, "Duplicate_Named_Capture_Maps_To_Regexp_Diagnostic",
         "named capture regexp diagnostic mapping tests") and then OK;
      OK := Require_Contains
        (Diagnostics, "Regexp_Pattern_Too_Long_Maps_To_Limit_Diagnostic",
         "regexp pattern too long limit diagnostic tests") and then OK;
      OK := Require_Contains
        (Diagnostics, "Regexp_Too_Many_Captures_Maps_To_Limit_Diagnostic",
         "regexp too many captures limit diagnostic tests") and then OK;

      OK := Require_Contains
        (Pattern_Spaces, "Initial_Hold_Space_Is_Empty",
         "hold-space initialization tests") and then OK;
      OK := Require_Contains
        (Pattern_Spaces, "Regexp_Dot_Can_Match_Internal_LF",
         "multiline pattern-space regexp tests") and then OK;
      OK := Require_Contains
        (Pattern_Spaces, "First_Line_Print_Records_Structured_Event",
         "P structured event tests") and then OK;
      OK := Require_Contains
        (Pattern_Spaces, "P after N uses appended source metadata",
         "P after N source metadata tests") and then OK;

      OK := Require_Contains
        (Substitution, "Substitution_Global_And_Print_Flag",
         "substitution tests") and then OK;
      OK := Require_Contains
        (Substitution, "substitution p uses selected source metadata",
         "substitution print source metadata tests") and then OK;
      OK := Require_Contains
        (Substitution, "Substitution_Print_Flag_After_Read_Next_Uses_New_Metadata",
         "substitution print source metadata after n tests") and then OK;
      OK := Require_Contains
        (Substitution, "Substitution_Print_Flag_After_Append_Next_Uses_Metadata",
         "substitution print source metadata after N tests") and then OK;
      OK := Require_Contains
        (Substitution, "Substitution_Escaped_Ampersand_Is_Literal",
         "substitution escaped ampersand tests") and then OK;
      OK := Require_Contains
        (Substitution,
         "Substitution_Escaped_Delimiter_In_Expression_And_Replacement",
         "substitution escaped delimiter tests") and then OK;
      OK := Require_Contains
        (Substitution, "Substitution_Numbered_Captures_Are_Expanded",
         "substitution numbered capture tests") and then OK;
      OK := Require_Contains
        (Substitution, "Substitution_Case_Conversion_Upper_Span",
         "substitution uppercase conversion tests") and then OK;
      OK := Require_Contains
        (Substitution, "Substitution_Case_Conversion_Single_Characters",
         "substitution single-character case conversion tests") and then OK;
      OK := Require_Contains
        (Substitution, "Substitution_Zero_Length_Numbered_Plus_Global",
         "zero-length substitution tests") and then OK;
      OK := Require_Contains
        (Substitution, "Substitution_Regexp_Step_Limit_Fails",
         "substitution regexp execution limit tests") and then OK;
      OK := Require_Contains
        (Substitution, "regexp step limit reports stable diagnostic code",
         "substitution regexp limit diagnostic-code tests") and then OK;
      OK := Require_Contains
        (Substitution, "regexp step limit reports stable diagnostic identifier",
         "substitution regexp limit diagnostic-identifier tests") and then OK;
      OK := Require_Contains
        (Substitution, "regexp step limit reports regexp execution limit kind",
         "substitution regexp limit-kind tests") and then OK;
      OK := Require_Contains
        (Substitution, "Substitution_Numbered_No_Selected_Match_Does_Not_Enable_T",
         "substitution selected occurrence state tests") and then OK;
      OK := Require_Contains
        (Substitution, "Substitution_Write_Flag_Writes_After_Success",
         "substitution resource write success tests") and then OK;
      OK := Require_Contains
        (Substitution,
         "Substitution_Write_Flag_After_Append_Next_Writes_Multiline_Result",
         "substitution resource write after N tests") and then OK;
      OK := Require_Contains
        (Substitution,
         "Substitution_Write_Flag_After_Read_Next_Writes_New_Record",
         "substitution resource write after n tests") and then OK;
      OK := Require_Contains
        (Substitution,
         "Substitution_Write_Flag_After_D_Restart_Writes_Remaining_Result",
         "substitution resource write after D restart tests") and then OK;
      OK := Require_Contains
        (Substitution, "Substitution_Write_Flag_Missing_Provider_Fails",
         "substitution resource flag tests") and then OK;
      OK := Require_Contains
        (Substitution, "Assert_Substitution_Write_Missing_Provider",
         "substitution missing-provider diagnostic helper tests") and then OK;
      OK := Require_Contains
        (Substitution, "Resource_Provider_Missing",
         "substitution missing-provider diagnostic-code tests") and then OK;
      OK := Require_Contains
        (Substitution, "Label & "" diagnostic identifier""",
         "substitution missing-provider diagnostic-identifier tests") and then OK;
      OK := Require_Contains
        (Substitution, "resource command selected without provider",
         "substitution missing-provider diagnostic-detail tests") and then OK;
      OK := Require_Contains
        (Substitution, "Substitution_Write_Flag_Preflight_Fails_Before_No_Match",
         "substitution resource preflight no-match tests") and then OK;
      OK := Require_Contains
        (Substitution,
         "Substitution_Write_Flag_Default_Allows_No_Match_Without_Provider",
         "substitution resource default no-match tests") and then OK;
      OK := Require_Contains
        (Substitution,
         "Substitution_Write_Flag_Preflight_Fails_Before_Unselected_Address",
         "substitution resource preflight unselected-address tests")
        and then OK;
      OK := Require_Contains
        (Substitution, "Substitution_Write_Flag_Default_Allows_Unselected_Address",
         "substitution resource default unselected-address tests") and then OK;
      OK := Require_Contains
        (Substitution, "Substitution_Write_Flag_Unknown_Status_Fails",
         "substitution resource unknown-status tests") and then OK;
      OK := Require_Contains
        (Substitution, "substitution w provider failure reports stable diagnostic code",
         "substitution resource provider-failure diagnostic-code tests")
        and then OK;
      OK := Require_Contains
        (Substitution, "Substitution_Write_Flag_Access_Denied_Status_Fails",
         "substitution resource access-denied tests") and then OK;
      OK := Require_Contains
        (Substitution, "Substitution_Write_Flag_Exception_Becomes_Resource_Failure",
         "substitution resource exception tests") and then OK;
      OK := Require_Contains
        (Substitution, "substitution w exception reports stable diagnostic code",
         "substitution resource callback exception diagnostic-code tests")
        and then OK;
      OK := Require_Contains
        (Text_Commands, "Append_Text_Flushes_Before_N_Read",
         "append text ordering tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Insert_Text_Records_Structured_Event",
         "insert text structured event tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Regexp_Address_Selects_Insert_Text",
         "regexp-addressed insert text tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Negated_Numeric_Address_Selects_Insert_Text",
         "negated addressed insert text tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Insert_Text_Sink_Rejection_Fails",
         "insert text sink failure tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "insert rejection reports stable diagnostic identifier",
         "insert text sink failure diagnostic-identifier tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "insert rejection reports failing instruction index",
         "insert text sink failure instruction-index tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Insert_Text_After_Read_Next_Uses_New_Record_Metadata",
         "insert text source metadata after n tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Insert_Text_After_Append_Next_Uses_Appended_Metadata",
         "insert text source metadata after N tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "source name metadata",
         "text command structured event source metadata tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Append_Text_Records_Deferred_Structured_Event",
         "append text structured event tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Regexp_Address_Selects_Append_Text",
         "regexp-addressed append text tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Negated_Regexp_Address_Selects_Append_Text",
         "negated addressed append text tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Append_Text_Normal_Fallthrough_Sink_Rejection_Fails",
         "append text normal-fallthrough sink failure tests") and then OK;
      OK := Require_Contains
        (Text_Commands,
         "append normal fallthrough rejection reports stable diagnostic code",
         "append text sink failure diagnostic-code tests") and then OK;
      OK := Require_Contains
        (Text_Commands,
         "append normal fallthrough rejection reports failing instruction index",
         "append text sink failure instruction-index tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Append_Text_After_Read_Next_Uses_New_Record_Metadata",
         "append text source metadata after n tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Append_Text_After_Append_Next_Uses_Appended_Metadata",
         "append text source metadata after N tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Change_Text_Records_Structured_Event",
         "change text structured event tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Change_Text_After_Append_Next_Uses_Appended_Metadata",
         "change text source metadata after N tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Change_Text_After_Read_Next_Uses_New_Record_Metadata",
         "change text source metadata after n tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Regexp_Address_Selects_Change_Text",
         "regexp-addressed change text tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Negated_Numeric_Address_Selects_Change_Text",
         "negated addressed change text tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Change_Text_Sink_Rejection_Fails",
         "change text sink failure tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "change rejection reports stable diagnostic identifier",
         "change text sink failure diagnostic-identifier tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "change rejection reports failing instruction index",
         "change text sink failure instruction-index tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Change_Text_Regexp_Range_Emits_Once_When_Range_Ends",
         "regexp-ranged change text tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Change_Text_Range_Sink_Rejection_Fails_When_Range_Ends",
         "range change text sink failure tests") and then OK;
      OK := Require_Contains
        (Text_Commands,
         "range change rejection reports stable diagnostic identifier",
         "range change text sink failure diagnostic-identifier tests")
        and then OK;
      OK := Require_Contains
        (Text_Commands, "range change rejection reports failing instruction index",
         "range change text sink failure instruction-index tests") and then OK;
      OK := Require_Contains
        (Text_Commands, "Change_Text_Range_Sink_Rejection_Fails_At_End_Of_Input",
         "active range change text sink failure tests") and then OK;
      OK := Require_Contains
        (Text_Commands,
         "active range change rejection reports stable diagnostic identifier",
         "active range change text sink failure diagnostic-identifier tests")
        and then OK;
      OK := Require_Contains
        (Text_Commands,
         "active range change rejection reports failing instruction index",
         "active range change text sink failure instruction-index tests")
        and then OK;
      OK := Require_Contains
        (List_Command, "List_Pattern_Escapes_Visible_Bytes",
         "byte list pattern tests") and then OK;
      OK := Require_Contains
        (List_Command, "UTF8_List_Pattern_Escapes_Invalid_Bytes",
         "UTF-8 list pattern tests") and then OK;
      OK := Require_Contains
        (List_Command, "List_Pattern_Records_Structured_Event",
         "list pattern structured event tests") and then OK;
      OK := Require_Contains
        (List_Command, "List_Pattern_After_Append_Next_Uses_Appended_Metadata",
         "list pattern source metadata after N tests") and then OK;
      OK := Require_Contains
        (List_Command, "List_Pattern_After_Read_Next_Uses_New_Record_Metadata",
         "list pattern source metadata after n tests") and then OK;
      OK := Require_Contains
        (List_Command, "Regexp_Address_Selects_List_Pattern",
         "regexp-addressed list pattern tests") and then OK;
      OK := Require_Contains
        (List_Command, "Regexp_Range_Selects_List_Pattern",
         "regexp-ranged list pattern tests") and then OK;
      OK := Require_Contains
        (List_Command, "Negated_Numeric_Address_Selects_List_Pattern",
         "negated addressed list pattern tests") and then OK;
      OK := Require_Contains
        (List_Command, "List_Pattern_Output_Limit_Fails_Before_Emission",
         "list pattern output limit tests") and then OK;
      OK := Require_Contains
        (List_Command, "List_Pattern_Sink_Rejection_Fails",
         "list pattern sink failure tests") and then OK;
      OK := Require_Contains
        (List_Command, "list-pattern rejection reports stable diagnostic identifier",
         "list pattern sink failure diagnostic-identifier tests") and then OK;
      OK := Require_Contains
        (List_Command, "list-pattern rejection reports failing instruction index",
         "list pattern sink failure instruction-index tests") and then OK;
      OK := Require_Contains
        (List_Command, "list-pattern output limit reports stable diagnostic code",
         "list pattern output limit diagnostic-code tests") and then OK;
      OK := Require_Contains
        (List_Command,
         "list-pattern output limit reports stable diagnostic identifier",
         "list pattern output limit diagnostic-identifier tests") and then OK;
      OK := Require_Contains
        (List_Command, "Numeric_Address_Selects_List_Pattern",
         "addressed list pattern tests") and then OK;
      OK := Require_Contains
        (Transliteration, "Transliteration_Maps_Bytes",
         "byte transliteration tests") and then OK;
      OK := Require_Contains
        (Transliteration, "UTF8_Transliteration_Maps_Scalar_To_Longer_Text",
         "UTF-8 transliteration expansion tests") and then OK;
      OK := Require_Contains
        (Transliteration, "Cancellation_During_UTF8_Transliteration",
         "UTF-8 transliteration cancellation tests") and then OK;
      OK := Require_Contains
        (Transliteration, "Transliteration_Duplicate_Source_Fails_Compile",
         "transliteration duplicate source tests") and then OK;
      OK := Require_Contains
        (Resources, "Resource_Read_Exception_Becomes_Resource_Failure",
         "resource fault injection tests") and then OK;
      OK := Require_Contains
        (Resources, "resource read exception reports stable diagnostic code",
         "resource read callback exception diagnostic-code tests") and then OK;
      OK := Require_Contains
        (Resources, "resource write exception reports stable diagnostic code",
         "resource write callback exception diagnostic-code tests") and then OK;
      OK := Require_Contains
        (Resources, "Resource_Read_Failure_Records_No_Resource_Event",
         "resource read failure event tests") and then OK;
      OK := Require_Contains
        (Resources, "resource read provider failure",
         "resource read provider failure diagnostic tests") and then OK;
      OK := Require_Contains
        (Resources, "Label & "" diagnostic code""",
         "shared resource diagnostic-code tests") and then OK;
      OK := Require_Contains
        (Resources, "Label & "" diagnostic identifier""",
         "shared resource diagnostic-identifier tests") and then OK;
      OK := Require_Contains
        (Resources,
         "Multi_Record_Resource_Read_Failure_Preserves_Accepted_Output",
         "multi-record resource read failure tests") and then OK;
      OK := Require_Contains
        (Resources, "Resource_Read_Unknown_Status_Maps_To_Read_Failure",
         "resource unknown-read status mapping tests") and then OK;
      OK := Require_Contains
        (Resources, "Resource_Read_Access_Denied_Status_Maps_To_Read_Failure",
         "resource access-denied-read status mapping tests") and then OK;
      OK := Require_Contains
        (Resources, "Resource_Write_Unknown_Status_Maps_To_Write_Failure",
         "resource unknown-write status mapping tests") and then OK;
      OK := Require_Contains
        (Resources, "Resource_Write_Records_Selected_Pattern",
         "resource write selected-pattern tests") and then OK;
      OK := Require_Contains
        (Resources,
         "Resource_Write_After_Append_Next_Records_Multiline_Pattern",
         "resource write metadata after N tests") and then OK;
      OK := Require_Contains
        (Resources, "Resource_Write_After_D_Restart_Records_Remaining_Pattern",
         "resource write metadata after D restart tests") and then OK;
      OK := Require_Contains
        (Resources, "missing provider diagnostic code is stable",
         "missing resource provider diagnostic-code tests") and then OK;
      OK := Require_Contains
        (Resources,
         "Multi_Record_Resource_Write_Failure_Preserves_Accepted_Output",
         "multi-record resource write failure tests") and then OK;
      OK := Require_Contains
        (Resources,
         "Multiline_Resource_Write_Failure_Preserves_Atomic_Output",
         "multiline resource write failure tests") and then OK;
      OK := Require_Contains
        (Resources, "resource write provider failure",
         "resource write provider failure diagnostic tests") and then OK;
      OK := Require_Contains
        (Resources, "Resource_Write_Access_Denied_Status_Maps_To_Write_Failure",
         "resource access-denied-write status mapping tests") and then OK;
      OK := Require_Contains
        (Resources, "Resource_Read_Records_Structured_Event",
         "resource read structured event tests") and then OK;
      OK := Require_Contains
        (Resources, "Resource_Read_Output_Uses_Selected_Source_Metadata",
         "resource output selected source metadata tests") and then OK;
      OK := Require_Contains
        (Resources, "Multiple_Resource_Reads_Preserve_Output_Event_Order",
         "multi-command resource output ordering tests") and then OK;
      OK := Require_Contains
        (Resources,
         "Mixed_Resource_Read_Write_Provider_Calls_Preserve_Script_Order",
         "mixed resource provider call-order tests") and then OK;
      OK := Require_Contains
        (Resources,
         "Extended_Mixed_Resource_Provider_Calls_Preserve_Script_Order",
         "extended mixed resource provider call-order tests") and then OK;
      OK := Require_Contains
        (Resources,
         "Mixed_Resource_Write_Failure_Reports_Diagnostic_After_Prior_Calls",
         "mixed resource write failure diagnostic tests") and then OK;
      OK := Require_Contains
        (Resources, "diagnostic identifier",
         "resource runtime diagnostic identifier tests") and then OK;
      OK := Require_Contains
        (Resources,
         "Mixed_Resource_Read_Failure_Reports_Diagnostic_After_Prior_Calls",
         "mixed resource read failure diagnostic tests") and then OK;
      OK := Require_Contains
        (Resources, "Resource_Read_After_N_Preserves_Event_Order",
         "resource output ordering after n tests") and then OK;
      OK := Require_Contains
        (Resources, "Resource_Read_After_Append_Next_Preserves_Event_Order",
         "resource output ordering after N tests") and then OK;
      OK := Require_Contains
        (Resources,
         "Resource_Read_After_D_Restart_Uses_Remaining_Line_Metadata",
         "resource output metadata after D restart tests") and then OK;
      OK := Require_Contains
        (Resources, "Range_Resource_Read_Preserves_Per_Record_Event_Order",
         "range resource output ordering tests") and then OK;
      OK := Require_Contains
        (Resources, "Range_Change_Skips_Following_Selected_Resource_Read",
         "range change resource skip tests") and then OK;
      OK := Require_Contains
        (Resources, "Range_Change_Then_Resource_Read_Preserves_Event_Order",
         "range change then resource output ordering tests") and then OK;
      OK := Require_Contains
        (Resources, "Range_Resource_Read_Failure_Preserves_Selected_Output",
         "range resource read failure boundary tests") and then OK;
      OK := Require_Contains
        (Resources, "Range_Resource_Write_Failure_Preserves_Selected_Output",
         "range resource write failure boundary tests") and then OK;
      OK := Require_Contains
        (Resources, "Range_Resource_Read_Exception_Preserves_Selected_Output",
         "range resource read callback exception tests") and then OK;
      OK := Require_Contains
        (Resources, "Range_Resource_Write_Exception_Preserves_Selected_Output",
         "range resource write callback exception tests") and then OK;
      OK := Require_Contains
        (Resources,
         "Resource_Read_Output_Sink_Rejection_Preserves_Source_Metadata",
         "resource output sink rejection source metadata tests") and then OK;
      OK := Require_Contains
        (Resources,
         "Resource_Read_Output_Sink_Rejection_Uses_Second_Source_Metadata",
         "multi-source resource output sink rejection tests") and then OK;
      OK := Require_Contains
        (Resources,
         "Resource_Read_Output_Rejection_After_Accepted_Deferred_Event",
         "resource output rejection after accepted deferred event tests")
        and then OK;
      OK := Require_Contains
        (Resources,
         "Resource_Read_Output_Limit_Fails_After_Automatic_Output",
         "resource output limit tests") and then OK;
      OK := Require_Contains
        (Resources,
         "Resource_Read_Output_Limit_Fails_After_Accepted_Deferred_Event",
         "resource output limit after accepted deferred event tests")
        and then OK;
      OK := Require_Contains
        (Resources,
         "Resource_Read_Output_Cancellation_Preserves_Automatic_Output",
         "resource output cancellation tests") and then OK;
      OK := Require_Contains
        (Resources, "resource output cancellation reports stable diagnostic code",
         "resource output cancellation diagnostic-code tests") and then OK;
      OK := Require_Contains
        (Resources,
         "Resource_Read_Output_Cancellation_After_Accepted_Deferred_Event",
         "resource output cancellation after accepted deferred event tests")
        and then OK;
      OK := Require_Contains
        (Resources,
         "resource deferred cancellation reports stable diagnostic identifier",
         "resource deferred cancellation diagnostic-identifier tests")
        and then OK;
      OK := Require_Contains
        (Resources, "Repeated_R_Uses_Provider_Cursor_For_Same_Resource",
         "repeated R same-resource cursor tests") and then OK;
      OK := Require_Contains
        (Resources, "Repeated_R_Uses_Independent_Named_Resource_Cursors",
         "repeated R named-resource cursor tests") and then OK;
      OK := Require_Contains
        (Resources, "Extended_R_Empty_Successful_Record_Is_Emitted",
         "extended R empty-success record tests") and then OK;
      OK := Require_Contains
        (Resources, "Extended_R_Failure_After_Previous_Record_Preserves_Output",
         "extended R later-failure accepted-output tests") and then OK;
      OK := Require_Contains
        (Resources, "Extended_R_Missing_Provider_Terminates_As_Resource_Failure",
         "extended R missing-provider termination tests") and then OK;
      OK := Require_Contains
        (Resources, "extended R missing provider",
         "extended R missing-provider diagnostic tests") and then OK;
      OK := Require_Contains
        (Resources, "Assert_Missing_Resource_Provider",
         "missing resource provider diagnostic helper tests") and then OK;
      OK := Require_Contains
        (Resources, "Extended_W_Provider_Failure_Terminates_As_Resource_Failure",
         "extended W provider-failure termination tests") and then OK;
      OK := Require_Contains
        (Resources, "extended W provider failure",
         "extended W provider-failure diagnostic tests") and then OK;
      OK := Require_Contains
        (Resources, "Label & "" diagnostic code""",
         "shared resource diagnostic-code tests") and then OK;
      OK := Require_Contains
        (Resources, "Resource_Preflight_Fails_Before_Unselected_Command",
         "resource preflight tests") and then OK;
      OK := Require_Contains
        (Resources, "Resource_Preflight_Fails_Before_Unselected_Range",
         "resource preflight unselected range tests") and then OK;
      OK := Require_Contains
        (Resources, "Fail_When_Executed_Allows_Unselected_Range_Without_Provider",
         "resource default preflight range tests") and then OK;
      OK := Require_Contains
        (Resources, "Resource_Preflight_Fails_Before_Selected_Range",
         "resource preflight selected range tests") and then OK;
      OK := Require_Contains
        (IO_Suite, "Cancellation_Before_Next_Instruction_Stops_Side_Effects",
         "cancellation tests") and then OK;
      OK := Require_Contains
        (IO_Suite, "cycle limit reports stable diagnostic code",
         "cycle limit diagnostic-code tests") and then OK;
      OK := Require_Contains
        (IO_Suite, "instructions-per-cycle limit reports stable diagnostic code",
         "instructions-per-cycle limit diagnostic-code tests") and then OK;
      OK := Require_Contains
        (IO_Suite, "cancellation diagnostic code is stable",
         "cancellation runtime diagnostic-code tests") and then OK;
      OK := Require_Contains
        (IO_Suite, "Cancellation_Before_Pending_Flush_Preserves_Accepted_Output",
         "cycle-boundary cancellation tests") and then OK;
      OK := Require_Contains
        (IO_Suite, "pending flush cancellation reports stable diagnostic code",
         "pending flush cancellation diagnostic-code tests") and then OK;
      OK := Require_Contains
        (IO_Suite, "Cancellation_After_First_Record_Stops_Before_Next_Input",
         "multi-record cancellation tests") and then OK;
      OK := Require_Contains
        (IO_Suite, "multi-record cancellation reports stable diagnostic code",
         "multi-record cancellation diagnostic-code tests") and then OK;
      OK := Require_Contains
        (IO_Suite, "Stream_Source_Preserves_Empty_Records",
         "stream source tests") and then OK;
      OK := Require_Contains
        (IO_Suite, "Sink_Rejection_Becomes_Output_Failure",
         "sink failure tests") and then OK;
      OK := Require_Contains
        (IO_Suite, "Sink_Rejection_Suppresses_Deferred_Pending_Output",
         "cycle-boundary sink failure tests") and then OK;
      OK := Require_Contains
        (IO_Suite,
         "Sink_Rejection_After_Two_Records_Preserves_Accepted_Statistics",
         "multi-record sink failure tests") and then OK;

      return OK;
   end Run_Test_Inventory_Check;

   function Run_Package_Preflight return Boolean is
      Root          : constant String := Tests_Crate_Dir & "/..";
      Root_Manifest : constant String := Root & "/alire.toml";
      Test_Manifest : constant String := Root & "/tests/alire.toml";
      OK            : Boolean := True;
   begin
      OK := Nonempty_File (Root_Manifest) and then OK;
      OK := Nonempty_File (Root & "/alire.release.toml") and then OK;
      OK := Nonempty_File (Test_Manifest) and then OK;
      OK := Nonempty_File (Root & "/LICENSE") and then OK;
      OK := Nonempty_File (Root & "/CHANGELOG.md") and then OK;
      OK := Nonempty_File (Root & "/CONTRIBUTING.md") and then OK;
      OK := Nonempty_File (Root & "/README.md") and then OK;
      OK := Nonempty_File (Root & "/docs/release-notes.md") and then OK;
      OK := Nonempty_File (Root & "/docs/accepted-findings.md") and then OK;

      OK := Require_Contains
        (Root_Manifest, "name = ""sedlib""", "root crate name") and then OK;
      OK := Require_Contains
        (Root_Manifest, "licenses = ""MIT""", "root license") and then OK;
      OK := Require_Contains
        (Root_Manifest, "regexp = ""*""", "regexp dependency") and then OK;
      OK := Require_Contains
        (Root_Manifest, "regexp = { path='../regexp' }", "regexp workspace pin")
        and then OK;
      OK := Require_Contains
        (Root_Manifest, "command = [""alr"", ""--chdir"", ""tests"", ""run""]",
         "root test action") and then OK;
      OK := Require_Contains
        (Root & "/alire.release.toml",
         "name = ""sedlib""",
         "release crate name") and then OK;
      OK := Require_Contains
        (Root & "/alire.release.toml",
         "regexp = ""*""",
         "release regexp dependency") and then OK;

      OK := Require_Contains
        (Test_Manifest, "name = ""tests""", "tests crate name") and then OK;
      OK := Require_Contains
        (Test_Manifest, "executables = [""sedlib_tests"", ""sedlib_tool""]",
         "tests executables") and then OK;
      OK := Require_Contains
        (Test_Manifest, "sedlib = { path='..' }", "sedlib workspace pin")
        and then OK;
      OK := Require_Contains
        (Test_Manifest, "aunit = ""^26.0.0""", "AUnit dependency")
        and then OK;
      OK := Require_Contains
        (Test_Manifest, "project_tools = { path='../../project_tools' }",
         "project_tools workspace pin") and then OK;

      return OK
        and then Run_Docs_Check
        and then Run_Documentation_Coverage_Check
        and then Run_Diagnostic_Code_Inventory_Check
        and then Run_Release_Metadata_Check
        and then Run_Release_Notes_Check
        and then Run_Example_Inventory_Check
        and then Run_Test_Inventory_Check
        and then Run_Forbidden_Tooling_Check;
   end Run_Package_Preflight;

   function Run_Release_Profile_Build return Boolean is
      Root : constant String := Tests_Crate_Dir & "/..";
      Args : constant GNAT.OS_Lib.Argument_List :=
        [new String'("build"), new String'("--release")];
   begin
      return Run_Alr ("root release-profile build", Root, Args)
        and then Run_Alr
          ("tests release-profile build", Tests_Crate_Dir, Args);
   end Run_Release_Profile_Build;

   function Run_GNATdoc_Generation return Boolean is
      Root    : constant String := Tests_Crate_Dir & "/..";
      Out_Dir : constant String :=
        Project_Tools.Files.Temp_Dir & "/sedlib-release-check-gnatdoc";
      Args    : constant GNAT.OS_Lib.Argument_List :=
        [new String'("exec"),
         new String'("--"),
         new String'("gnatdoc"),
         new String'("-P"),
         new String'("sedlib.gpr"),
         new String'("-O"),
         new String'(Out_Dir),
         new String'("--generate"),
         new String'("public")];
   begin
      Project_Tools.Files.Delete_Tree (Out_Dir);
      return Run_Alr ("GNATdoc generation", Root, Args)
        and then Project_Tools.Files.File_Exists (Out_Dir & "/index.html");
   end Run_GNATdoc_Generation;

   function Run_Staged_Archive_Check return Boolean is
      Root          : constant String := Tests_Crate_Dir & "/..";
      Version       : constant String :=
        Manifest_Value (Root & "/alire.toml", "version");
      Stage_Name    : constant String := "sedlib-" & Version;
      Scratch       : constant String :=
        Project_Tools.Files.Temp_Dir & "/sedlib-release-check";
      Stage_Dir     : constant String := Scratch & "/" & Stage_Name;
      Extract_Dir   : constant String := Scratch & "/extract";
      Extracted_Dir : constant String := Extract_Dir & "/" & Stage_Name;
      Archive_Path  : constant String := Scratch & "/" & Stage_Name & ".7z";
      Hash_Path     : constant String := Archive_Path & ".sha256";
      Skip_Entries  : constant Project_Tools.Files.Name_List :=
        [To_Unbounded_String (".git"),
         To_Unbounded_String ("alire"),
         To_Unbounded_String ("obj"),
         To_Unbounded_String ("lib"),
         To_Unbounded_String ("bin")];
      Skip_Files    : constant Project_Tools.Files.Name_List :=
        [To_Unbounded_String ("alire.publish.toml"),
         To_Unbounded_String ("alire.build.toml")];
      Builder       : constant String := Require_Builder;
      Seven_Zip     : constant String :=
        Project_Tools.Processes.Locate_Command ("7z");
      SHA256        : constant String :=
        Project_Tools.Processes.Locate_Command ("sha256sum");
      Build_Root    : constant GNAT.OS_Lib.Argument_List :=
        [new String'("-P"), new String'("sedlib.gpr")];
      Build_Tests   : constant GNAT.OS_Lib.Argument_List :=
        [new String'("-P"), new String'("tests/tests.gpr")];
      Test_Args     : GNAT.OS_Lib.Argument_List (1 .. 0);
      Add_Args      : constant GNAT.OS_Lib.Argument_List :=
        [new String'("a"),
         new String'("-t7z"),
         new String'(Archive_Path),
         new String'(Stage_Name)];
      Test_Archive  : constant GNAT.OS_Lib.Argument_List :=
        [new String'("t"), new String'(Archive_Path)];
      Extract_Args  : constant GNAT.OS_Lib.Argument_List :=
        [new String'("x"),
         new String'(Archive_Path),
         new String'("-o" & Extract_Dir),
         new String'("-y")];
      Hash_Args     : constant GNAT.OS_Lib.Argument_List :=
        [new String'(Archive_Path)];
      Hash_Output   : Unbounded_String;
      Hash_Status   : Integer;
      OK            : Boolean := True;
   begin
      if Builder = "" then
         return False;
      elsif Seven_Zip = "" then
         Ada.Text_IO.Put_Line ("sedlib_tool: 7z command not found");
         return False;
      elsif SHA256 = "" then
         Ada.Text_IO.Put_Line ("sedlib_tool: sha256sum command not found");
         return False;
      end if;

      Project_Tools.Files.Delete_Tree (Scratch);
      Ada.Directories.Create_Path (Scratch);
      Project_Tools.Files.Copy_Release_Source_Tree
        (Root, Stage_Dir, Skip_Entries, Skip_Files);
      Project_Tools.Alire_Manifests.Copy_Release_Manifest
        (Root & "/alire.release.toml", Stage_Dir & "/alire.toml");
      Delete_Release_Build_Artifacts (Stage_Dir);

      if not Project_Tools.Files.File_Exists (Stage_Dir & "/alire.toml")
        or else not Project_Tools.Files.File_Exists (Stage_Dir & "/sedlib.gpr")
        or else not Project_Tools.Files.File_Exists
          (Stage_Dir & "/tests/tests.gpr")
      then
         Ada.Text_IO.Put_Line
           ("sedlib_tool: staged release source is missing required files");
         return False;
      end if;

      OK := Run_Release_Archive_Content_Check
        (Stage_Dir, "staged release source");
      OK := OK and then Run_Program
        ("staged root rebuild", Stage_Dir, Builder, Build_Root);
      OK := OK and then Run_Program
        ("staged tests rebuild", Stage_Dir, Builder, Build_Tests);
      OK := OK and then Run_Program
        ("staged tests", Stage_Dir, Stage_Dir & "/tests/bin/sedlib_tests",
         Test_Args);
      if OK then
         Delete_Release_Build_Artifacts (Stage_Dir);
         OK := Run_Release_Archive_Content_Check
           (Stage_Dir, "staged release source before archive");
      end if;

      OK := OK and then Run_Program
        ("release archive create", Scratch, Seven_Zip, Add_Args);
      OK := OK and then Run_Program
        ("release archive validate", Scratch, Seven_Zip, Test_Archive);
      OK := OK and then Run_Program
        ("release archive extract", Scratch, Seven_Zip, Extract_Args);
      OK := OK and then Project_Tools.Files.File_Exists
        (Extracted_Dir & "/alire.toml");
      OK := OK and then Run_Release_Archive_Content_Check
        (Extracted_Dir, "extracted release source");
      OK := OK and then Run_Program
        ("extracted root rebuild", Extracted_Dir, Builder, Build_Root);
      OK := OK and then Run_Program
        ("extracted tests rebuild", Extracted_Dir, Builder, Build_Tests);
      OK := OK and then Run_Program
        ("extracted tests", Extracted_Dir,
         Extracted_Dir & "/tests/bin/sedlib_tests", Test_Args);

      if OK and then not Project_Tools.Files.File_Exists (Archive_Path) then
         Ada.Text_IO.Put_Line
           ("sedlib_tool: release archive was not created");
         OK := False;
      end if;

      if OK then
         Hash_Status :=
           Project_Tools.Processes.Run_Status
             (Label   => "release archive hash",
              Dir     => Scratch,
              Program => SHA256,
              Args    => Hash_Args,
              Output  => Hash_Output);
         OK := Hash_Status = 0;
      end if;

      if OK then
         Project_Tools.Files.Write_Text_File
           (Hash_Path, To_String (Hash_Output));
         OK := Project_Tools.Files.File_Exists (Hash_Path);
      end if;

      return OK;
   end Run_Staged_Archive_Check;

   function Run_Clean return Boolean is
      Root : constant String := Tests_Crate_Dir & "/..";
   begin
      Delete_Local_Build_Artifacts (Root);
      return True;
   end Run_Clean;

   function Run_Check return Boolean is
   begin
      return
        Run_Root_Build
        and then Run_Test_Build
        and then Run_Format_Check
        and then Run_Docs_Check
        and then Run_Documentation_Coverage_Check
        and then Run_Diagnostic_Code_Inventory_Check
        and then Run_Release_Metadata_Check
        and then Run_Example_Inventory_Check
        and then Run_Test_Inventory_Check
        and then Run_Static_Analysis_Check
        and then Run_Forbidden_Tooling_Check
        and then Run_Package_Preflight
        and then Run_Built_Test_Suite
        and then Run_Examples_Gate;
   end Run_Check;

   function Run_Coverage_Check return Boolean;
   function Run_Prove_Check return Boolean;

   function Run_Release_Check return Boolean is
      Base_OK : constant Boolean :=
        Run_Check
        and then Run_Alire_Manifest_Validation
        and then Run_Release_Profile_Build
        and then Run_Static_Analysis_Check
        and then Run_Release_Notes_Check
        and then Run_Prove_Check
        and then Run_Coverage_Check
        and then Run_GNATdoc_Generation
        and then Run_Staged_Archive_Check;
   begin
      return Base_OK;
   end Run_Release_Check;

   function Run_Coverage_Check return Boolean is
      Root    : constant String := Tests_Crate_Dir & "/..";
      Root_Full : constant String := Ada.Directories.Full_Name (Root);
      Builder : constant String := Require_Builder;
      Gcov    : constant String := Project_Tools.Processes.Locate_Command ("gcov");
      Alr     : constant String := Project_Tools.Processes.Locate_Command ("alr");
      Report_Dir : constant String := Root & "/coverage";
      Report_Path : constant String := Report_Dir & "/summary.txt";
      Minimum_Coverage_Basis_Points : constant Natural := 4_250;
      Minimum_Executable_Lines : constant Natural := 1_000;
      Minimum_Coverage_Image : constant String := "42.50%";
      Args    : constant GNAT.OS_Lib.Argument_List :=
        [new String'("-P"),
         new String'("tests.gpr"),
         new String'("-cargs"),
         new String'("-fprofile-arcs"),
         new String'("-ftest-coverage"),
         new String'("-largs"),
         new String'("-lgcov")];
      Test_Args : GNAT.OS_Lib.Argument_List (1 .. 0);
      Total_Summary : Project_Tools.Gcov.Coverage_Summary :=
        Project_Tools.Gcov.Summary (0, 0);
      Errors    : Natural := 0;
      OK        : Boolean := True;

      function Image (Value : Natural) return String is
         Raw : constant String := Natural'Image (Value);
      begin
         return Raw (Raw'First + 1 .. Raw'Last);
      end Image;

      procedure Delete_Gcov_Outputs is
         Skip : constant Project_Tools.Files.Name_List :=
           [To_Unbounded_String ("alire"),
            To_Unbounded_String ("obj"),
            To_Unbounded_String ("lib"),
            To_Unbounded_String ("tests"),
            To_Unbounded_String ("examples"),
            To_Unbounded_String ("docs"),
            To_Unbounded_String ("src"),
            To_Unbounded_String ("config"),
            To_Unbounded_String ("coverage")];
         Files : constant Project_Tools.Files.Path_List :=
           Project_Tools.Files.List_Tree (Root, "*.gcov", Skip);
      begin
         for Path of Files loop
            Project_Tools.Files.Delete_File_If_Present (To_String (Path));
         end loop;
      end Delete_Gcov_Outputs;
   begin
      if Builder = "" then
         return False;
      elsif Gcov = "" then
         Ada.Text_IO.Put_Line ("sedlib_tool: gcov command not found");
         return False;
      elsif Alr = "" then
         Ada.Text_IO.Put_Line ("sedlib_tool: alr command not found");
         return False;
      end if;

      Delete_Gcov_Outputs;
      Project_Tools.Files.Delete_Tree (Root & "/obj");
      Project_Tools.Files.Delete_Tree (Root & "/lib");
      Project_Tools.Files.Delete_Tree (Root & "/tests/obj");
      Project_Tools.Files.Delete_Tree (Report_Dir);
      Ada.Directories.Create_Path (Report_Dir);

      OK := Run_Program
        ("coverage build", Tests_Crate_Dir, Builder, Args);
      OK := OK and then Run_Program
        ("coverage test", Tests_Crate_Dir, "./bin/sedlib_tests", Test_Args);

      if OK
        and then Count_Tree_Files (Root & "/tests/obj", "*.gcno") = 0
      then
         Ada.Text_IO.Put_Line ("sedlib_tool: coverage build produced no gcno files");
         OK := False;
      end if;

      if OK
        and then Count_Tree_Files (Root & "/tests/obj", "*.gcda") = 0
      then
         Ada.Text_IO.Put_Line ("sedlib_tool: coverage test produced no gcda files");
         OK := False;
      end if;

      if OK then
         declare
            Skip : Project_Tools.Files.Name_List (1 .. 0);
            Gcov_Files : constant Project_Tools.Files.Path_List :=
              Project_Tools.Files.List_Tree (Root & "/obj", "*.gcda", Skip);
         begin
            if Gcov_Files'Length = 0 then
               Ada.Text_IO.Put_Line
                 ("sedlib_tool: coverage run produced no root gcda files");
               OK := False;
            end if;

            for Path of Gcov_Files loop
               exit when not OK;
               declare
                  Gcov_Args : constant GNAT.OS_Lib.Argument_List :=
                    [new String'("exec"),
                     new String'("--"),
                     new String'("gcov"),
                     new String'(To_String (Path))];
                  Output : Unbounded_String;
                  Status : constant Integer :=
                    Project_Tools.Processes.Run_Status
                      (Label   => "gcov " & To_String (Path),
                       Dir     => Root,
                       Program => Alr,
                       Args    => Gcov_Args,
                       Output  => Output,
                       Quiet   => True);
                  One_Summary : constant Project_Tools.Gcov.Coverage_Summary :=
                    Project_Tools.Gcov.Parse_Lines_Executed_Output
                      (To_String (Output), Root_Full & "/src/");
               begin
                  if Status /= 0 then
                     Ada.Text_IO.Put_Line
                       ("sedlib_tool: gcov failed for " & To_String (Path));
                     OK := False;
                  elsif Project_Tools.Gcov.Total_Lines (One_Summary) > 0 then
                     declare
                        Covered : constant Natural :=
                          Project_Tools.Gcov.Covered_Lines (Total_Summary);
                        Total : constant Natural :=
                          Project_Tools.Gcov.Total_Lines (Total_Summary);
                        Add_Covered : constant Natural :=
                          Project_Tools.Gcov.Covered_Lines (One_Summary);
                        Add_Total : constant Natural :=
                          Project_Tools.Gcov.Total_Lines (One_Summary);
                     begin
                        if Add_Covered > Natural'Last - Covered
                          or else Add_Total > Natural'Last - Total
                        then
                           Ada.Text_IO.Put_Line
                             ("sedlib_tool: coverage summary overflow");
                           OK := False;
                        else
                           Total_Summary := Project_Tools.Gcov.Summary
                             (Covered + Add_Covered, Total + Add_Total);
                        end if;
                     end;
                  end if;
               end;
            end loop;
         end;
      end if;

      if OK then
         Project_Tools.Gcov.Require_Minimum_Line_Coverage
           (Errors, Total_Summary,
            Minimum_Coverage_Basis_Points, Minimum_Executable_Lines,
            Purpose => "sedlib root line coverage");

         Project_Tools.Files.Write_Text_File
           (Report_Path,
            "covered_lines="
            & Image (Project_Tools.Gcov.Covered_Lines (Total_Summary))
            & ASCII.LF
            & "total_lines="
            & Image (Project_Tools.Gcov.Total_Lines (Total_Summary))
            & ASCII.LF
            & "line_coverage="
            & Project_Tools.Gcov.Percent_Image (Total_Summary)
            & ASCII.LF
            & "minimum_line_coverage=" & Minimum_Coverage_Image & ASCII.LF);

         Ada.Text_IO.Put_Line
           ("sedlib_tool: root line coverage "
            & Project_Tools.Gcov.Percent_Image (Total_Summary));
         OK := Errors = 0;
      end if;

      Delete_Gcov_Outputs;
      Project_Tools.Files.Delete_Tree (Root & "/obj");
      Project_Tools.Files.Delete_Tree (Root & "/lib");
      Project_Tools.Files.Delete_Tree (Root & "/tests/obj");
      return OK;
   end Run_Coverage_Check;

   function Run_Prove_Check return Boolean is
      Root : constant String := Ada.Directories.Full_Name (Tests_Crate_Dir & "/..");
      Cache : constant String := Root & "/obj/gnatprove-cache";
      Prover : constant String :=
        Project_Tools.Processes.Locate_Command ("gnatprove");
      --  GNATprove speed. -j0 uses every core (gnatprove defaults to one).
      --  Z3 goes first: it settles the nonlinear-arithmetic checks CVC5 can
      --  spend thousands of steps on, and CVC5 still follows for the rest;
      --  Alt-Ergo stays last, where its fast failures cost nothing.
      --  --memcached-server=file:<dir> (no server involved) keeps every proved
      --  result in obj/gnatprove-cache and reuses it on later runs, so after an
      --  edit only the touched checks are proved again. The path must be
      --  absolute and the folder must exist, so it is created first.
      Args : constant GNAT.OS_Lib.Argument_List :=
        [new String'("exec"),
         new String'("--"),
         new String'("gnatprove"),
         new String'("-P"),
         new String'("sedlib.gpr"),
         new String'("--level=0"),
         new String'("--mode=check"),
         new String'("-j0"),
         new String'("--prover=z3,cvc5,altergo"),
         new String'("--memcached-server=file:" & Cache)];
   begin
      if Prover = "" then
         Ada.Text_IO.Put_Line ("sedlib_tool: gnatprove command not found");
         return False;
      end if;

      Ada.Directories.Create_Path (Cache);
      return Run_Alr ("GNATprove legality check", Root, Args);
   end Run_Prove_Check;

   procedure Set_Status (Success : Boolean) is
   begin
      if Success then
         Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Success);
      else
         Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
      end if;
   end Set_Status;
begin
   if Command = "help" or else Command = "--help" or else Command = "-h" then
      Ada.Text_IO.Put ("commands: ");
      Put_Command_List;
      Ada.Text_IO.Put_Line ("use 'sedlib_tool list' for machine-readable command names");
   elsif Command = "list" then
      Put_Command_List;
   elsif Command = "build" then
      Set_Status (Run_Root_Build);
   elsif Command = "test" then
      Set_Status (Run_Test_Suite);
   elsif Command = "examples" then
      Set_Status (Run_Examples_Gate);
   elsif Command = "format-check" then
      Set_Status (Run_Format_Check);
   elsif Command = "docs" then
      Set_Status (Run_Docs_Check);
   elsif Command = "package" then
      Set_Status (Run_Package_Preflight and then Run_Staged_Archive_Check);
   elsif Command = "clean" then
      Set_Status (Run_Clean);
   elsif Command = "coverage" then
      Set_Status (Run_Coverage_Check);
   elsif Command = "prove" then
      Set_Status (Run_Prove_Check);
   elsif Command = "check" then
      Set_Status (Run_Check);
   elsif Command = "release-check" then
      Set_Status (Run_Release_Check);
   elsif Is_Workflow_Command (Command) then
      Gate_Unavailable (Command);
   else
      Ada.Text_IO.Put_Line ("sedlib_tool: unknown command '" & Command & "'");
      Ada.Command_Line.Set_Exit_Status (Ada.Command_Line.Failure);
   end if;
end Sedlib_Tool;
