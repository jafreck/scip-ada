#!/bin/bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SCIP_ADA="$PROJECT_ROOT/bin/scip_ada"
export PATH="$HOME/bin:$PATH"
cd "$PROJECT_ROOT"
if [ "${SCIP_ADA_ALIRE_PREFIX:-}" != "$PROJECT_ROOT" ]; then
  ALIRE_ENV="$(alr printenv)"
  eval "$ALIRE_ENV"
fi
command -v scip >/dev/null
command -v jq >/dev/null

WORK_DIR="$SCRIPT_DIR/.regression-$$"
mkdir "$WORK_DIR"
trap 'status=$?; rm -rf -- "$WORK_DIR"; exit "$status"' EXIT
cd "$WORK_DIR"
PASS=0
pass() { PASS=$((PASS + 1)); echo "PASS: $*"; }
fail() { echo "FAIL: $*" >&2; exit 1; }
json_check() {
  local json="$1" expression="$2"
  shift 2
  jq -e -L "$SCRIPT_DIR" "$@" \
    "include \"scip_checks\"; $expression" "$json" >/dev/null \
    || { jq -c '.documents[]? | {relative_path,occurrences}' "$json";
         fail "JSON assertion in $json: $expression"; }
}
decode() {
  local index="$1" lint
  [ -s "$index" ] || fail "missing index: $index"
  if ! lint="$(scip lint "$index" 2>&1)"; then fail "lint failed: $lint"; fi
  [ -z "$lint" ] || fail "lint diagnostics: $lint"
  scip print --json "$index" > "$index.json"
  json_check "$index.json" 'index_integrity'
}
expect_failure() {
  local name="$1" diagnostic="$2"
  shift 2
  if "$@" > "$WORK_DIR/$name.log" 2>&1; then
    fail "$name unexpectedly succeeded"
  fi
  grep -Ei "$diagnostic" "$WORK_DIR/$name.log" >/dev/null \
    || { cat "$WORK_DIR/$name.log"; fail "$name lacked diagnostic: $diagnostic"; }
  pass "$name rejects invalid input with an explicit diagnostic"
}

# Copy sources and GPR only, not ignored obj/ or previously generated indices.
mkdir source-only
cp "$SCRIPT_DIR/fixtures/multi_unit/multi_unit.gpr" source-only/
cp -R "$SCRIPT_DIR/fixtures/multi_unit/src" source-only/src
[ ! -e source-only/obj ] || fail "source-only test has an object directory"
"$SCIP_ADA" index --project source-only/multi_unit.gpr \
  --output source-only.scip --quiet
decode source-only.scip
json_check source-only.scip.json '
  exact_documents(["src/multi_main.adb","src/utils-strings.adb",
                   "src/utils-strings.ads","src/utils.adb","src/utils.ads"])
  and links_to("src/multi_main.adb"; 6; 37; "src/utils.ads"; 2; 13)
  and (at("src/multi_main.adb"; 6; 37).symbol_roles == 8)'
[ ! -e source-only/obj ] || fail "indexing created an object directory"
[ -z "$(find source-only -type f \( -name '*.ali' -o -name '*.o' \) -print)" ] \
  || fail "source-only indexing created build artifacts"
pass "source-only GPR indexing resolves an exact cross-file target without build artifacts"

mkdir compiler-free-bin
cat > compiler-free-bin/gnatls <<'SH'
#!/bin/sh
printf '%s\n' "$0" >> "$SCIP_ADA_DISCOVERY_LOG"
exit 91
SH
chmod +x compiler-free-bin/gnatls
for tool in gcc cc gnat gnatmake gprls gprconfig gprbuild; do
  cp compiler-free-bin/gnatls "compiler-free-bin/$tool"
done
# Run the built executable directly: alr exec would prepend the real toolchain.
PATH="$WORK_DIR/compiler-free-bin" \
  SCIP_ADA_DISCOVERY_LOG="$WORK_DIR/compiler-discovery.log" \
  "$SCIP_ADA" index --source-dir source-only/src \
  --output compiler-free.scip --quiet 2> compiler-free.log
[ ! -s compiler-discovery.log ] \
  || { cat compiler-discovery.log; fail "source discovery invoked a compiler tool"; }
grep -F 'unresolved name(s); no guessed targets emitted' compiler-free.log >/dev/null \
  || fail "unsupplied runtime dependency was not diagnosed"
