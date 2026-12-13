#!/usr/bin/env bash
# Headless regression and scripted player-input playthroughs. Run from the
# source ZIP with ordinary Godot 4.5.1; no accounts, plugins or saves required.
set -euo pipefail
cd "$(dirname "$0")/.."
godot=${GODOT:-godot}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export XDG_DATA_HOME="$tmp/data" XDG_CONFIG_HOME="$tmp/config" XDG_CACHE_HOME="$tmp/cache"
mkdir -p "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
function checked() {
  local label=$1
  shift
  printf '\n=== %s ===\n' "$label"
  "$godot" "$@" 2>&1 | tee "$tmp/$label.log"
  if grep -Eq 'SCRIPT ERROR|Parse Error|SHADER ERROR|ERROR:' "$tmp/$label.log"; then
    echo "Errors during $label." >&2
    exit 1
  fi
}
if [[ ${ROOFLINE_SKIP_IMPORT:-0} != 1 ]]; then
  checked import --headless --editor --path . --import
fi
tests=(player_validation traversal integration modes city_routes_driven route_drive first_steps
       settings_validation keybindings graphics_profile atmosphere motion_v3 motion_v4 motion_v41 motion_v42
       quay_glass rift_routes summit campaign campaign_drive relay campaign_grade industrial expedition campaign_v4
       beta_integration beta23_clearhud beta23_progress beta2_dynamics beta_wayfinding beta_timing beta_controls beta_display d2_echo_visual d2_input_stress beta_mode_soak motion_d2 motion_d2_camera d2_campaign d2_campaign_drive beta_campaign beta_campaign_drive dispatch dispatch_drive escape_lifecycle escape_stream escape_drive beta3_polish beta3_coastal_details beta3_city beta3_runner beta3_runner_contact beta3_escape_art v6_foundation v6_entrypoints v6_skin v6_skin_story v6_skin_contact v6_skin_wings v6_cast v6_district_contract v6_story_progress v6_story_run)
if [[ -n ${ROOFLINE_TESTS:-} ]]; then
  read -ra tests <<< "$ROOFLINE_TESTS"
fi
for test in "${tests[@]}"; do
  test -f "tests/$test.gd"
  checked "$test" --headless --path . --fixed-fps 60 --script "tests/$test.gd"
done
if [[ -z ${ROOFLINE_TESTS:-} ]]; then
  checked v6_story_east --headless --path . --fixed-fps 60 --script "tests/v6_story_run.gd" -- --east
  checked beta_timing_240 --headless --path . --fixed-fps 240 --script "tests/beta_timing.gd"
  checked beta_campaign_advanced --headless --path . --fixed-fps 60 --script "tests/beta_campaign_drive.gd" -- --from-gates --early --collect-all
  checked escape_storm --headless --path . --fixed-fps 60 --script "tests/escape_drive.gd" -- --goal=5300 --route=387602 --gale --premium
  checked d2_alternate --headless --path . --fixed-fps 60 --script "tests/d2_campaign_drive.gd" -- --alternate --collect-all
fi
printf '\n%s headless regression scripts passed.\n' "${#tests[@]}"
