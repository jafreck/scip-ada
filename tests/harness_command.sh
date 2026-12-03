#!/bin/bash
# Controlled failures for regression_test.sh; ordinary commands use real scip.
set -euo pipefail
case "${SCIP_ADA_TEST_MODE:?}:$1" in
  no-index:index) exit 0 ;;
  lint-status:lint) exit 1 ;;
  lint-output:lint) echo "intentional lint diagnostic"; exit 0 ;;
  metadata-only:print) echo '{"metadata":{},"documents":[]}'; exit 0 ;;
  snapshot-no-output:snapshot) exit 0 ;;
  snapshot-no-src:snapshot|snapshot-mismatch:snapshot|snapshot-empty-src:snapshot|snapshot-empty-file:snapshot)
    while [ "$#" -gt 0 ]; do
      if [ "$1" = "--to" ]; then
        if [ "$SCIP_ADA_TEST_MODE" = "snapshot-no-src" ]; then
          mkdir -p "$2/not-src"
        elif [ "$SCIP_ADA_TEST_MODE" = "snapshot-empty-src" ]; then
          mkdir -p "$2/src"
        elif [ "$SCIP_ADA_TEST_MODE" = "snapshot-empty-file" ]; then
          mkdir -p "$2/src"
          : > "$2/src/hello.adb"
        else
          mkdir -p "$2/src"
          printf 'intentional mismatch\n' > "$2/src/hello.adb"
        fi
        exit 0
      fi
      shift
    done
    echo "missing --to in harness test" >&2
    exit 2 ;;
esac
exec "${SCIP_ADA_TEST_REAL_SCIP:?}" "$@"
