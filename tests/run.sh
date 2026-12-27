#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export STARFALL_TEST=1
for name in geometry motion cloth strides edge duels reversal spacing ranks skirmish bind unsent hunt silk parry firebird feedback renown footing passages bestiary descent arts blessings threshold encounters omens crown controls orders pad thumbs haptics lessons journal treasure rites ambience treads undergrowth atlas fieldbook rehearsal elegy sound bellwater lumen wreck wardrobe armory journey dispatch post relax letters dance arrival; do
    export XDG_DATA_HOME="$(mktemp -d)"
    log="$XDG_DATA_HOME/check.log"
    # Longer checks play full exchanges, interrupted meetings or the whole route.
    limit=35
    case "$name" in rehearsal|unsent|journey|lumen|armory) limit=90 ;; esac
    timeout "$limit" godot --headless --audio-driver Dummy --script "tests/$name.gd" 2>&1 | tee "$log"
    if grep -Eq 'ERROR|FAILED|Assertion failed' "$log"; then exit 1; fi
done
