--  SCIP_Ada.Project — GPR / directory source discovery
--
--  Discovers Ada projects and their source files (.ads, .adb).
--  Supports two modes:
--    1) GPR mode: evaluate project source selection with GNATCOLL.Projects
--    2) Directory mode: recursively find Ada source files in a directory

with Ada.Strings.Unbounded;
with Ada.Containers.Vectors;

package SCIP_Ada.Project is

   use Ada.Strings.Unbounded;

   package String_Vectors is new Ada.Containers.Vectors
     (Index_Type   => Positive,
      Element_Type => Unbounded_String);

   ---------------------------------------------------------------------------
   --  Project_Info — everything needed about a discovered project
   ---------------------------------------------------------------------------

   type Project_Info is record
      Project_Name  : Unbounded_String;
      Project_Root  : Unbounded_String;       --  absolute path to project root
      Source_Dirs   : String_Vectors.Vector;  --  absolute paths
      Source_Files  : String_Vectors.Vector;  --  absolute paths to .ads/.adb
      Alire_Name    : Unbounded_String;       --  from alire.toml name field
      Alire_Version : Unbounded_String;       --  from alire.toml version field
      GPR_Loaded    : Boolean := False;       --  False for limited recovery
   end record;

   ---------------------------------------------------------------------------
   --  Discovery entry points
   ---------------------------------------------------------------------------

   --  Evaluate the root project's sources, including inherited sources under
   --  its directory. Imported projects are available for resolution only.
   --  Invalid projects use a diagnosed, literal-Source_Dirs-only fallback.
   function Discover_From_GPR (GPR_Path : String) return Project_Info;

   --  Recursively find all Ada source files (.ads, .adb) under Dir_Path.
   function Discover_From_Directory (Dir_Path : String) return Project_Info;

   ---------------------------------------------------------------------------
   --  Path resolution helpers
   ---------------------------------------------------------------------------

   --  Convert an absolute or relative path to a normalized path relative to
   --  Project_Root when the path resides under Project_Root; otherwise return
   --  the normalized full path.
   function To_Project_Relative
     (Project_Root : String;
      Path         : String) return String;

   --  Return True when Path resides inside Project_Root.
   function Is_Under_Root
     (Project_Root : String;
      Path         : String) return Boolean;

   --  Normalize a file path for SCIP output: convert backslashes to
   --  forward slashes and strip trailing slashes.
   function Normalize_Path (Path : String) return String;

end SCIP_Ada.Project;
