# Newt Add-on 0.25.0-4

Separate Home Assistant app branch. Pangolin CLI 0.25.0 is copied from the official `ghcr.io/fosrl/cli` image pinned to `sha256:8da0af310c59cae3d0d21fc2727e62c431ec30b75a0ae1ef68e7576fe587c562`. The original Home Assistant S6 runtime, configuration option names, TUN, host networking, NET_ADMIN and process-only supervision are retained.

## Upgrade
Replace the contents of the existing `newt` app directory with this archive's `newt/` contents. Keep any existing `icon.png` and `logo.png` from your repository. Ensure `rootfs/` is present in the Docker build context. Rebuild the app.

## Health and restart
Only the child process exit is monitored. Backoff is 5, 10, 20, 40, 60 seconds, resetting after 300 seconds of uptime. No TCP, interface, WebSocket, WireGuard or metrics checks.

## Validation limits
Syntax, YAML and ZIP structure can be checked offline. The official image's internal binary path is located dynamically during the Docker build. Image architecture compatibility, runtime libraries and live connection must be tested on Home Assistant OS. The CLI receives the secret as a command-line argument, visible to sufficiently privileged local processes.

## Configuration
All app options, including custom_env_vars, are read with `bashio::config` through the Supervisor own-app options endpoint. S6 launches the wrapper with `with-contenv` so the Supervisor token is available. No direct jq/options.json parsing is used in run.sh.
