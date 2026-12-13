#!/usr/bin/env bash
# Exercise the exact game data embedded in the Windows release. This is not
# a substitute for launching the EXE on a Windows GPU/driver.
set -euo pipefail
here="$(cd "$(dirname "$0")"; pwd -P)"
if [[ $# != 1 ]]; then
  echo "Usage: GODOT=/path/to/godot bash $0 /path/to/Roofline.exe" >&2
  exit 2
fi
godot=${GODOT:-godot}
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp"/{data,config,cache,project}
export XDG_DATA_HOME="$tmp/data" XDG_CONFIG_HOME="$tmp/config" XDG_CACHE_HOME="$tmp/cache"
python3 "$here/verify_windows_build.py" "$1" --extract "$tmp/Roofline.pck"
tests=(beta_integration beta23_clearhud beta23_progress beta2_dynamics beta_wayfinding beta_timing beta_controls beta_display d2_echo_visual d2_input_stress beta_mode_soak motion_d2 motion_d2_camera d2_campaign d2_campaign_drive beta_campaign beta_campaign_drive dispatch dispatch_drive escape_lifecycle escape_stream escape_drive beta3_polish beta3_coastal_details beta3_city beta3_runner beta3_runner_contact beta3_escape_art v6_foundation v6_entrypoints v6_skin v6_skin_story v6_skin_contact v6_skin_wings v6_cast v6_district_contract v6_story_progress v6_story_run)
if [[ -n ${ROOFLINE_EXPORT_TESTS:-} ]]; then
  read -ra tests <<< "$ROOFLINE_EXPORT_TESTS"
fi
for test in "${tests[@]}"; do
  cp "$here/../tests/$test.gd" "$tmp/$test.gd"
  "$godot" --headless --path "$tmp/project" --main-pack "$tmp/Roofline.pck" --fixed-fps 60 --script "$tmp/$test.gd" 2>&1 | tee "$tmp/$test.log"
  if grep -Eq 'SCRIPT ERROR|^ERROR:|Parse Error|SHADER ERROR' "$tmp/$test.log"; then
    exit 1
  fi
done
if [[ -z ${ROOFLINE_EXPORT_TESTS:-} ]]; then
  "$godot" --headless --path "$tmp/project" --main-pack "$tmp/Roofline.pck" --fixed-fps 240 \
    --script "$tmp/beta_timing.gd" 2>&1 | tee "$tmp/beta_timing_240.log"
  grep -q '^BETA_TIMING_FAILURES=0$' "$tmp/beta_timing_240.log"
  for spec in beta_campaign_advanced escape_storm; do
    args=(--from-gates --early --collect-all)
    script=beta_campaign_drive
    if [[ "$spec" == escape_storm ]]; then script=escape_drive; args=(--goal=5300 --route=387602 --gale --premium); fi
    "$godot" --headless --path "$tmp/project" --main-pack "$tmp/Roofline.pck" --fixed-fps 60 \
      --script "$tmp/$script.gd" -- "${args[@]}" 2>&1 | tee "$tmp/$spec.log"
    if grep -Eq 'SCRIPT ERROR|^ERROR:|Parse Error|SHADER ERROR' "$tmp/$spec.log"; then exit 1; fi
  done
  "$godot" --headless --path "$tmp/project" --main-pack "$tmp/Roofline.pck" --fixed-fps 60 \
    --script "$tmp/d2_campaign_drive.gd" -- --alternate --collect-all 2>&1 | tee "$tmp/d2_alternate.log"
  if grep -Eq 'SCRIPT ERROR|^ERROR:|Parse Error|SHADER ERROR' "$tmp/d2_alternate.log"; then exit 1; fi
fi
printf 'Exported V6 acceptance passed.\n' 
