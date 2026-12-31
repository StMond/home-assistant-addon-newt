#!/command/with-contenv bashio
set -Eeuo pipefail
CHILD_PID=''
STOPPING=0
log() { printf '[pangolin] %s\n' "$*"; }
err() { printf '[pangolin] ERROR: %s\n' "$*" >&2; }
shutdown() {
  (( STOPPING == 0 )) || return 0
  STOPPING=1
  if [[ -n "$CHILD_PID" ]]; then kill -TERM "$CHILD_PID" 2>/dev/null || true; fi
}
trap shutdown TERM INT

# Bashio reads configuration from the Supervisor's own-app options endpoint.
bashio::config.require 'PANGOLIN_ENDPOINT'
bashio::config.require 'NEWT_ID'
bashio::config.require 'NEWT_SECRET'
endpoint=$(bashio::config 'PANGOLIN_ENDPOINT')
id=$(bashio::config 'NEWT_ID')
secret=$(bashio::config 'NEWT_SECRET')
[[ "$endpoint" != 'https://example.com' && "$id" != 'your_newt_id' && "$secret" != 'your_newt_secret' ]] || { err 'Placeholder credentials'; exit 1; }
[[ "$endpoint" =~ ^https?://[^/@[:space:]?#]+(:[0-9]+)?(/[^[:space:]?#]*)?$ ]] || { err 'Invalid endpoint'; exit 1; }
for val in "$id" "$secret"; do [[ "$val" != *[$'\r\n\t']* ]] || { err 'Invalid credentials'; exit 1; }; done

# Bashio returns array items separated by newlines; do not log their values.
# Read in the current shell so exported variables reach the Pangolin child.
declare -A seen=()
while IFS= read -r entry || [[ -n "$entry" ]]; do
  [[ -n "$entry" ]] || continue
  [[ "$entry" =~ ^[A-Z_][A-Z0-9_]*=.+$ ]] || { err 'Invalid custom environment variable'; exit 1; }
  name=${entry%%=*}
  case "$name" in PATH|IFS|HOME|ENV|BASH_ENV|SHELLOPTS|BASHOPTS|LD_*|S6_*|SUPERVISOR_*|PANGOLIN_*|NEWT_*|OLM_*) err "Reserved environment variable: $name"; exit 1;; esac
  if [[ -v seen[$name] ]]; then err "Duplicate environment variable: $name"; exit 1; fi
  seen[$name]=1
  export "$entry"
done < <(bashio::config 'custom_env_vars' '')

log 'Starting newt connector; process supervision only.'
retry=5
while (( STOPPING == 0 )); do
  started=$SECONDS
  /usr/bin/pangolin up site --endpoint "$endpoint" --id "$id" --secret "$secret" --interface newt --interface-main newt &
  CHILD_PID=$!
  status=0
  if wait "$CHILD_PID"; then status=0; else status=$?; fi
  if (( STOPPING == 1 )); then
    wait "$CHILD_PID" 2>/dev/null || true
    CHILD_PID=''
    break
  fi
  CHILD_PID=''
  elapsed=$((SECONDS-started))
  if (( elapsed >= 300 )); then retry=5; fi
  log "Pangolin exited (status $status, uptime ${elapsed}s); restarting in ${retry}s."
  sleep "$retry" & wait $! || true
  (( STOPPING == 0 )) || break
  retry=$((retry*2)); (( retry<=60 )) || retry=60
done
log 'Stopped.'
