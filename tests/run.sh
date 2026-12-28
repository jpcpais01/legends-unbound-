#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export STARFALL_TEST=1
for name in geometry dispatch motion cloth strides kinematics interruptions edge duels reversal spacing ranks skirmish bind unsent hunt silk parry firebird feedback renown footing passages bestiary harness rigging pinions descent arts blessings threshold encounters omens crown quiver controls orders pad thumbs haptics lessons journal treasure rites ambience treads undergrowth atlas fieldbook rehearsal elegy sound bellwater reflection lumen wreck wardrobe armory turntable journey post relax letters dance arrival expedition; do
    printf '\nChecking %s\n' "$name"
    XDG_DATA_HOME="$(mktemp -d)"
    export XDG_DATA_HOME
    log="$XDG_DATA_HOME/check.log"
    # Longer checks play full exchanges, interrupted meetings or the whole route.
    limit=35
    case "$name" in
        duels|bind|rehearsal|unsent|journey|lumen|armory|reflection) limit=90 ;;
        expedition) limit=180 ;;
    esac
    # Let automated captures and slower machines share the runner. This
    # changes the wall-clock guard only. Simulation ticks stay unchanged.
    limit=${STARFALL_TEST_TIMEOUT:-$limit}
    timeout "$limit" godot --headless --audio-driver Dummy --script "tests/$name.gd" 2>&1 | tee "$log" || {
        status=$?
        printf '%s exited with status %d (timeout %ss). See %s\n' "$name" "$status" "$limit" "$log" >&2
        exit "$status"
    }
    if grep -Eq 'ERROR|FAILED|Assertion failed' "$log"; then exit 1; fi
done
