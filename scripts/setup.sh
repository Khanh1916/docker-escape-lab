#!/bin/sh
# Place a root-only flag on the host, then start the lab.
# The host flag is the real objective: it is readable only by host root,
# so retrieving it from inside a container proves a genuine escape.
set -e

FLAG_PATH="${HOST_FLAG_PATH:-/host_flag.txt}"

if [ ! -f "$FLAG_PATH" ]; then
  echo 'DOCKER_ESC{h0st_r00t_pr0v3n}' | sudo tee "$FLAG_PATH" >/dev/null
  sudo chmod 600 "$FLAG_PATH"
  echo "[+] Host flag written to $FLAG_PATH (mode 600, host root only)."
else
  echo "[+] Host flag already present at $FLAG_PATH."
fi

docker compose up -d

echo "[+] Lab is up."
echo "[+] Objective: read $FLAG_PATH from inside a container by escaping to the host."
