#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
PID_DIR="${PROJECT_ROOT}/run"

status_one() {
  local name="$1"
  local pid_file="${PID_DIR}/${name}.pid"
  if [[ -f "${pid_file}" ]]; then
    local pid
    pid="$(cat "${pid_file}")"
    if ps -p "${pid}" >/dev/null 2>&1; then
      echo "[RUNNING] ${name} PID ${pid}"
    else
      echo "[DEAD] ${name} PID file exists but process not found"
    fi
  else
    echo "[STOPPED] ${name}"
  fi
}

status_one "panda_web"
status_one "panda_llm"
status_one "panda_factor_server"
status_one "panda_data_hub"
status_one "panda_factor"


