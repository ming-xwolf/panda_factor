#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
PID_DIR="${PROJECT_ROOT}/run"

stop_one() {
  local name="$1"
  local pid_file="${PID_DIR}/${name}.pid"
  if [[ -f "${pid_file}" ]]; then
    local pid
    pid="$(cat "${pid_file}")"
    if ps -p "${pid}" >/dev/null 2>&1; then
      echo "[STOP] ${name} PID ${pid}"
      kill "${pid}" || true
      # Graceful wait, then force
      for i in {1..10}; do
        if ps -p "${pid}" >/dev/null 2>&1; then
          sleep 0.5
        else
          break
        fi
      done
      if ps -p "${pid}" >/dev/null 2>&1; then
        echo "[FORCE] ${name} PID ${pid}"
        kill -9 "${pid}" || true
      fi
    else
      echo "[CLEAN] ${name} stale PID file removed"
    fi
    rm -f "${pid_file}"
  else
    echo "[SKIP] ${name} not running (no PID file)"
  fi
}

stop_one "panda_web"
stop_one "panda_llm"
stop_one "panda_factor_server"
stop_one "panda_data_hub"
stop_one "panda_factor"

echo "All services stopped."


