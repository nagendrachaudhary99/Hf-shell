#!/bin/bash
# Run tests for hfsh26 (and other project test suites).
# Invoked from project dirs (e.g. processes-shell) with cwd = that dir.
# Usage: run-tests.sh [-c]   (-c = run all, do not stop on first failure)

STOP_ON_FAIL=1
[[ "$1" == "-c" ]] && STOP_ON_FAIL=0

if ! [[ -x hfsh26 ]]; then
    echo "run-tests.sh: hfsh26 executable not found (run from processes-shell)" 1>&2
    exit 1
fi

mkdir -p tests-out
PASS=0
FAIL=0

for runfile in tests/*.run; do
    [[ -f "$runfile" ]] || continue
    N="${runfile#tests/}"
    N="${N%.run}"
    # Run .pre if present
    if [[ -f "tests/${N}.pre" ]]; then
        bash "tests/${N}.pre" || true
    fi
    # Execute the test command from .run; capture stdout, stderr, exit code
    run_cmd=$(cat "$runfile")
    eval "$run_cmd" > "tests-out/${N}.out" 2> "tests-out/${N}.err"
    got_rc=$?
    echo "$got_rc" > "tests-out/${N}.rc"
    # Expected exit code
    if [[ -f "tests/${N}.rc" ]]; then
        want_rc=$(cat "tests/${N}.rc")
    else
        want_rc=0
    fi
    failed=0
    if [[ "$got_rc" != "$want_rc" ]]; then
        echo "Test ${N}: exit code mismatch (got ${got_rc}, want ${want_rc})"
        failed=1
    fi
    if [[ -f "tests/${N}.out" ]]; then
        if ! diff -q "tests-out/${N}.out" "tests/${N}.out" >/dev/null 2>&1; then
            echo "Test ${N}: stdout mismatch"
            failed=1
        fi
    fi
    if [[ -f "tests/${N}.err" ]]; then
        if ! diff -q "tests-out/${N}.err" "tests/${N}.err" >/dev/null 2>&1; then
            echo "Test ${N}: stderr mismatch"
            failed=1
        fi
    fi
    if [[ -f "tests/${N}.post" ]]; then
        bash "tests/${N}.post" || true
    fi
    if [[ $failed -eq 0 ]]; then
        echo "Test ${N}: PASS"
        ((PASS++)) || true
    else
        echo "Test ${N}: FAIL"
        ((FAIL++)) || true
        [[ $STOP_ON_FAIL -eq 1 ]] && exit 1
    fi
done

echo ""
echo "Total: ${PASS} passed, ${FAIL} failed"
[[ $FAIL -eq 0 ]] && exit 0 || exit 1
