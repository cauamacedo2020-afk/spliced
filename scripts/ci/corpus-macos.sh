#!/usr/bin/env bash
# The corpus on macOS (ci.yml, "The corpus (macOS)"), with the cases that
# fail run again, one at a time.
#
# The hosted macOS runner is a shared VM, and now and then one case fails
# there for a reason that is not the code: wgpu-core 30.0.1 panics on a
# submission index ("If the queue is empty, the current submission index
# ... should be at least the wait submission index"), or an export that
# takes seconds sits until the harness calls it stuck at 300 s. A
# different case each time, and the same case passes on the next run. So
# each case that failed is run again on its own, up to twice, and the
# step is red only if one of them fails all three times. Every retry is
# printed and annotated, so a flaky case stays visible.
#
# Run from src/, by ci.yml as `bash -e ../scripts/ci/corpus-macos.sh`:
# the failures are read from the exit status, so errexit is off here.
# The output goes to nextest-corpus.log, as before, for the annotations.
set +e -uo pipefail

log=nextest-corpus.log
retries=2

cargo test -p concat-corpus 2>&1 | tee "$log"
status=${PIPESTATUS[0]}
[ "$status" -eq 0 ] && exit 0

# The tests libtest lists as failed, by name: "test <name> ... FAILED".
# Read in a loop, not mapfile: the runner's /bin/bash is macOS's 3.2.
failed=()
while IFS= read -r name; do
  failed+=("$name")
done < <(sed -n 's/^test \([^ ]*\) \.\.\. FAILED$/\1/p' "$log" | sort -u)
if [ "${#failed[@]}" -eq 0 ]; then
  # A build error, a crash of the runner itself, or anything else that
  # names no test: nothing to run again.
  exit "$status"
fi

still_failing=()
for name in "${failed[@]}"; do
  passed=0
  for ((attempt = 1; attempt <= retries; attempt++)); do
    echo "::warning title=Corpus retry::${name} failed; running it again on its own (retry ${attempt} of ${retries})"
    echo "corpus retry: ${name}, attempt ${attempt} of ${retries}" | tee -a "$log"
    mark=$(wc -l < "$log")
    cargo test -p concat-corpus "$name" -- --exact 2>&1 | tee -a "$log"
    rerun=${PIPESTATUS[0]}
    # Exit 0 alone is not enough: a filter that matches nothing also
    # exits 0. This rerun's own output has to say the test passed.
    if [ "$rerun" -eq 0 ] && tail -n +"$((mark + 1))" "$log" | grep -qxF "test ${name} ... ok"; then
      passed=1
      break
    fi
  done
  [ "$passed" -eq 1 ] || still_failing+=("$name")
done

if [ "${#still_failing[@]}" -gt 0 ]; then
  echo "Still failing after ${retries} retries: ${still_failing[*]}"
  exit 1
fi
echo "Every corpus test that failed passed when run again: ${failed[*]}"
exit 0