decode compiler-free.scip
json_check compiler-free.scip.json '
  exact_documents(["multi_main.adb","utils-strings.adb",
                   "utils-strings.ads","utils.adb","utils.ads"])
  and links_to("multi_main.adb"; 6; 37; "utils.ads"; 2; 13)
  and links_to("utils.adb"; 4; 14; "utils.ads"; 2; 18)
  and ([.documents[] | select(.relative_path == "multi_main.adb")
        | .occurrences[] | select(.range[0] == 0)] | length == 0)'
pass "source-directory resolution needs no compiler on PATH or compiler-discovery subprocess"

mkdir missing-project
cp -R source-only/src missing-project/src
cat > missing-project/missing.gpr <<'GPR'
with "unavailable_dependency.gpr";
project Missing is
   for Source_Dirs use ("src");
   for Object_Dir use "obj";
end Missing;
GPR
"$SCIP_ADA" index --project missing-project/missing.gpr \
  --output missing-project.scip --quiet 2> missing-project.log
grep -F unavailable_dependency missing-project.log >/dev/null \
  || fail "missing imported GPR was not diagnosed"
grep -E 'GPR project load failed.*source-file provider.*limited literal' missing-project.log >/dev/null \
  || fail "limited GPR fallback was not diagnosed"
decode missing-project.scip
json_check missing-project.scip.json '
  exact_documents(["src/multi_main.adb","src/utils-strings.adb",
                   "src/utils-strings.ads","src/utils.adb","src/utils.ads"])
  and links_to("src/multi_main.adb"; 6; 37; "src/utils.ads"; 2; 13)'
pass "missing imported GPR reports the dependency and recovers with the source-file provider"

mkdir partial
cp "$SCRIPT_DIR/fixtures/overloads/overloads.gpr" partial/
cp -R "$SCRIPT_DIR/fixtures/overloads/src" partial/src
cat > partial/src/partial.adb <<'ADA'
with Converters;
with Missing_Dependency;
procedure Partial is
   Value : Integer := 1;
   type Left_Int is new Integer;
   type Right_Int is new Integer;
   procedure Choose (X : Integer) is null;
   procedure Choose (X : Float) is null;
   procedure Ambiguous (X : Left_Int) is null;
   procedure Ambiguous (X : Right_Int) is null;
begin
   Value := Value + 1;
   Converters.Print (Value);
   Choose (Missing_Value);
   Ambiguous (1);
   Missing_Dependency.Run;
   Value := ;
   Converters.Print (2.0);
   declare
      procedure Defaults (X : Integer := 0) is null;
      procedure Defaults (X : Float := 0.0) is null;
   begin
      Defaults;
   end;
end Partial;
ADA
cat > partial/src/missing_types.ads <<'ADA'
package Missing_Types is
   type Broken is new Does_Not_Exist;
end Missing_Types;
ADA
for mode in project source-dir; do
  if [ "$mode" = project ]; then
    args=(--project partial/overloads.gpr)
  else
    args=(--source-dir partial)
  fi
  "$SCIP_ADA" index "${args[@]}" --output partial.scip --quiet 2> partial.log
  grep -E 'partial.adb:[0-9]+:[0-9]+:.*' partial.log >/dev/null \
    || fail "recoverable syntax error was not diagnosed"
  grep -F 'unresolved name(s); no guessed targets emitted' partial.log >/dev/null \
    || fail "unresolved names were not diagnosed"
  decode partial.scip
  json_check partial.scip.json '
    exact_documents(["src/converters.adb","src/converters.ads","src/overloads_main.adb",
                     "src/partial.adb","src/missing_types.ads"])
    and links_to("src/partial.adb"; 12; 4; "src/partial.adb"; 4; 4)
    and (at("src/partial.adb"; 12; 4).symbol_roles == 4)
    and links_to("src/partial.adb"; 13; 15; "src/converters.ads"; 11; 14)
    and links_to("src/partial.adb"; 18; 15; "src/converters.ads"; 13; 14)
    and ([.documents[] | select(.relative_path == "src/partial.adb")
          | .occurrences[] | select(.range[0] == 13 or .range[0] == 14
                                   or .range[0] == 15 or .range[0] == 22)]
         | length == 0)
    and ([.documents[] | select(.relative_path == "src/missing_types.ads")
          | .symbols[]?.relationships[]?] | length == 0)'
  pass "$mode broken Ada retains valid exact targets without guessed unresolved/ambiguous links"
done

