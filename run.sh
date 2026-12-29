#!/usr/bin/env bash
set -Eeuo pipefail
CONFIG_PATH=${CONFIG_PATH:-/data/options.json}
CHILD_PID=''
STOPPING=0
log() { printf '[newt] %s\n' "$*"; }
err() { printf '[newt] ERROR: %s\n' "$*" >&2; }
shutdown() {
  (( STOPPING == 0 )) || return 0
  STOPPING=1
  if [[ -n "$CHILD_PID" ]]; then kill -TERM "$CHILD_PID" 2>/dev/null || true; fi
}
trap shutdown TERM INT
[[ -r "$CONFIG_PATH" ]] || { err 'Missing options.json'; exit 1; }
if ! jq -e 'type=="object" and (.PANGOLIN_ENDPOINT|type=="string" and length>0) and (.NEWT_ID|type=="string" and length>0) and (.NEWT_SECRET|type=="string" and length>0) and ((.custom_env_vars//[])|type=="array" and all(.[];type=="string" and test("^[A-Z_][A-Z0-9_]*=.+$")))' "$CONFIG_PATH" >/dev/null 2>&1; then
  err 'Invalid configuration'; exit 1
fi
endpoint=$(jq -r '.PANGOLIN_ENDPOINT' "$CONFIG_PATH")
id=$(jq -r '.NEWT_ID' "$CONFIG_PATH")
secret=$(jq -r '.NEWT_SECRET' "$CONFIG_PATH")
[[ "$endpoint" != 'https://example.com' && "$id" != 'your_newt_id' && "$secret" != 'your_newt_secret' ]] || { err 'Placeholder credentials'; exit 1; }
[[ "$endpoint" =~ ^https?://[^/@[:space:]?#]+(:[0-9]+)?(/[^[:space:]?#]*)?$ ]] || { err 'Invalid endpoint'; exit 1; }
for val in "$id" "$secret"; do [[ "$val" != *[$'\r\n\t']* ]] || { err 'Invalid credentials'; exit 1; }; done
# Validate variable names before exporting. Never evaluate values as shell code.
declare -A seen=()
while IFS= read -r entry || [[ -n "$entry" ]]; do
  [[ -n "$entry" ]] || continue
  name=${entry%%=*}
  case "$name" in PATH|IFS|HOME|ENV|BASH_ENV|SHELLOPTS|BASHOPTS|LD_*|S6_*|SUPERVISOR_*|PANGOLIN_*|NEWT_*) err "Reserved environment variable: $name"; exit 1;; esac
  if [[ -v seen[$name] ]]; then err "Duplicate environment variable: $name"; exit 1; fi
  seen[$name]=1
  export "$entry"
done < <(jq -r '.custom_env_vars // [] | .[]' "$CONFIG_PATH")
log 'Starting Pangolin site connector; process supervision only.'
retry=5
while (( STOPPING == 0 )); do
  started=$SECONDS
  /usr/bin/pangolin up site --endpoint "$endpoint" --id "$id" --secret "$secret" --interface newt --interface-main newt &
  CHILD_PID=$!
  # wait is interruptible by SIGTERM; trap forwards termination to Pangolin.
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
