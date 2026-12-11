#!/usr/bin/env bash
# Runs CI's play-tests several at a time (CI): the test list comes in on stdin, written just like
# plain sequential steps:  timeout 300s godot ... 2>&1 | tee test-x.log  then  grep -q 'TEST PASSED' test-x.log
#  1. collect: the list runs with `timeout` and `tee` standing in, so it only writes down every test
#     (its time limit, its command and its log file);
#  2. run: the tests run JOBS at a time, each with its own fresh user:// folder;
#  3. check: the list runs once more, with `timeout` and `tee` doing nothing, so its own greps check
#     every log exactly as before (any failed check fails the step).
set -euo pipefail
JOBS="${JOBS:-$(nproc)}"
WORK="${RUNNER_TEMP:-/tmp}/ci_parallel"
rm -rf "$WORK"; mkdir -p "$WORK/xdg"
cat > "$WORK/tests.sh"
Q="$WORK/queue"; : > "$Q"
# 1. collect
(
	timeout() { local t="$1"; shift; printf '%s\t' "$t"; printf '%q ' "$@"; }
	tee() { printf '%s\t%s\n' "$1" "$(cat)" >> "$Q"; }
	grep() { return 0; }
	set +e
	source "$WORK/tests.sh"
) > /dev/null
echo "== $(wc -l < "$Q") play-tests, $JOBS at a time"
# 2. run
run_one() {
	local n="$1" log t cmd
	IFS=$'\t' read -r log t cmd < <(sed -n "${n}p" "$Q")
	mkdir -p "$WORK/xdg/$n"
	local s=$SECONDS
	XDG_DATA_HOME="$WORK/xdg/$n" eval "timeout $t $cmd" > "$log" 2>&1 || true
	rm -rf "$WORK/xdg/$n"
	if command grep -q 'TEST PASSED' "$log"; then
		echo "ok   $log ($((SECONDS - s)) s)"
	else
		echo "FAIL $log ($((SECONDS - s)) s)"; tail -n 15 "$log" | sed 's/^/     /'
	fi
}
export -f run_one; export Q WORK
seq 1 "$(wc -l < "$Q")" | xargs -P "$JOBS" -I{} bash -c 'run_one {}'
# 3. check
timeout() { :; }
tee() { cat > /dev/null; }
source "$WORK/tests.sh"
echo "== all play-tests passed"
