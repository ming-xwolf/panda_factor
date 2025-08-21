#!/usr/bin/env bash

# Robust settings
set -euo pipefail

# Resolve project root
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="${SCRIPT_DIR}"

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

# 显示帮助信息
show_help() {
    echo "PandaFactor 项目安装脚本"
    echo
    echo "用法: $0 [选项]"
    echo
    echo "选项:"
    echo "  -s, --system        使用系统Python环境（不推荐）"
    echo "  -h, --help          显示此帮助信息"
    echo
    echo "示例:"
    echo "  $0                    # 使用conda环境安装（推荐）"
    echo "  $0 -s                 # 使用系统Python环境安装"
}

# 解析命令行参数
parse_args() {
    USE_CONDA=true  # 默认使用conda
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            -s|--system)
                USE_CONDA=false
                shift
                ;;
            -h|--help)
                show_help
                exit 0
                ;;
            *)
                echo "[ERROR] 未知参数: $1"
                show_help
                exit 1
                ;;
        esac
    done
}

# 创建conda环境
create_conda_env() {
    if [ "$USE_CONDA" = true ]; then
        # 检查环境是否已存在
        if "${CONDA_PATH}" env list | grep -q "$CONDA_ENV_NAME"; then
            echo "[INFO] 发现已存在的conda环境: $CONDA_ENV_NAME, 将使用现有环境"
            return 0
        fi
        
        echo "[INFO] 创建新的conda虚拟环境: $CONDA_ENV_NAME"
        
        # 创建conda环境
        echo "[INFO] 正在创建conda环境: $CONDA_ENV_NAME"
        "${CONDA_PATH}" create -n "$CONDA_ENV_NAME" python=3.8 -y
        
        if [ $? -eq 0 ]; then
            echo "[SUCCESS] conda环境创建成功"
        else
            echo "[ERROR] conda环境创建失败"
            exit 1
        fi
    fi
}

# 使用wrapper脚本激活conda环境并执行命令
run_in_conda_env() {
    local cmd="$1"
    local description="$2"
    
    echo "[INFO] $description"
    
    # Create a wrapper script for conda activation (参考start_services.sh)
    local wrapper_script="${PID_DIR}/install_wrapper.sh"
    cat > "${wrapper_script}" << EOF
#!/usr/bin/env bash
set -euo pipefail
source "${CONDA_ROOT}/etc/profile.d/conda.sh"
conda activate "${CONDA_ENV_NAME}"
cd "${PROJECT_ROOT}"
${cmd}
EOF
    chmod +x "${wrapper_script}"
    
    # 执行wrapper脚本
    if "${wrapper_script}"; then
        echo "[SUCCESS] $description 完成"
        return 0
    else
        echo "[ERROR] $description 失败"
        return 1
    fi
}

# 安装依赖
install_dependencies() {
    echo "[INFO] 安装项目依赖..."
    
    if [ -f "requirements.txt" ]; then
        echo "[INFO] 从requirements.txt安装依赖..."
        run_in_conda_env "pip install -r requirements.txt" "依赖安装"
    else
        echo "[WARNING] 未找到requirements.txt文件"
    fi
}

# 安装模块
install_modules() {
    echo "[INFO] 安装各个模块..."
    
    # 定义模块安装顺序（依赖关系）
    MODULES=("panda_common" "panda_data" "panda_factor" "panda_data_hub" "panda_factor_server" "panda_llm" "panda_web")
    
    for module in "${MODULES[@]}"; do
        if [ -d "$module" ]; then
            echo "[INFO] 安装模块: $module"
            
            if [ -f "$module/setup.py" ]; then
                echo "[INFO] 使用setup.py安装 $module..."
                run_in_conda_env "cd $module && pip install -e ." "$module 安装"
            else
                echo "[WARNING] $module 目录下没有setup.py文件"
            fi
        else
            echo "[WARNING] 模块目录不存在: $module"
        fi
    done
    
    echo "[SUCCESS] 所有模块安装完成"
}