# Each ambiguous expression is isolated: unrelated failures must not supply
# the warning or hide an arbitrary overload chosen for this call.
for variant in ambiguous-arithmetic ambiguous-conditional ambiguous-unary \
  ambiguous-user-operator typed-user-operator \
  ambiguous-aggregate typed-arithmetic typed-conditional typed-unary \
  typed-right typed-qualified typed-conversion typed-aggregate; do
  mkdir "$variant"
  left_type='new Integer'
  right_type='new Integer'
  left_value=1
  right_value=2
  extra_decl=''
  target_line=4
  case "$variant" in
    ambiguous-arithmetic) expression='1 + 1'; target_line=0 ;;
    ambiguous-conditional) expression='(if Flag then 1 else 2)'; target_line=0 ;;
    ambiguous-unary) expression='-(1 + 1)'; target_line=0 ;;
    typed-arithmetic) expression='Left + 1' ;;
    typed-conditional) expression='(if Flag then Left else Left + 1)' ;;
    typed-unary) expression='-(Left + 1)' ;;
    typed-right) expression='Right + Right'; target_line=5 ;;
    typed-qualified) expression="Left_Int'(1 + 1)" ;;
    typed-conversion) expression='Left_Int (1 + 1)' ;;
    ambiguous-user-operator|typed-user-operator)
      extra_decl='   function "+" (L : Left_Int; R : Integer) return Right_Int is (Right_Int (Integer (L) + R));'
      if [ "$variant" = ambiguous-user-operator ]; then
        expression='Left + 1'
        target_line=0
      else
        expression="Left + Integer'(1)"
        target_line=5
      fi ;;
    ambiguous-aggregate|typed-aggregate)
      left_type='record X, Y : Integer; end record'
      right_type="$left_type"
      left_value='(1, 2)'
      right_value='(3, 4)'
      expression='(1, 2)'
      if [ "$variant" = ambiguous-aggregate ]; then
        target_line=0
      else
        expression="Left_Int'(1, 2)"
      fi ;;
  esac
  cat > "$variant/compound_calls.adb" <<ADA
procedure Compound_Calls is
   type Left_Int is $left_type;
   type Right_Int is $right_type;
   procedure Pick (Value : Left_Int) is null;
   procedure Pick (Value : Right_Int) is null;
   Left : Left_Int := $left_value;
   Right : Right_Int := $right_value;
   Flag : Boolean := True;
$extra_decl
begin
   Pick ($expression);
end Compound_Calls;
ADA
  "$SCIP_ADA" index --source-dir "$variant" \
    --output "$variant.scip" --quiet 2> "$variant.log"
  decode "$variant.scip"
  if [ "$target_line" -eq 0 ]; then
    json_check "$variant.scip.json" '
      [.documents[].occurrences[]
       | select(.range[0] == 10 and .range[1] == 3)] | length == 0'
    grep -E 'compound_calls.adb:11:4:.*overload.*not uniquely.*Pick' \
      "$variant.log" >/dev/null \
      || { cat "$variant.log"; fail "$variant lacked an explicit overload diagnostic"; }
  else
    json_check "$variant.scip.json" '
      links_to("compound_calls.adb"; 11; 4; "compound_calls.adb"; $target; 14)
      and (at("compound_calls.adb"; 11; 4).symbol_roles == 8)' \
      --argjson target "$target_line"
    [ ! -s "$variant.log" ] \
      || { cat "$variant.log"; fail "$variant should resolve without warnings"; }
  fi
  pass "$variant preserves proven targets and diagnoses unproven overloads"
done

for variant in ambiguous-prefixed typed-prefixed; do
  mkdir "$variant"
  expression='1 + 1'
  if [ "$variant" = typed-prefixed ]; then expression='L + 1'; fi
  cat > "$variant/dot_compounds.adb" <<ADA
procedure Dot_Compounds is
   type Scalar_Left is new Integer;
   type Scalar_Right is new Integer;
   type Node is tagged null record;
   procedure Pick (Self : Node; Value : Scalar_Left) is null;
   procedure Pick (Self : Node; Value : Scalar_Right) is null;
   N : Node;
   L : Scalar_Left := 1;
begin
   N.Pick ($expression);
end Dot_Compounds;
ADA
  "$SCIP_ADA" index --source-dir "$variant" \
    --output "$variant.scip" --quiet 2> "$variant.log"
  decode "$variant.scip"
  if [ "$variant" = typed-prefixed ]; then
    json_check "$variant.scip.json" '
      links_to("dot_compounds.adb"; 10; 6; "dot_compounds.adb"; 5; 14)'
    [ ! -s "$variant.log" ] || { cat "$variant.log"; fail "$variant unresolved"; }
  else
    json_check "$variant.scip.json" '
      [.documents[].occurrences[]
       | select(.range[0] == 9 and .range[1] == 5)] | length == 0'
    grep -E 'dot_compounds.adb:10:6:.*overload.*not uniquely.*Pick' \
      "$variant.log" >/dev/null || fail "prefixed ambiguity lacked diagnostic"
  fi
  pass "$variant accounts for the implicit receiver without guessing"
