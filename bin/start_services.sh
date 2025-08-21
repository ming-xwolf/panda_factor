#!/usr/bin/env bash

# Robust settings
set -euo pipefail

# Resolve project root (bin/..)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# Configuration
CONDA_ENV_NAME="panda_factor"
LOG_DIR="${PROJECT_ROOT}/logs"
PID_DIR="${PROJECT_ROOT}/run"

mkdir -p "${LOG_DIR}" "${PID_DIR}"

# Get conda path
CONDA_PATH=""
# 尝试多种方式获取conda路径
if [ -n "$CONDA_EXE" ]; then
  # 如果CONDA_EXE环境变量存在
  CONDA_PATH="$CONDA_EXE"
  CONDA_ROOT="$(dirname "$(dirname "$CONDA_EXE")")"
elif command -v conda >/dev/null 2>&1; then
  # 如果conda在PATH中
  CONDA_PATH="$(command -v conda)"
  CONDA_ROOT="$(dirname "$(dirname "${CONDA_PATH}")")"
elif [ -f "$HOME/miniconda3/bin/conda" ]; then
  # 常见的miniconda安装路径
  CONDA_PATH="$HOME/miniconda3/bin/conda"
  CONDA_ROOT="$HOME/miniconda3"
elif [ -f "$HOME/anaconda3/bin/conda" ]; then
  # 常见的anaconda安装路径
  CONDA_PATH="$HOME/anaconda3/bin/conda"
  CONDA_ROOT="$HOME/anaconda3"
else
  echo "[ERROR] conda not found. Please install Anaconda/Miniconda and ensure it's on PATH." >&2
  exit 1
fi

start_one() {
  local name="$1"
  local cmd="$2"
  local log_file="${LOG_DIR}/${name}.log"
  local pid_file="${PID_DIR}/${name}.pid"

  if [[ -f "${pid_file}" ]] && ps -p "$(cat "${pid_file}" 2>/dev/null)" >/dev/null 2>&1; then
    echo "[SKIP] ${name} already running with PID $(cat "${pid_file}")"
    return 0
  fi

  echo "[START] ${name} -> ${cmd}"
  
  # Create a wrapper script for conda activation
  local wrapper_script="${PID_DIR}/${name}_wrapper.sh"
  cat > "${wrapper_script}" << EOF
#!/usr/bin/env bash
source "${CONDA_ROOT}/etc/profile.d/conda.sh"
conda activate "${CONDA_ENV_NAME}"
cd "${PROJECT_ROOT}"
exec ${cmd}
EOF
  chmod +x "${wrapper_script}"
  
  # Start service using wrapper script
  nohup "${wrapper_script}" >>"${log_file}" 2>&1 &
  local pid=$!
  echo "${pid}" >"${pid_file}"
  echo "[OK] ${name} started with PID ${pid}. Logs: ${log_file}"
}

# Wait for service to be ready (simplified version)
wait_for_service() {
  local name="$1"
  local pid_file="${PID_DIR}/${name}.pid"
  local max_wait=15
  local wait_time=0
  
  echo "[WAIT] Waiting for ${name} to be ready (max ${max_wait}s)..."
  
  while [[ $wait_time -lt $max_wait ]]; do
    if [[ -f "${pid_file}" ]] && ps -p "$(cat "${pid_file}" 2>/dev/null)" >/dev/null 2>&1; then
      # For now, just check if process is running and wait a bit
      echo "[READY] ${name} process is running"
      return 0
    fi
    sleep 1
    ((wait_time++))
  done
  
  echo "[WARN] ${name} may not be fully ready after ${max_wait}s"
  return 1
}

# Services - 修复模块路径和启动方式
start_one "panda_data_hub" "python -m panda_data_hub._main_auto_"
start_one "panda_data_hub_api" "python ./panda_data_hub/panda_data_hub/_main_clean_.py"
start_one "panda_llm" "python -m panda_llm"
start_one "panda_factor_server" "python ./panda_factor_server/panda_factor_server/__main__.py"
start_one "panda_web" "python -m panda_web.main"
# Optional placeholder (currently prints only)
start_one "panda_factor" "python -m panda_factor"

echo ""
echo "Waiting for services to be ready..."
echo ""

# Wait for key services (simplified)
wait_for_service "panda_web" || true
wait_for_service "panda_llm" || true
wait_for_service "panda_factor_server" || true

echo ""
echo "All services started. Use bin/status_services.sh to view status."
echo ""
echo "Service URLs:"
echo "  - Web Interface: http://localhost:8080"
echo "  - LLM API: http://localhost:8002"
echo "  - Factor API: http://localhost:8111"
echo "  - Data Hub API: http://localhost:8222"
echo "  - Data Hub: Background service (check logs for details)"
echo ""
echo "To view logs: tail -f logs/[service_name].log"
echo "To stop all: ./bin/stop_services.sh"
echo ""
echo "Note: Services may take a few more seconds to fully start up."


