#!/bin/bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
FIXTURES_DIR="${SCIP_ADA_E2E_FIXTURES:-$SCRIPT_DIR/fixtures}"
SCIP_ADA="${SCIP_ADA_E2E_BINARY:-$PROJECT_ROOT/bin/scip_ada}"
SCIP="${SCIP_ADA_E2E_SCIP:-scip}"
export PATH="$HOME/bin:$PATH"
cd "$PROJECT_ROOT"
if [ "${SCIP_ADA_ALIRE_PREFIX:-}" != "$PROJECT_ROOT" ]; then
  ALIRE_ENV="$(alr printenv)"
  eval "$ALIRE_ENV"
fi

fail() { echo "FAIL: $*" >&2; exit 1; }
command -v "$SCIP" >/dev/null || fail "'scip' CLI not found on PATH"
command -v jq >/dev/null || fail "'jq' not found on PATH"
[ -x "$SCIP_ADA" ] || fail "indexer not found: $SCIP_ADA"

# Only this newly created directory is ever removed, never fixture/user paths.
WORK_DIR="$SCRIPT_DIR/.e2e-$$"
mkdir "$WORK_DIR"
trap 'status=$?; rm -rf -- "$WORK_DIR"; exit "$status"' EXIT

check_index() {
  local index="$1" paths="$2" key="$3" json="$1.json" lint
  [ -s "$index" ] || fail "missing generated index: $index"
  if ! lint="$("$SCIP" lint "$index" 2>&1)"; then
    fail "scip lint failed: $lint"
  fi
  [ -z "$lint" ] || fail "scip lint reported issues: $lint"
  "$SCIP" print --json "$index" > "$json"
  jq -e -L "$SCRIPT_DIR" --argjson paths "$paths" --arg key "$key" '
    include "scip_checks";
    exact_documents($paths) and index_integrity
    and any(.documents[].symbols[]?; .symbol == $key)
  ' "$json" >/dev/null || fail "unexpected document set, key symbol or index integrity"
}

check_snapshot_files() {
  local root="$1" paths="$2" label="$3" actual expected path
  actual="$(cd "$root" && find . -type f -print | sed 's#^\./##' | LC_ALL=C sort)"
  expected="$(jq -r '.[]' <<< "$paths" | LC_ALL=C sort)"
  [ -n "$actual" ] && [ "$actual" = "$expected" ] \
    || fail "unexpected $label snapshot file set (expected $expected; got $actual)"
  while IFS= read -r path; do
    [ -s "$root/$path" ] || fail "empty $label snapshot file: $path"
  done <<< "$expected"
}

cases=(hello multi_unit generics tagged_types overloads ada2022 source-dir)
if [ "$#" -gt 0 ]; then cases=("$@"); fi
PASS=0
for fixture in "${cases[@]}"; do
  case "$fixture" in
    hello|multi_unit|generics|tagged_types|overloads|ada2022|source-dir) ;;
    *) fail "unknown fixture: $fixture" ;;
  esac
  echo "=== Testing: $fixture (isolated, uncompiled sources) ==="
  FD="$FIXTURES_DIR/$fixture"
  CASE_DIR="$WORK_DIR/$fixture"
  mkdir "$CASE_DIR"
  case "$fixture" in
    hello)
      paths='["src/hello.adb"]'
      key='scip-ada . Hello . Hello().' ;;
    multi_unit)
      paths='["src/multi_main.adb","src/utils-strings.adb","src/utils-strings.ads","src/utils.adb","src/utils.ads"]'
      key='scip-ada . Multi_Unit . Utils/Add().' ;;
    generics)
      paths='["src/generic_stack.adb","src/generic_stack.ads","src/generics_main.adb"]'
      key='scip-ada . Generics . Generic_Stack/Push().' ;;
    tagged_types)
      paths='["src/shapes.adb","src/shapes.ads","src/tagged_main.adb"]'
      key='scip-ada . Tagged_Types . Shapes/Circle#' ;;
    overloads)
      paths='["src/converters.adb","src/converters.ads","src/overloads_main.adb"]'
      key='scip-ada . Overloads . Converters/To_String(+2).' ;;
    ada2022)
      paths='["src/ada2022_main.adb","src/ada2022_types.adb","src/ada2022_types.ads"]'
      key='scip-ada . Ada2022 . Ada2022_Types/' ;;
    source-dir)
      cp -R "$FIXTURES_DIR/multi_unit/src" "$CASE_DIR/src"
      "$SCIP_ADA" index --source-dir "$CASE_DIR/src" \
        --output "$CASE_DIR/index.scip" --quiet
      check_index "$CASE_DIR/index.scip" \
        '["multi_main.adb","utils-strings.adb","utils-strings.ads","utils.adb","utils.ads"]' \
        'scip-ada . src . Utils/Add().'
      jq -e -L "$SCRIPT_DIR" '
        include "scip_checks";
        links_to("multi_main.adb"; 6; 37; "utils.ads"; 2; 13)
        and (at("multi_main.adb"; 6; 37).symbol_roles == 8)
      ' "$CASE_DIR/index.scip.json" >/dev/null || fail "source-dir cross-file target"
      PASS=$((PASS + 1))
      echo "PASS: source-dir document set and cross-file target"
      continue ;;
    *) fail "unknown fixture: $fixture" ;;
  esac

  [ -d "$FD/snapshot/src" ] || fail "missing expected baseline/src: $fixture"
  check_snapshot_files "$FD/snapshot" "$paths" baseline
  [ -f "$FD/$fixture.gpr" ] || fail "missing GPR: $fixture"
  cp "$FD/$fixture.gpr" "$CASE_DIR/"
  cp -R "$FD/src" "$CASE_DIR/src"
  [ ! -e "$CASE_DIR/obj" ] || fail "source-only copy contains object directory"
  "$SCIP_ADA" index --project "$CASE_DIR/$fixture.gpr" \
    --output "$CASE_DIR/index.scip" --quiet
  check_index "$CASE_DIR/index.scip" "$paths" "$key"
  [ ! -e "$CASE_DIR/obj" ] || fail "indexing created an object directory"
  artifacts="$(find "$CASE_DIR" -type f \( -name '*.ali' -o -name '*.o' \) -print)"
  [ -z "$artifacts" ] || fail "indexing created build artifacts: $artifacts"
  "$SCIP" snapshot --strict --from "$CASE_DIR/index.scip" --to "$CASE_DIR/snapshot"
  [ -d "$CASE_DIR/snapshot/src" ] || fail "missing generated output/src: $fixture"
  check_snapshot_files "$CASE_DIR/snapshot" "$paths" generated
  diff -ru "$FD/snapshot" "$CASE_DIR/snapshot" || fail "snapshot mismatch: $fixture"
  PASS=$((PASS + 1))
  echo "PASS: exact documents, key symbol, clean lint and strict snapshot"
done
echo "E2E: $PASS passed, 0 failed out of ${#cases[@]} checks"