# 验证安装
verify_installation() {
    echo "[INFO] 验证安装结果..."
    
    # 使用wrapper脚本验证模块导入
    run_in_conda_env "python -c \"
import sys
modules_to_check = [
    'panda_common',
    'panda_data', 
    'panda_data_hub',
    'panda_factor',
    'panda_factor_server',
    'panda_llm',
    'panda_web'
]

failed_modules = []
for module in modules_to_check:
    try:
        __import__(module)
        print(f'✓ {module} 导入成功')
    except ImportError as e:
        print(f'✗ {module} 导入失败: {e}')
        failed_modules.append(module)

if failed_modules:
    print(f'\\\\n导入失败的模块: {failed_modules}')
    sys.exit(1)
else:
    print('\\\\n所有模块导入成功！')
\"" "安装验证"
    
    if [ $? -eq 0 ]; then
        echo "[SUCCESS] 安装验证通过！"
    else
        echo "[WARNING] 部分模块导入失败，请检查安装日志"
    fi
}

# 显示安装后信息
show_post_install_info() {
    echo "[SUCCESS] 安装完成！"
    echo
    echo "=== PandaFactor 项目安装完成 ==="
    echo
    
    # 显示conda环境信息
    echo "=== Conda环境信息 ==="
    echo "环境名称: $CONDA_ENV_NAME"
    echo "conda路径: $CONDA_ROOT"
    echo "项目路径: $PROJECT_ROOT"
    echo
    
    echo "可用的命令："
    echo "  - 启动数据清洗服务: python -m panda_data_hub"
    echo "  - 启动因子服务: python -m panda_factor_server"
    echo "  - 启动LLM服务: python -m panda_llm"
    echo "  - 启动Web界面: python -m panda_web"
    echo
    echo "快速启动脚本位于 bin/ 目录："
    echo "  - bin/start_services.sh  # 启动所有服务"
    echo "  - bin/status_services.sh # 查看服务状态"
    echo "  - bin/stop_services.sh   # 停止所有服务"
    echo
    echo "配置文件: panda_common/panda_common/config.yaml"
    echo "日志目录: logs/"
    echo
}

# 主函数
main() {
    echo "=========================================="
    echo "    PandaFactor 项目安装脚本"
    echo "=========================================="
    echo
    
    # 解析命令行参数
    parse_args "$@"
    
    # 创建conda环境（如果需要）
    create_conda_env
    
    # 检查是否需要在conda环境中执行
    if [ "$USE_CONDA" = true ]; then
        echo "[INFO] 使用conda环境进行安装（推荐）"
        
        # 安装依赖
        install_dependencies
        
        # 安装模块
        install_modules
        
        # 验证安装
        verify_installation
    else
        echo "[WARNING] 使用系统Python环境进行安装（不推荐）"
        
        # 安装依赖
        echo "[INFO] 安装项目依赖..."
        if [ -f "requirements.txt" ]; then
            echo "[INFO] 从requirements.txt安装依赖..."
            pip install -r requirements.txt
            echo "[SUCCESS] 依赖安装完成"
        else
            echo "[WARNING] 未找到requirements.txt文件"
        fi
        
        # 安装模块
        echo "[INFO] 安装各个模块..."
        MODULES=("panda_common" "panda_data" "panda_factor" "panda_data_hub" "panda_factor_server" "panda_llm" "panda_web")
        
        for module in "${MODULES[@]}"; do
            if [ -d "$module" ]; then
                echo "[INFO] 安装模块: $module"
                
                if [ -f "$module/setup.py" ]; then
                    echo "[INFO] 使用setup.py安装 $module..."
                    cd "$module" && pip install -e . && cd ..
                    echo "[SUCCESS] $module 安装成功"
                else
                    echo "[WARNING] $module 目录下没有setup.py文件"
                fi
            else
                echo "[WARNING] 模块目录不存在: $module"
            fi
        done
        
        # 验证安装
        echo "[INFO] 验证安装结果..."
        python -c "
import sys
modules_to_check = [
    'panda_common',
    'panda_data', 
    'panda_data_hub',
    'panda_factor',
    'panda_factor_server',
    'panda_llm',
    'panda_web'
]

failed_modules = []
for module in modules_to_check:
    try:
        __import__(module)
        print(f'✓ {module} 导入成功')
    except ImportError as e:
        print(f'✗ {module} 导入失败: {e}')
        failed_modules.append(module)

if failed_modules:
    print(f'\\n导入失败的模块: {failed_modules}')
    sys.exit(1)
else:
    print('\\n所有模块导入成功！')
"
    fi
    
    # 显示安装后信息
    show_post_install_info
}

# 执行主函数
main "$@"





