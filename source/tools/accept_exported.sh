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
mkdir -p "$tmp"/{data,config,cache,project/tests}
logs=${ROOFLINE_ACCEPT_LOG_DIR:-"$tmp"}
mkdir -p "$logs"
logs="$(cd "$logs"; pwd -P)"
# QA harness stays outside the shipped PCK. res://tests inheritance resolves
# in this fresh project; production resources resolve only from the PCK.
cp "$here/../tests/"*.gd "$tmp/project/tests/"
runner="$tmp/project/tests"
exe="$(cd "$(dirname "$1")" && pwd -P)/$(basename "$1")"
python3 "$here/verify_windows_build.py" "$exe"
native=${ROOFLINE_NATIVE_ACCEPT:-0}
if [[ "$native" != 0 && "$native" != 1 ]]; then
  echo 'ROOFLINE_NATIVE_ACCEPT must be 0 or 1.' >&2
  exit 2
fi
native_resolution=${ROOFLINE_NATIVE_RESOLUTION:-800x450}
if [[ "$native" == 1 && ! "$native_resolution" =~ ^[1-9][0-9]{2,3}x[1-9][0-9]{2,3}$ ]]; then
  echo 'ROOFLINE_NATIVE_RESOLUTION must be WIDTHxHEIGHT (e.g. 1280x720).' >&2
  exit 2
fi
tests=(beta_integration beta23_clearhud beta23_progress beta2_dynamics beta_wayfinding beta_timing beta_controls beta_display d2_echo_visual d2_input_stress beta_mode_soak motion_d2 motion_d2_camera d2_campaign d2_campaign_drive beta_campaign beta_campaign_drive dispatch dispatch_drive escape_lifecycle escape_stream escape_drive beta3_polish beta3_coastal_details beta3_city beta3_runner beta3_runner_contact beta3_escape_art v6_skin v6_skin_contact v6_skin_wings v6_cast v63_menu v64_cover_art
  v64_openstory v64_box_shapes v64_urban_sections v64_recovery_clearance v64_first_contact v64_arrival v64_district_cycles v64_district_footholds v64_running_foothold v64_load_cancel v64_travel_focus v64_warm_queue v64_atlas_layers v64_atlas_index v64_atlas_keyboard v64_atlas_sessions v64_atlas_goal_center v64_compass_access v64_grab_priority v64_journal v64_street_notes v64_courtyard v64_delivery_resume v64_dispatch v64_courier_marks v64_ward_case v64_ward_receipt v64_save_turnover
  v64_market_story v64_market_trials v64_market_delivery v64_market_banks v64_market_envelope v64_market_plates v64_market_routes v64_market_ropeway v64_market_streets v64_market_walk v64_market_orchard v64_market_salt v64_market_salthall v64_market_umbrella v64_market_porcelain v64_market_porcelain_wind v64_market_porcelain_entry v64_market_porcelain_sound v64_market_potter v64_market_potter_view v64_market_north_lock v64_market_morning v64_market_window v64_market_recovery v64_market_rush v64_market_shuttle
  v64_harbor_case v64_harbor_walk v64_harbor_dock v64_harbor_sounding v64_harbor_leaves v64_harbor_wind v64_harbor_wells v64_harbor_filter v64_harbor_girders v64_harbor_winch v64_harbor_caisson v64_harbor_lantern v64_harbor_glass v64_station_walk v64_station_chain v64_station_terrace v64_station_belt v64_station_arcade v64_station_abutment v64_station_rain
  v64_paper_log v64_paper_motor v64_order_entrances v64_carry_art v64_carry_play v64_receipt v64_receipt_live v64_workwear v64_faces v64_entrance_photo v64_photo_notes v64_softlight v64_cameos v64_viewfinder v64_portrait_path v64_mark_release v64_counter_pair v64_archive v64_home_replies v64_after_rain
  v64_ambience v64_responses v64_signal_tail v64_district_foley v64_glide_foley v64_place_ears v64_place_world v64_vista_film v64_sky_switch v64_story_settings_copy v64_film_mode_return v64_firstperson_film_read v64_film_airborne_settings v64_glide v64_glide_lens v64_glide_space v64_glide_links v64_glide_pause v64_glide_basket v64_glide_moving v64_glide_crown v64_glide_courier v64_glide_trim v64_fold_hold v64_three_winds v64_swallow v64_sill v64_vista v64_vista_flight v64_vista_banks v64_kite_line v64_diner_lens_entry)
if [[ "$native" == 1 ]]; then
  tests=(v64_cover_art v64_atlas_keyboard v64_atlas_sessions v64_atlas_goal_center v64_window_journal v64_load_cancel v64_travel_focus v64_warm_queue v64_shelf_warm_live v64_place_ears)
fi
if [[ -n ${ROOFLINE_EXPORT_TESTS:-} ]]; then
  read -ra tests <<< "$ROOFLINE_EXPORT_TESTS"
