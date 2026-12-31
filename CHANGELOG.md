## 0.25.0-4
- Read all options using Bashio via Supervisor, not direct jq/options.json parsing.
- Preserve the official CLI image, S6 process supervision, and all CLI flags.

## 0.25.0-3
- Use official Pangolin CLI 0.25.0 container image as binary source, pinned by digest.
- Retain independent S6 process-only supervision, 5-60s backoff and existing CLI flags.
- Retain NET_ADMIN, /dev/net/tun and host networking.
