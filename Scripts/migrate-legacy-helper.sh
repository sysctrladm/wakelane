#!/bin/bash
# One-time migration from Wakelane 0.2.x. Run before replacing the old app.
# Only built-in macOS tools; no arbitrary root commands or security bypasses.
set -euo pipefail
export LC_ALL=C LANG=C
[[ "$(uname -s)" == Darwin ]] || { echo 'This migration must run on the Mac that used Wakelane 0.2.x.' >&2; exit 1; }
label='ir.rootprompt.wakelane.helper'
service="system/$label"
dir='/var/db/ir.rootprompt.wakelane'
journal="$dir/restore-sleep"
fail() { printf 'STOP: %s\nDo not replace the old app until this is resolved.\n' "$*" >&2; exit 1; }
process_absent() {
  local rc
  if /usr/bin/pgrep -x "$1" >/dev/null; then return 1; else rc=$?; fi
  [[ "$rc" == 1 ]]
}
process_absent Wakelane || fail 'End the session and quit Wakelane completely first.'
printf '%s\n' 'This will disable and unload ONLY the legacy Wakelane root daemon.' \
  'It restores normal sleep only if the legacy recovery journal proves ownership.'
read -r -p 'Continue? [y/N] ' answer
[[ "$answer" == y || "$answer" == Y ]] || { echo 'No changes made.'; exit 0; }
/usr/bin/sudo -v
# Persistently disable the exact label before unloading to prevent KeepAlive restarts.
/usr/bin/sudo /bin/launchctl disable "$service" || fail 'Could not disable the legacy daemon.'
disabled=$(/usr/bin/sudo /bin/launchctl print-disabled system) || fail 'Cannot verify disabled services.'
printf '%s\n' "$disabled" | /usr/bin/grep -Eq '"ir\.rootprompt\.wakelane\.helper"[[:space:]]*=>[[:space:]]*(disabled|true)([[:space:],]|$)' || fail 'Legacy daemon disabled status could not be verified.'
if state=$(/usr/bin/sudo /bin/launchctl print "$service" 2>&1); then
  /usr/bin/sudo /bin/launchctl bootout "$service" || fail 'Could not unload legacy daemon.'
else
  printf '%s\n' "$state" | /usr/bin/grep -Eiq 'Could not find service|No such process' || fail "Cannot determine legacy service state: $state"
fi
if state=$(/usr/bin/sudo /bin/launchctl print "$service" 2>&1); then
  fail 'Legacy daemon is still loaded.'
else
  printf '%s\n' "$state" | /usr/bin/grep -Eiq 'Could not find service|No such process' || fail "Cannot verify service removal: $state"
fi
process_absent WakelaneHelper || fail 'A WakelaneHelper process still exists.'
process_absent Wakelane || fail 'Wakelane restarted; quit it and repeat migration.'
# Only the old helper's root-owned, exact-format recovery journal authorizes a write.
# Never reset a global flag that could belong to another application.
if /usr/bin/sudo /bin/test -L "$dir" || /usr/bin/sudo /bin/test -L "$journal"; then
  fail 'Unexpected symbolic link in recovery path.'
fi
if /usr/bin/sudo /bin/test -e "$dir"; then
  /usr/bin/sudo /bin/test -d "$dir" || fail 'Invalid recovery directory.'
  [[ "$(/usr/bin/sudo /usr/bin/stat -f '%u:%Lp' "$dir")" == '0:700' ]] || fail 'Unexpected recovery directory ownership or permissions.'
fi
has_journal=no
if /usr/bin/sudo /bin/test -e "$journal"; then
  /usr/bin/sudo /bin/test -f "$journal" || fail 'Invalid recovery journal.'
  [[ "$(/usr/bin/sudo /usr/bin/stat -f '%u:%Lp' "$journal")" == '0:600' ]] || fail 'Unexpected journal ownership or permissions.'
  [[ "$(/usr/bin/sudo /bin/cat "$journal")" == 'restore-to-zero' ]] || fail 'Unrecognized recovery journal contents.'
  has_journal=yes
fi
read_sleep_flag() {
  local output
  output=$(/usr/bin/pmset -g) || return 1
  # Old helper treated an absent field as normal sleep. Reject malformed or conflicting fields.
  printf '%s\n' "$output" | /usr/bin/awk '
    tolower($1)=="sleepdisabled" || tolower($1)=="disablesleep" {
      if ($2 !~ /^[01]$/ || (seen && $2 != value)) bad=1
      value=$2; seen=1
    }
    END { if (bad) exit 1; print seen ? value : 0 }
  '
}
flag=$(read_sleep_flag) || fail 'Cannot read system sleep setting.'
if [[ "$has_journal" == yes ]]; then
  if [[ "$flag" == 1 ]]; then
    /usr/bin/sudo /usr/bin/pmset -a disablesleep 0 || fail 'Sleep restoration failed; recovery journal retained.'
  fi
  [[ "$(read_sleep_flag)" == 0 ]] || fail 'Sleep restoration not confirmed; recovery journal retained.'
  /usr/bin/sudo /bin/rm "$journal" || fail 'Could not remove the verified recovery journal.'
else
  [[ "$flag" == 0 ]] || fail 'SleepDisabled is active but Wakelane has no recovery journal. Identify the owner before changing it.'
fi
[[ "$(read_sleep_flag)" == 0 ]] || fail 'Normal sleep setting not confirmed.'
process_absent WakelaneHelper || fail 'Legacy helper restarted unexpectedly.'
echo 'Legacy daemon disabled and unloaded; normal sleep verified. You can now replace Wakelane with v0.3.0.'
echo 'A historical Background Items entry may remain in System Settings. Leave it disabled; do not re-enable the old helper.'