fi
bad=()
passed=0
session_profile=""
# Split only independent headless jobs. Multi-process saved-game stories
# count as a single slot so their stages always use the same profile.
shard="${ROOFLINE_ACCEPT_SHARD:-1/1}"
if [[ ! "$shard" =~ ^([1-8])/([1-8])$ ]]; then
  echo 'ROOFLINE_ACCEPT_SHARD must be i/n with 1 <= i <= n <= 8.' >&2
  exit 2
fi
shard_index="${BASH_REMATCH[1]}"
shard_count="${BASH_REMATCH[2]}"
if ((shard_index > shard_count || (native == 1 && shard_count != 1))); then
  echo 'Shard index out of range, or attempted to shard native graphics.' >&2
  exit 2
fi
ordinal=0
selected=1
plan_only="${ROOFLINE_ACCEPT_PLAN_ONLY:-0}"
if [[ "$plan_only" != 0 && "$plan_only" != 1 ]]; then
  echo 'ROOFLINE_ACCEPT_PLAN_ONLY must be 0 or 1.' >&2; exit 2
fi
next_slot() {
  ((++ordinal))
  selected=0
  if (((ordinal-1)%shard_count+1 == shard_index)); then selected=1; fi
  return 0
}
limit="${ROOFLINE_CASE_TIMEOUT:-240}"
[[ "$limit" =~ ^[1-9][0-9]*$ ]] || { echo 'ROOFLINE_CASE_TIMEOUT must be seconds.' >&2; exit 2; }
timed=()
if command -v timeout >/dev/null 2>&1; then
  timed=(timeout --foreground --kill-after=8s "${limit}s")
fi
run_case() {
  local label=$1 script=$2 fps=$3
  shift 3
  if [[ -z "$session_profile" ]]; then next_slot; fi
  ((selected)) || return 0
  if [[ "$plan_only" == 1 ]]; then
    printf 'PLAN %s %s %s %s\n' "$label" "$script" "$fps" "${session_profile##*/}"
    return 0
  fi
  # Isolate each process: no case can accidentally depend on a save/config
  # left behind by another. Existing deliberate save/reload tests share their own profile.
  local profile="${session_profile:-$tmp/profiles/$label}"
  mkdir -p "$profile"/{data,config,cache}
  if [[ ! "$script" =~ ^[a-zA-Z0-9_]+$ || ! -f "$runner/$script.gd" ]]; then
    printf 'Missing acceptance script: %s\n' "$script" >&2
    bad+=("$label")
    return
  fi
  local log="$logs/$label.log"
  local display_flags=(--headless --fixed-fps "$fps")
  if [[ "$native" == 1 ]]; then
    display_flags=(--audio-driver Dummy --resolution "$native_resolution" --max-fps 60)
  fi
  if (export XDG_DATA_HOME="$profile/data" XDG_CONFIG_HOME="$profile/config" XDG_CACHE_HOME="$profile/cache"
      if [[ "$native" == 1 ]]; then
        export ROOFLINE_ASYNC_DISTRICT=1 ROOFLINE_DRAW_BEFORE_EXIT=1
      fi
      "${timed[@]}" "$godot" "${display_flags[@]}" --path "$tmp/project" --main-pack "$exe" \
        --script "$runner/$script.gd" "$@") 2>&1 | tee "$log" &&
      ! grep -Eq 'SCRIPT ERROR|^ERROR:|Parse Error|SHADER ERROR' "$log"; then
    ((passed+=1))
  else
    bad+=("$label")
  fi
}
run_profile_sequence() {
  local script=$1 stage
  shift
  next_slot
  ((selected)) || return 0
  local session_profile="$tmp/profile_sequences/$script"
  local -x YH_PROFILE_PROBE="${BASHPID}${RANDOM}"
  for stage in "$@"; do
    run_case "${script}_${stage}" "$script" 60 -- "$stage"
  done
}
for test in "${tests[@]}"; do
  # Only simple script names are accepted; also keep log paths inside the selected directory.
  [[ "$test" =~ ^[a-zA-Z0-9_]+$ ]] || { printf 'Invalid acceptance script name: %s\n' "$test" >&2; exit 2; }
  run_case "$test" "$test" 60
done
if [[ -z ${ROOFLINE_EXPORT_TESTS:-} && "$native" == 1 ]]; then
  run_case v64_viewfinder_framing v64_portrait_path 60 -- framing
