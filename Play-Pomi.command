#!/bin/zsh
set -e
project_dir="${0:A:h}"
godot_bin="/Applications/Godot.app/Contents/MacOS/Godot"
if [[ ! -x "$godot_bin" ]]; then
  godot_bin="$(command -v godot || command -v godot4 || true)"
fi
if [[ -z "$godot_bin" ]]; then
  echo "Install Godot 4.7.2 in Applications, then reopen this launcher."
  read -k 1
  exit 1
fi
cd "$project_dir"
imported=(.godot/imported/NotoSansSC.ttf-*.fontdata(N))
if (( ${#imported} == 0 )); then
  "$godot_bin" --headless --path "$project_dir" --editor --import --quit
fi
exec "$godot_bin" --path "$project_dir"
