# Newt Add-on 0.25.0-2

Home Assistant OS Pangolin CLI site connector. Keeps the existing `newt` slug and configuration keys.

## Process supervision only

- S6 runs `/run.sh`, which starts the Pangolin CLI as a foreground child and waits for it to exit.
- If the process exits, the wrapper restarts it with a 5, 10, 20, 40, 60 second backoff (maximum 60 seconds).
- After 300 seconds of uptime, the backoff resets to 5 seconds.
- On app shutdown, SIGTERM is forwarded to the child and the wrapper does not restart it.
- No interface, TCP, WebSocket, WireGuard or metrics health checks are performed. A running but disconnected/hung Pangolin process will not be restarted by the wrapper.

## Compatibility

Pangolin CLI requested version 0.25.0; existing `PANGOLIN_ENDPOINT`, `NEWT_ID`, `NEWT_SECRET`, and `custom_env_vars` retained. Explicit capability `NET_ADMIN` and `/dev/net/tun` retained. Credentials are passed as command-line arguments and can be exposed to privileged process inspection.

## Upgrade

Replace files in your existing `newt` add-on directory, retaining any external icon/logo. Rebuild the add-on and confirm that the site connects. Availability and runtime compatibility of the 0.25.0 upstream release have not been independently verified here.