fi
if [[ -z ${ROOFLINE_EXPORT_TESTS:-} && "$native" == 0 ]]; then
  run_case beta_timing_240 beta_timing 240
  if [[ "$plan_only" != 1 ]] && ((selected)) && ! grep -q '^BETA_TIMING_FAILURES=0$' "$logs/beta_timing_240.log"; then
    bad+=(beta_timing_240_missing_assertion)
  fi
  run_case beta_campaign_advanced beta_campaign_drive 60 -- --from-gates --early --collect-all
  run_case escape_storm escape_drive 60 -- --goal=5300 --route=387602 --gale --premium
  run_case d2_alternate d2_campaign_drive 60 -- --alternate --collect-all
  run_case v64_glide_links_30 v64_glide_links 30
  run_case v64_glide_links_144 v64_glide_links 144
  run_case v64_glide_trim_30 v64_glide_trim 30
  run_case v64_glide_trim_144 v64_glide_trim 144
  run_case v64_double_wind v64_double_wind 60 -- stress
  run_case v64_span_basket v64_span_basket 60 -- stress
  run_case v64_market_umbrella_upper v64_market_umbrella 60 -- upper
  run_case v64_market_rush_valve v64_market_rush 60 -- valve
  run_case v64_market_cross_banks v64_market_traverse 60 -- cut
  run_case v64_harbor_case_leaves v64_harbor_case 60 -- leaves
  run_case v64_harbor_case_inner_fields v64_harbor_case 60 -- vents
  run_case v64_station_clinic_replay v64_station_walk 60 -- clinic
  run_case v64_station_belt_cold v64_station_belt 60 -- cold
  run_case v64_station_belt_recover v64_station_belt 60 -- recover still
  run_case v64_station_belt_west v64_station_belt 60 -- west
  run_case v64_station_belt_east v64_station_belt 60 -- east
  run_case v64_station_arcade_back v64_station_arcade 60 -- walk back
  run_case v64_station_arcade_powered v64_station_arcade 60 -- powered
  run_case v64_market_potter_first v64_market_potter 60 -- first
  run_case v64_market_potter_guards v64_market_potter 60 -- guards
  run_case v64_market_potter_again v64_market_potter 60 -- again
  # Main story through all three real district entries and homecoming.
  run_case v64_last_post_harbor_first v64_last_post 60 -- home
  run_case v64_last_post_station_first v64_last_post 60 -- stationfirst home
  run_case v64_postcards_station_first v64_postcards 60 -- stationfirst
  run_case v64_market_north_lock_alt v64_market_north_lock 60 -- alt
  run_case v64_market_window_low v64_market_window 60 -- low
  run_case v64_grab_priority_remap v64_grab_priority 144 -- remap idle
  run_case v64_grab_pump_delivery v64_grab_pump 60 -- request short deliver
  run_case v64_ward_case_east v64_ward_case 60 -- east
  run_case v64_ward_receipt_reverse v64_ward_receipt 60 -- reverse still
  run_case v64_signal_tail_hold v64_signal_tail 60 -- hold mute
  run_case v64_signal_tail_cancel v64_signal_tail 60 -- cancel
  run_case v64_wing_tuck v64_wing_tuck 60 -- stress
  run_case v64_sill_recovery v64_sill 60 -- stress
  for fps in 30 60 144; do
    run_case "v64_glide_hands_$fps" v64_glide_hands "$fps"
    run_case "v64_wing_sill_$fps" v64_wing_sill "$fps"
    run_case "v64_glide_reopen_$fps" v64_glide_reopen "$fps"
  done
  run_case v64_glide_reopen_route v64_glide_reopen_route 60
  run_case v64_glide_carrier_30 v64_glide_carrier 30
  run_case v64_glide_carrier_60 v64_glide_carrier 60
  run_case v64_glide_carrier_144 v64_glide_carrier 144
  run_case v64_glide_postal_remap v64_glide_postal 60 -- remap
  run_case v64_glide_postal_return v64_glide_postal 144 -- revisit
  run_case v64_glide_postal_still v64_glide_postal 30 -- toggle still
  run_case v64_glide_eye v64_glide_eye 60
  run_case v64_glide_eye_switch v64_glide_eye_switch 144
  run_case v64_glide_follow v64_glide_follow 60
  run_case v64_glide_follow_views_still v64_glide_follow 144 -- views still
  run_case v64_glide_follow_reset v64_glide_follow_reset 60
  run_case v64_glide_dolly_60 v64_glide_dolly 60
  run_case v64_glide_dolly_144 v64_glide_dolly 144
  run_case v64_glide_countersteer_144 v64_glide_countersteer 144
  run_case v64_glide_countersteer_still v64_glide_countersteer 144 -- still
  run_case v64_glide_suspend_144 v64_glide_suspend 144
  run_case v64_harbor_glass_low_return v64_harbor_glass 60 -- lean quiet_exit
  run_profile_sequence v64_paper_profile write read check
  run_profile_sequence v64_correspondence 0 1 2
  run_profile_sequence v64_dispatch_profile 0 1 2 3 4 5 6 7
fi
printf 'Headless/native acceptance plan: shard %s, %d ordered slots.\n' "$shard" "$ordinal"
if [[ "$plan_only" == 1 ]]; then
  printf 'Acceptance plan only: no cases ran.\n'
  exit 0
fi
if ((${#bad[@]})); then
  printf 'Exported V6.4 acceptance: %d passed, failures: %s\n' "$passed" "${bad[*]}" >&2
  exit 1
fi
printf 'Exported V6.4 acceptance: %d passed.\n' "$passed"
