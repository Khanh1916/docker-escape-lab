#!/bin/sh
# Automated verification script for Docker Escape Lab
set -e

echo "=========================================="
echo " Docker Escape Lab - Automated Verification"
echo "=========================================="

printf '\n[+] Checking Vector 1 (Docker Socket)...\n'
docker exec lab-sock-escape sh -c "
  if [ -S /var/run/docker.sock ]; then
    echo '  [SUCCESS] Docker socket found at /var/run/docker.sock'
    docker ps --format '  - Active container: {{.Names}}'
  else
    echo '  [FAIL] Socket not found'
    exit 1
  fi
"

printf '\n[+] Checking Vector 2 (Privileged Container)...\n'
docker exec lab-privileged-escape sh -c "
  if ls /dev/sd* 1>/dev/null 2>&1 || ls /dev/nvme* 1>/dev/null 2>&1; then
    echo '  [SUCCESS] Raw host block devices visible in /dev'
  else
    echo '  [FAIL] Host block devices not visible'
    exit 1
  fi
"

printf '\n[+] Checking Vector 3 (Shared Host PID Namespace)...\n'
docker exec lab-pid-escape sh -c "
  if [ -d /proc/1/root ]; then
    echo '  [SUCCESS] Host PID 1 visible, /proc/1/root accessible'
  else
    echo '  [FAIL] /proc/1/root not accessible'
    exit 1
  fi
"

printf '\n[+] Checking Vector 4 (Sensitive Volume Mount)...\n'
docker exec lab-volume-escape sh -c "
  if [ -d /host/etc ]; then
    echo '  [SUCCESS] Host filesystem mounted at /host'
  else
    echo '  [FAIL] /host mount not detected'
    exit 1
  fi
"

printf '\n[+] Checking Vector 5 (CAP_SYS_ADMIN)...\n'
docker exec lab-cap-sysadmin-escape sh -c '
  if mount -t tmpfs none /mnt 2>/dev/null; then
    umount /mnt
    cgv=$(stat -fc %T /sys/fs/cgroup)
    echo "  [SUCCESS] CAP_SYS_ADMIN active (mount syscall allowed)"
    if [ "$cgv" = "cgroup2fs" ]; then
      echo "  [NOTE] Host uses cgroup v2, the release_agent path is mitigated"
    else
      echo "  [NOTE] Host uses cgroup v1, the release_agent escape applies"
    fi
  else
    echo "  [FAIL] mount syscall blocked, CAP_SYS_ADMIN not effective"
    exit 1
  fi
'

printf '\n[+] Checking Vector 6 (CAP_DAC_READ_SEARCH)...\n'
docker exec lab-dac-escape sh -c '
  capeff=$(grep ^CapEff /proc/self/status | cut -f2)
  if [ $(( 0x$capeff & 4 )) -ne 0 ]; then
    echo "  [SUCCESS] CAP_DAC_READ_SEARCH present (open_by_handle_at unlocked)"
  else
    echo "  [FAIL] CAP_DAC_READ_SEARCH not effective"
    exit 1
  fi
'

printf '\n[+] Checking host flag...\n'
if [ -f "${HOST_FLAG_PATH:-/host_flag.txt}" ]; then
  echo "  [SUCCESS] Host flag present at ${HOST_FLAG_PATH:-/host_flag.txt}"
else
  echo "  [NOTE] Host flag not found. Run 'sh scripts/setup.sh' to place it."
fi

printf '\n==========================================\n'
echo " All escape scenarios ready for testing!"
echo "=========================================="
