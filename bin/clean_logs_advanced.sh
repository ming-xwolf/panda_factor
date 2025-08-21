#!/usr/bin/env bash

# Advanced clean logs script for PandaFactor services
# This script provides more options for cleaning logs

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
LOG_DIR="${PROJECT_ROOT}/logs"
PID_DIR="${PROJECT_ROOT}/run"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_color() {
    local color="$1"
    local message="$2"
    echo -e "${color}${message}${NC}"
}

# Function to show help
show_help() {
    echo "用法: $0 [选项]"
    echo ""
    echo "选项:"
    echo "  -a, --all          清理所有日志和临时文件"
    echo "  -l, --logs         只清理日志文件"
    echo "  -p, --pid          只清理PID文件和包装脚本"
    echo "  -o, --old          清理超过指定天数的旧日志"
    echo "  -d, --days DAYS    指定清理多少天前的日志 (默认: 7天)"
    echo "  -f, --force        强制清理，不询问确认"
    echo "  -h, --help         显示此帮助信息"
    echo ""
    echo "示例:"
    echo "  $0 -a              # 清理所有文件"
    echo "  $0 -l              # 只清理日志"
    echo "  $0 -o -d 30        # 清理30天前的日志"
    echo "  $0 -f              # 强制清理所有文件"
}

# Function to clean logs
clean_logs() {
    local log_pattern="$1"
    local description="$2"
    
    if [[ -d "${LOG_DIR}" ]]; then
        local files
        files=$(find "${LOG_DIR}" -name "${log_pattern}" 2>/dev/null || true)
        
        if [[ -n "${files}" ]]; then
            print_color "$BLUE" "清理 ${description}..."
            echo "${files}" | xargs rm -f
            print_color "$GREEN" "已清理 ${description}"
        else
            print_color "$YELLOW" "没有找到 ${description}"
        fi
    else
        print_color "$YELLOW" "日志目录不存在: ${LOG_DIR}"
    fi
}

# Function to clean old logs
clean_old_logs() {
    local days="$1"
    
    if [[ -d "${LOG_DIR}" ]]; then
        print_color "$BLUE" "清理 ${days} 天前的日志文件..."
        
        local old_files
        old_files=$(find "${LOG_DIR}" -name "*.log" -type f -mtime +${days} 2>/dev/null || true)
        
        if [[ -n "${old_files}" ]]; then
            echo "${old_files}" | xargs rm -f
            print_color "$GREEN" "已清理 ${days} 天前的日志文件"
        else
            print_color "$YELLOW" "没有找到 ${days} 天前的日志文件"
        fi
    else
        print_color "$YELLOW" "日志目录不存在: ${LOG_DIR}"
    fi
}

# Function to clean PID files and wrapper scripts
clean_pid_files() {
    if [[ -d "${PID_DIR}" ]]; then
        print_color "$BLUE" "清理PID文件和包装脚本..."
        
        # Remove PID files
        if find "${PID_DIR}" -name "*.pid" -type f 2>/dev/null | grep -q .; then
            find "${PID_DIR}" -name "*.pid" -type f -delete
            print_color "$GREEN" "已清理PID文件"
        else
            print_color "$YELLOW" "没有找到PID文件"
        fi
        
        # Remove wrapper scripts
        if find "${PID_DIR}" -name "*_wrapper.sh" -type f 2>/dev/null | grep -q .; then
            find "${PID_DIR}" -name "*_wrapper.sh" -type f -delete
            print_color "$GREEN" "已清理包装脚本"
        else
            print_color "$YELLOW" "没有找到包装脚本"
        fi
    else
        print_color "$YELLOW" "PID目录不存在: ${PID_DIR}"
    fi
}

# Function to show disk usage
show_disk_usage() {
    local dir="$1"
    local description="$2"
    
    if [[ -d "${dir}" ]]; then
        local size
        size=$(du -sh "${dir}" 2>/dev/null | cut -f1 || echo "0B")
        print_color "$BLUE" "${description} 大小: ${size}"
    fi
}

