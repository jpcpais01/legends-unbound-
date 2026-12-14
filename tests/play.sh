#!/bin/sh
set -eu
export XDG_DATA_HOME="$(mktemp -d)"
godot --headless --audio-driver Dummy -s tests/play.gd
