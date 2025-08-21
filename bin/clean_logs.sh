#!/usr/bin/env bash

# Clean logs script for PandaFactor services
# This script cleans up log files and temporary files

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
LOG_DIR="${PROJECT_ROOT}/logs"
PID_DIR="${PROJECT_ROOT}/run"

echo "PandaFactor 日志清理脚本"
echo "================================"
echo ""

# Function to clean logs
clean_logs() {
    local log_pattern="$1"
    local description="$2"
    
    if [[ -d "${LOG_DIR}" ]]; then
        local files
        files=$(find "${LOG_DIR}" -name "${log_pattern}" 2>/dev/null || true)
        
        if [[ -n "${files}" ]]; then
            echo "清理 ${description}..."
            echo "${files}" | xargs rm -f
            echo "已清理 ${description}"
        else
            echo "没有找到 ${description}"
        fi
    else
        echo "日志目录不存在: ${LOG_DIR}"
    fi
}

# Function to clean PID files and wrapper scripts
clean_pid_files() {
    if [[ -d "${PID_DIR}" ]]; then
        echo "清理PID文件和包装脚本..."
        
        # Remove PID files
        if find "${PID_DIR}" -name "*.pid" -type f 2>/dev/null | grep -q .; then
            find "${PID_DIR}" -name "*.pid" -type f -delete
            echo "已清理PID文件"
        else
            echo "没有找到PID文件"
        fi
        
        # Remove wrapper scripts
        if find "${PID_DIR}" -name "*_wrapper.sh" -type f 2>/dev/null | grep -q .; then
            find "${PID_DIR}" -name "*_wrapper.sh" -type f -delete
            echo "已清理包装脚本"
        else
            echo "没有找到包装脚本"
        fi
    else
        echo "PID目录不存在: ${PID_DIR}"
    fi
}

# Function to show disk usage
show_disk_usage() {
    local dir="$1"
    local description="$2"
    
    if [[ -d "${dir}" ]]; then
        local size
        size=$(du -sh "${dir}" 2>/dev/null | cut -f1 || echo "0B")
        echo "${description} 大小: ${size}"
    fi
}

# Show disk usage before cleaning
echo "清理前的磁盘使用情况:"
show_disk_usage "${LOG_DIR}" "日志目录"
show_disk_usage "${PID_DIR}" "PID目录"
echo ""

# Ask for confirmation
echo "此操作将删除所有日志文件和临时文件！"
read -p "是否继续？(y/N): " -n 1 -r
echo ""

if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "操作已取消"
    exit 0
fi

echo ""

# Clean different types of logs
clean_logs "*.log" "日志文件"
clean_logs "*.log.*" "轮转日志文件"
clean_logs "*.out" "输出文件"
clean_logs "*.err" "错误文件"

# Clean PID files and wrapper scripts
clean_pid_files

echo ""
echo "清理后的磁盘使用情况:"
show_disk_usage "${LOG_DIR}" "日志目录"
show_disk_usage "${PID_DIR}" "PID目录"

echo ""
echo "日志清理完成！"
echo ""
echo "提示:"
echo "   - 下次启动服务时会自动创建新的日志文件"
echo "   - 建议定期清理日志以节省磁盘空间"
echo "   - 如需保留特定日志，请在清理前备份"
