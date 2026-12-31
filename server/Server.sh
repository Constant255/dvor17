#!/bin/sh
# Usage: ./Server.sh coop school 27717 4 15
set -eu
cd "$(dirname "$0")"
mode=${1:-coop}
map=${2:-yard}
port=${3:-27717}
players=${4:-4}
limit=${5:-15}
bind=${DVOR_BIND:-'*'}
printf 'Dvor 17 | %s | %s | UDP %s | %s players\n' "$mode" "$map" "$port" "$players"
set -- --server "--mode=$mode" "--map=$map" "--port=$port" "--players=$players" "--limit=$limit" "--bind=$bind"
if [ -f ./Dvor17.x86_64 ] && [ -f ./Dvor17.pck ]; then
 exec ./Dvor17.x86_64 --headless -- "$@"
elif [ -f ../lin/Dvor17.x86_64 ] && [ -f ../lin/Dvor17.pck ]; then
 exec ../lin/Dvor17.x86_64 --headless -- "$@"
elif [ -f ../game/project.godot ] && command -v godot >/dev/null; then
 godot --headless --path ../game --import
 exec godot --headless --path ../game -- "$@"
fi
echo 'Need Dvor17.x86_64 + Dvor17.pck, or Godot 4.8 and the source project.' >&2
exit 1
