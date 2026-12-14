#!/bin/sh
set -eu
export XDG_DATA_HOME="$(mktemp -d)"
echo "Screenshots in $XDG_DATA_HOME"
godot --audio-driver Dummy -s tests/layout.gd
