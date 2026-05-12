#!/usr/bin/env sh
set -eu

fail() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

require_file() {
  [ -f "$1" ] || fail "missing file: $1"
}

require_dir() {
  [ -d "$1" ] || fail "missing directory: $1"
}

require_text() {
  file="$1"
  pattern="$2"
  grep -F "$pattern" "$file" >/dev/null 2>&1 || fail "missing text '$pattern' in $file"
}

require_file project.godot
require_text project.godot 'config/name="Legendary Football Manager"'
require_text project.godot 'run/main_scene="res://scenes/ui/game_shell.tscn"'

require_file scenes/ui/main.tscn
require_file scenes/ui/game_shell.tscn
require_file scenes/ui/tactical_lab.tscn
require_file scripts/app/main.gd
require_file scripts/app/game_shell_controller.gd
require_file scripts/app/tactical_lab_controller.gd
require_file scripts/services/game_session.gd
require_file scripts/services/data_repository.gd
require_file scripts/services/save_service.gd
require_file scripts/services/event_bus.gd
require_file scripts/services/tactical_lab_service.gd
require_file tests/run_all.gd

require_dir data/clubs
require_dir data/players
require_dir data/leagues
require_dir data/tactics
require_dir data/events

require_file data/clubs/clubs.json
require_file data/players/players.json
require_file data/leagues/leagues.json
require_file data/tactics/tactics.json
require_file data/events/events.json

printf 'Project skeleton verification passed.\n'