# Function to show file count
show_file_count() {
    local dir="$1"
    local description="$2"
    
    if [[ -d "${dir}" ]]; then
        local count
        count=$(find "${dir}" -type f 2>/dev/null | wc -l)
        print_color "$BLUE" "${description} 文件数量: ${count}"
    fi
}

# Parse command line arguments
CLEAN_ALL=false
CLEAN_LOGS=false
CLEAN_PID=false
CLEAN_OLD=false
DAYS=7
FORCE=false

while [[ $# -gt 0 ]]; do
    case $1 in
        -a|--all)
            CLEAN_ALL=true
            shift
            ;;
        -l|--logs)
            CLEAN_LOGS=true
            shift
            ;;
        -p|--pid)
            CLEAN_PID=true
            shift
            ;;
        -o|--old)
            CLEAN_OLD=true
            shift
            ;;
        -d|--days)
            DAYS="$2"
            shift 2
            ;;
        -f|--force)
            FORCE=true
            shift
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            print_color "$RED" "未知选项: $1"
            show_help
            exit 1
            ;;
    esac
done

# If no specific option is selected, default to all
if [[ "$CLEAN_ALL" == false && "$CLEAN_LOGS" == false && "$CLEAN_PID" == false && "$CLEAN_OLD" == false ]]; then
    CLEAN_ALL=true
fi

echo "PandaFactor 高级日志清理脚本"
echo "================================"
echo ""

# Show current status
echo "当前状态:"
show_disk_usage "${LOG_DIR}" "日志目录"
show_file_count "${LOG_DIR}" "日志目录"
show_disk_usage "${PID_DIR}" "PID目录"
show_file_count "${PID_DIR}" "PID目录"
echo ""

# Show what will be cleaned
echo "将清理以下内容:"
if [[ "$CLEAN_ALL" == true ]]; then
    print_color "$YELLOW" "- 所有日志文件 (*.log, *.log.*, *.out, *.err)"
    print_color "$YELLOW" "- 所有PID文件和包装脚本"
elif [[ "$CLEAN_LOGS" == true ]]; then
    print_color "$YELLOW" "- 所有日志文件 (*.log, *.log.*, *.out, *.err)"
fi

if [[ "$CLEAN_PID" == true ]]; then
    print_color "$YELLOW" "- 所有PID文件和包装脚本"
fi

if [[ "$CLEAN_OLD" == true ]]; then
    print_color "$YELLOW" "- ${DAYS} 天前的日志文件"
fi
echo ""

# Ask for confirmation (unless force mode)
if [[ "$FORCE" == false ]]; then
    read -p "是否继续？(y/N): " -n 1 -r
    echo ""
    
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_color "$YELLOW" "操作已取消"
        exit 0
    fi
fi

echo ""

# Perform cleaning based on options
if [[ "$CLEAN_ALL" == true ]]; then
    clean_logs "*.log" "日志文件"
    clean_logs "*.log.*" "轮转日志文件"
    clean_logs "*.out" "输出文件"
    clean_logs "*.err" "错误文件"
    clean_pid_files
elif [[ "$CLEAN_LOGS" == true ]]; then
    clean_logs "*.log" "日志文件"
    clean_logs "*.log.*" "轮转日志文件"
    clean_logs "*.out" "输出文件"
    clean_logs "*.err" "错误文件"
fi

if [[ "$CLEAN_PID" == true ]]; then
    clean_pid_files
fi

if [[ "$CLEAN_OLD" == true ]]; then
    clean_old_logs "$DAYS"
fi

echo ""
echo "清理后的状态:"
show_disk_usage "${LOG_DIR}" "日志目录"
show_file_count "${LOG_DIR}" "日志目录"
show_disk_usage "${PID_DIR}" "PID目录"
show_file_count "${PID_DIR}" "PID目录"

echo ""
print_color "$GREEN" "日志清理完成！"
echo ""
echo "提示:"
echo "   - 下次启动服务时会自动创建新的日志文件"
echo "   - 建议定期清理日志以节省磁盘空间"
echo "   - 如需保留特定日志，请在清理前备份"
echo "   - 使用 -h 选项查看所有可用选项"