done

mixed_targets=''
for variant in mixed-first mixed-leading-null; do
  mkdir "$variant"
  first_line=9
  cat > "$variant/mixed_calls.adb" <<'ADA'
procedure Mixed_Calls is
   type Left_Int is new Integer;
   type Right_Int is new Integer;
   procedure Pick (Value : Left_Int) is null;
   procedure Pick (Value : Right_Int) is null;
   procedure Safe is null;
   X : Left_Int := 1;
begin
ADA
  if [ "$variant" = mixed-leading-null ]; then
    printf '   null;\n' >> "$variant/mixed_calls.adb"
    first_line=10
  fi
  cat >> "$variant/mixed_calls.adb" <<'ADA'
   Pick (1 + 1);
   Pick (X);
   Safe;
   Pick (Left_Int'(1 + 1));
end Mixed_Calls;
ADA
  "$SCIP_ADA" index --source-dir "$variant" \
    --output "$variant.scip" --quiet 2> "$variant.log"
  decode "$variant.scip"
  json_check "$variant.scip.json" '
    exact_documents(["mixed_calls.adb"])
    and ([.documents[].occurrences[]
          | select(.range[0] == $first - 1 and .range[1] == 3)] | length == 0)
    and links_to("mixed_calls.adb"; $first + 1; 4; "mixed_calls.adb"; 4; 14)
    and links_to("mixed_calls.adb"; $first + 2; 4; "mixed_calls.adb"; 6; 14)
    and links_to("mixed_calls.adb"; $first + 3; 4; "mixed_calls.adb"; 4; 14)
    and ([at("mixed_calls.adb"; $first + 1; 4),
          at("mixed_calls.adb"; $first + 2; 4),
          at("mixed_calls.adb"; $first + 3; 4)]
         | all(.symbol_roles == 8))' \
    --argjson first "$first_line"
  expected="$(printf 'warning: mixed_calls.adb:%s:4: overload resolution not uniquely established for Pick; reference omitted\nwarning: mixed_calls.adb: 1 unresolved name(s); no guessed targets emitted\n' "$first_line")"
  [ "$(cat "$variant.log")" = "$expected" ] \
    || { cat "$variant.log"; fail "$variant should diagnose exactly one unresolved call"; }
  targets="$(jq -c -L "$SCRIPT_DIR" --argjson first "$first_line" '
    include "scip_checks";
    [at("mixed_calls.adb"; $first + 1; 4),
     at("mixed_calls.adb"; $first + 2; 4),
     at("mixed_calls.adb"; $first + 3; 4)]
    | map({symbol, symbol_roles})
  ' "$variant.scip.json")"
  if [ -z "$mixed_targets" ]; then
    mixed_targets="$targets"
  else
    [ "$targets" = "$mixed_targets" ] \
      || fail "a leading null statement changed mixed-call resolution"
  fi
  pass "$variant omits only the ambiguous call and preserves subsequent exact targets"
done

for fixture in semantics tagged_types; do
  mkdir "$fixture"
  cp "$SCRIPT_DIR/fixtures/$fixture/$fixture.gpr" "$fixture/"
  cp -R "$SCRIPT_DIR/fixtures/$fixture/src" "$fixture/src"
  "$SCIP_ADA" index --project "$fixture/$fixture.gpr" \
    --output "$fixture.scip" --quiet
  decode "$fixture.scip"
done
json_check semantics.scip.json '
  exact_documents(["src/callback_cases.adb","src/callback_cases.ads",
                   "src/secondary.adb","src/semantic_main.adb",
                   "src/semantics-separate_step.adb","src/semantics.adb","src/semantics.ads"])
  and links_to("src/semantic_main.adb"; 23; 11; "src/semantics.ads"; 3; 13)
  and links_to("src/semantic_main.adb"; 24; 9; "src/semantics.ads"; 4; 13)
  and links_to("src/semantic_main.adb"; 27; 6; "src/semantics.ads"; 13; 13)
  and links_to("src/semantic_main.adb"; 28; 6; "src/semantics.ads"; 16; 13)
  and (at("src/semantic_main.adb"; 3; 4).symbol
       != at("src/semantic_main.adb"; 3; 7).symbol)
  and (at("src/secondary.adb"; 2; 4).symbol == "local 1")
  and (at("src/semantic_main.adb"; 3; 4).symbol == "local 1")
  and (at("src/callback_cases.adb"; 2; 13).symbol
       != at("src/callback_cases.ads"; 4; 13).symbol)
  and links_to("src/callback_cases.adb"; 8; 10; "src/callback_cases.ads"; 4; 13)'
json_check tagged_types.scip.json '
  [.documents[].symbols[]? | select(.symbol == "scip-ada . Tagged_Types . Shapes/Circle#")
   | .relationships[] | {symbol,
       is_type_definition:(.is_type_definition // false),
       is_implementation:(.is_implementation // false)}] | sort_by(.symbol)
  == [{symbol:"scip-ada . Tagged_Types . Shapes/Drawable#",
       is_type_definition:true,is_implementation:false},
      {symbol:"scip-ada . Tagged_Types . Shapes/Shape#",
       is_type_definition:true,is_implementation:false}]'
json_check tagged_types.scip.json '
  [.documents[].symbols[]?
   | select(.symbol == "scip-ada . Tagged_Types . Shapes/Area(+1).")
   | .relationships[] | {symbol,
       is_type_definition:(.is_type_definition // false),
       is_implementation:(.is_implementation // false)}]
  == [{symbol:"scip-ada . Tagged_Types . Shapes/Area().",
       is_type_definition:false,is_implementation:true}]'
pass "decoded semantics, per-document local integrity and exact relationship targets/flags"

jq '
  (.documents[] | select(.relative_path == "src/semantic_main.adb")
   | .symbols[] | select(.symbol == "local 1").symbol) = "local 999"
  | (.documents[] | select(.relative_path == "src/semantic_main.adb")
     | .occurrences[] | select(.symbol == "local 1").symbol) = "local 999"
  | (.documents[] | select(.relative_path == "src/secondary.adb")
     | .occurrences[] | select(.symbol_roles == 8 and .symbol == "local 1").symbol)
      = "local 999"
' semantics.scip.json > foreign-local.json
expect_failure checker-cross-document-local 'false' jq -e -L "$SCRIPT_DIR" \
  'include "scip_checks"; index_integrity' foreign-local.json
jq '.documents[0].occurrences += [.documents[0].occurrences[0]]' \
  semantics.scip.json > duplicate-occurrence.json
expect_failure checker-duplicate-occurrence 'false' jq -e -L "$SCRIPT_DIR" \
  'include "scip_checks"; index_integrity' duplicate-occurrence.json
jq '.documents[0].symbols[0].relationships = [{symbol:"scip-ada . . . Missing#"}]' \
  semantics.scip.json > dangling-relationship.json
expect_failure checker-dangling-relationship 'false' jq -e -L "$SCRIPT_DIR" \
  'include "scip_checks"; index_integrity' dangling-relationship.json

# A real evaluated project: variables, external/case branches, explicit file
# selection, exclusions, nonstandard naming, imports and extension overriding.
mkdir -p evaluated/src/{default,alternate,common,inactive} \
  evaluated/base/src evaluated/deps/src
cat > evaluated/base/base.gpr <<'GPR'
project Base is
   for Source_Dirs use ("src");
   for Object_Dir use "obj";
end Base;
GPR
cat > evaluated/base/src/inherited.ads <<'ADA'
package Inherited is
   Value : constant Integer := 7;
end Inherited;
ADA
cat > evaluated/base/src/app.adb <<'ADA'
procedure App is
begin
   null;
end App;
ADA
cat > evaluated/deps/dependency.gpr <<'GPR'
project Dependency is
   for Source_Dirs use ("src");
   for Object_Dir use "obj";
end Dependency;
GPR
cat > evaluated/deps/src/dependency.ads <<'ADA'
package Dependency is
   Value : constant Integer := 11;
end Dependency;
ADA
cat > evaluated/evaluated.gpr <<'GPR'
with "deps/dependency.gpr";
project Evaluated extends "base/base.gpr" is
   Flavor := external ("SCIP_ADA_TEST_FLAVOR", "default");
   Source_Root := "src/";
   case Flavor is
      when "alternate" =>
         for Source_Dirs use (Source_Root & "alternate", Source_Root & "common");
      when others =>
         for Source_Dirs use (Source_Root & "default", Source_Root & "common");
   end case;
   for Source_Files use ("app.adb", "contract.spec", "skip.ads");
   for Excluded_Source_Files use ("skip.ads");
   for Object_Dir use "obj";
   package Naming is
      for Spec ("Contract") use "contract.spec";
   end Naming;
end Evaluated;
GPR
cat > evaluated/src/common/contract.spec <<'ADA'
package Contract is
   Value : constant Integer := 3;
end Contract;
ADA
for ignored in skip not_selected; do
  printf 'package %s is end %s;\n' "$ignored" "$ignored" \
    > "evaluated/src/common/$ignored.ads"
done
for branch in default alternate inactive; do
  cat > "evaluated/src/$branch/app.adb" <<'ADA'
with Contract;
with Dependency;
with Inherited;
procedure App is
   Value : Integer := Contract.Value + Dependency.Value + Inherited.Value;
begin
   null;
end App;
ADA
done
for branch in default alternate; do
  SCIP_ADA_TEST_FLAVOR="$branch" "$SCIP_ADA" index \
    --project evaluated/evaluated.gpr --output "evaluated-$branch.scip" --quiet \
    2> "evaluated-$branch.log"
  if grep -F 'falling back' "evaluated-$branch.log"; then
    fail "valid evaluated GPR unexpectedly used limited fallback"
  fi
  decode "evaluated-$branch.scip"
  json_check "evaluated-$branch.scip.json" '
    ("src/" + $branch + "/app.adb") as $main
    | exact_documents([$main,"src/common/contract.spec","base/src/inherited.ads"])
      and links_to($main; 5; 32; "src/common/contract.spec"; 2; 4)
      and links_to($main; 5; 69; "base/src/inherited.ads"; 2; 4)
      and (at($main; 5; 51).symbol == "scip-ada . . . Dependency/Value.")
      and any(.external_symbols[]?;
              .symbol == "scip-ada . . . Dependency/Value.")
      and any(.external_symbols[]?;
              .symbol == "scip-ada gnat standard . Standard/Integer#")
      and all(.external_symbols[]?;
              .symbol | startswith("scip-ada . Evaluated . ") | not)' \
    --arg branch "$branch"
  pass "evaluated GPR $branch: exact local files, inherited targets and external dependency"
done

mkdir -p provenance/src provenance/deps/adainclude
cat > provenance/provenance.gpr <<'GPR'
with "deps/library.gpr";
project Provenance is
   for Source_Dirs use ("src");
   for Object_Dir use "obj";
end Provenance;
GPR
cat > provenance/src/runtime_check.adb <<'ADA'
with Ada.Text_IO;
with Dependency;
procedure Runtime_Check is
begin
   Ada.Text_IO.Put_Line (Integer'Image (Dependency.Value));
end Runtime_Check;
ADA
for prefix in g a s i; do
  cat > "provenance/deps/adainclude/$prefix-custom.ads" <<'ADA'
package Dependency is
   Value : constant Integer := 11;
end Dependency;
ADA
  cat > provenance/deps/library.gpr <<GPR
project Library is
   for Source_Dirs use ("adainclude");
   for Source_Files use ("$prefix-custom.ads");
   for Object_Dir use "obj";
   package Naming is
      for Spec ("Dependency") use "$prefix-custom.ads";
   end Naming;
end Library;
GPR
  "$SCIP_ADA" index --project provenance/provenance.gpr \
    --output "provenance-$prefix.scip" --quiet
  decode "provenance-$prefix.scip"
  json_check "provenance-$prefix.scip.json" '
    exact_documents(["src/runtime_check.adb"])
    and any(.external_symbols[]?;
            .symbol == "scip-ada . . . Dependency/Value.")
    and any(.external_symbols[]?;
            .symbol == "scip-ada gnat ada_runtime . Ada/Text_IO/")
    and all(.external_symbols[]? | select(.display_name == "Dependency");
            .symbol == "scip-ada . . . Dependency/")'
  pass "$prefix-custom application dependency stays external; actual Ada.Text_IO is runtime"
done

# Disk encoding and range encoding are separate SCIP fields. Tabs count as one
# scalar, and a supplementary character before a name must not add two columns.
position_dir="$WORK_DIR/position space#%"
mkdir -p "$position_dir/src/nested #%.dir"
printf '%s\r\n' \
  '-- Café documentation 🚀' \
  'procedure Unicode is' \
  $'\tÉtage : Integer := 1;' \
  $'\tText : constant Wide_Wide_String := "é🚀"; Après : Integer := Étage;' \
  'begin' \
  $'\tAprès := Étage;' \
  'end Unicode;' > "$position_dir/src/nested #%.dir/unicode main.adb"
cat > "$position_dir/unicode_project.gpr" <<'GPR'
project Unicode_Project is
   for Source_Dirs use ("src/nested #%.dir");
   for Object_Dir use "obj";
   package Naming is
      for Body ("Unicode") use "unicode main.adb";
   end Naming;
   package Compiler is
      for Default_Switches ("Ada") use ("-gnatW8");
   end Compiler;
end Unicode_Project;
GPR
for mode in source-dir project; do
  if [ "$mode" = source-dir ]; then
    args=(--source-dir "$position_dir/src")
    path='nested #%.dir/unicode main.adb'
    root="file://$WORK_DIR/position%20space%23%25/src"
  else
    args=(--project "$position_dir/unicode_project.gpr")
    path='src/nested #%.dir/unicode main.adb'
    root="file://$WORK_DIR/position%20space%23%25"
  fi
  "$SCIP_ADA" index "${args[@]}" --output "unicode-$mode.scip" --quiet
  decode "unicode-$mode.scip"
  json_check "unicode-$mode.scip.json" '
    exact_documents([$path])
    and .metadata.project_root == $root
    and .metadata.text_document_encoding == 1
    and (at($path; 3; 2).range == [2,1,6])
    and (at($path; 4; 44).range == [3,43,48])
    and (at($path; 4; 63).range == [3,62,67])
    and (at($path; 6; 2).range == [5,1,6])
    and (at($path; 6; 11).range == [5,10,15])
    and links_to($path; 6; 2; $path; 4; 44)
    and links_to($path; 6; 11; $path; 3; 2)
    and any(.documents[].symbols[]?;
            .documentation == ["Café documentation 🚀"])' \
    --arg path "$path" --arg root "$root"
  pass "$mode UTF-8/Unicode-scalar ranges, tabs, CRLF and URI/path reserved characters"
done

mkdir identity
cp "$SCRIPT_DIR/fixtures/hello/hello.gpr" identity/
cp -R "$SCRIPT_DIR/fixtures/hello/src" identity/src
printf 'name = "fixture_crate"\nversion = "1.2.3"\n' > identity/alire.toml
for override in default manager name version; do
  args=(index --project identity/hello.gpr --output "identity-$override.scip" --quiet)
  expected='scip-ada alire fixture_crate 1.2.3 Hello().'
  case "$override" in
    manager) args+=(--package-manager custom)
      expected='scip-ada custom fixture_crate 1.2.3 Hello().' ;;
    name) args+=(--package-name renamed)
      expected='scip-ada alire renamed 1.2.3 Hello().' ;;
    version) args+=(--package-version 9.0)
      expected='scip-ada alire fixture_crate 9.0 Hello().' ;;
  esac
  "$SCIP_ADA" "${args[@]}"
  decode "identity-$override.scip"
  json_check "identity-$override.scip.json" '
    at("src/hello.adb"; 4; 11).symbol == $expected
    and any(.external_symbols[]?;
            .symbol | startswith("scip-ada gnat ada_runtime . "))
    and all(.external_symbols[]?;
            .symbol | startswith("scip-ada alire fixture_crate ") | not)' \
    --arg expected "$expected"
  pass "Alire package identity with individual $override override"
done

mkdir empty unparseable output-directory
printf 'this is not Ada\n' > unparseable/bad.adb
expect_failure cli-no-command 'no command specified' "$SCIP_ADA"
expect_failure cli-no-input 'either --project or --source-dir' "$SCIP_ADA" index
expect_failure cli-missing-project 'project file not found' "$SCIP_ADA" index \
  --project absent.gpr --output absent.scip
expect_failure cli-missing-directory 'directory not found' "$SCIP_ADA" index \
  --source-dir absent --output absent.scip
expect_failure cli-not-directory 'source path is not a directory' "$SCIP_ADA" index \
  --source-dir identity/hello.gpr --output absent.scip
expect_failure cli-not-project-file 'project path is not a file' "$SCIP_ADA" index \
  --project identity --output absent.scip
expect_failure cli-empty-output 'output path must not be empty' "$SCIP_ADA" index \
  --source-dir identity/src --output ""
expect_failure cli-empty 'no Ada source files' "$SCIP_ADA" index \
  --source-dir empty --output empty.scip
expect_failure cli-excluded 'all Ada source files were excluded' "$SCIP_ADA" index \
  --source-dir source-only/src --exclude .ad --output excluded.scip
expect_failure cli-unanalyzable 'no analyzable Ada declarations' "$SCIP_ADA" index \
  --source-dir unparseable --output unparseable.scip
for index in absent empty excluded unparseable; do
  [ ! -e "$index.scip" ] || fail "invalid input left success-shaped $index.scip"
done
expect_failure cli-unwritable-output 'error: indexing failed:' "$SCIP_ADA" index \
  --source-dir identity/src --output output-directory

# Run the real harness entrypoint against isolated fixture roots and controlled
# command failures. No baseline/snapshot_new in the original fixture is touched.
mkdir -p harness/hello/snapshot_new
printf 'keep\n' > harness/hello/snapshot_new/keep.txt
cp "$SCRIPT_DIR/fixtures/hello/hello.gpr" harness/hello/
cp -R "$SCRIPT_DIR/fixtures/hello/src" harness/hello/src
harness_env=(env "SCIP_ADA_E2E_FIXTURES=$WORK_DIR/harness")
expect_failure harness-missing-baseline 'missing expected baseline/src' \
  "${harness_env[@]}" bash "$SCRIPT_DIR/e2e_test.sh" hello
mkdir harness/hello/snapshot
expect_failure harness-missing-baseline-src 'missing expected baseline/src' \
  "${harness_env[@]}" bash "$SCRIPT_DIR/e2e_test.sh" hello
REAL_SCIP="$(command -v scip)"
mkdir harness/hello/snapshot/src
expect_failure harness-empty-baseline-and-generated 'unexpected baseline snapshot file set' \
  "${harness_env[@]}" "SCIP_ADA_TEST_REAL_SCIP=$REAL_SCIP" \
  "SCIP_ADA_TEST_MODE=snapshot-empty-src" \
  "SCIP_ADA_E2E_SCIP=$SCRIPT_DIR/harness_command.sh" \
  bash "$SCRIPT_DIR/e2e_test.sh" hello
: > harness/hello/snapshot/src/hello.adb
expect_failure harness-empty-baseline-file 'empty baseline snapshot file' \
  "${harness_env[@]}" "SCIP_ADA_TEST_REAL_SCIP=$REAL_SCIP" \
  "SCIP_ADA_TEST_MODE=snapshot-empty-file" \
  "SCIP_ADA_E2E_SCIP=$SCRIPT_DIR/harness_command.sh" \
  bash "$SCRIPT_DIR/e2e_test.sh" hello
cp -R "$SCRIPT_DIR/fixtures/hello/snapshot/src/." harness/hello/snapshot/src/
for mode in no-index lint-status lint-output metadata-only \
  snapshot-no-output snapshot-no-src snapshot-empty-src snapshot-empty-file \
  snapshot-mismatch; do
  diagnostic='missing generated output/src'
  env_args=("SCIP_ADA_TEST_REAL_SCIP=$REAL_SCIP" "SCIP_ADA_TEST_MODE=$mode")
  if [ "$mode" = no-index ]; then
    env_args+=("SCIP_ADA_E2E_BINARY=$SCRIPT_DIR/harness_command.sh")
    diagnostic='missing generated index'
  else
    env_args+=("SCIP_ADA_E2E_SCIP=$SCRIPT_DIR/harness_command.sh")
  fi
  case "$mode" in
    lint-status) diagnostic='scip lint failed' ;;
    lint-output) diagnostic='scip lint reported issues' ;;
    metadata-only) diagnostic='unexpected document set' ;;
    snapshot-empty-src) diagnostic='unexpected generated snapshot file set' ;;
    snapshot-empty-file) diagnostic='empty generated snapshot file' ;;
    snapshot-mismatch) diagnostic='snapshot mismatch' ;;
  esac
  expect_failure "harness-$mode" "$diagnostic" "${harness_env[@]}" \
    "${env_args[@]}" bash "$SCRIPT_DIR/e2e_test.sh" hello
done
mkdir -p harness/multi_unit
cp -R "$SCRIPT_DIR/fixtures/multi_unit/src" harness/multi_unit/src
expect_failure harness-source-dir-metadata-only 'unexpected document set' \
  "${harness_env[@]}" "SCIP_ADA_TEST_REAL_SCIP=$REAL_SCIP" \
  "SCIP_ADA_TEST_MODE=metadata-only" \
  "SCIP_ADA_E2E_SCIP=$SCRIPT_DIR/harness_command.sh" \
  bash "$SCRIPT_DIR/e2e_test.sh" source-dir
[ "$(cat harness/hello/snapshot_new/keep.txt)" = keep ] \
  || fail "harness modified a pre-existing snapshot directory"
pass "harness preserves pre-existing snapshot_new directories"
echo "Regressions: $PASS passed, 0 failed"
