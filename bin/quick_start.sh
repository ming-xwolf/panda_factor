#!/usr/bin/env bash

# Quick start script for PandaFactor services
# This script provides a simple way to start and check services

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

echo "🚀 PandaFactor 快速启动脚本"
echo "================================"
echo ""

# Check if conda is available
if ! command -v conda >/dev/null 2>&1; then
    echo "❌ 错误: 未找到 conda。请先安装 Anaconda/Miniconda。"
    exit 1
fi

# Check if we're in the right directory
if [[ ! -f "${PROJECT_ROOT}/panda_common/panda_common/config.yaml" ]]; then
    echo "❌ 错误: 请在 PandaFactor 项目根目录下运行此脚本。"
    exit 1
fi

echo "✅ 环境检查通过"
echo ""

# Start services
echo "📡 启动服务..."
./bin/start_services.sh

echo ""
echo "⏳ 等待服务完全启动..."
sleep 10

echo ""
echo "📊 服务状态检查..."
./bin/status_services.sh

echo ""
echo "🎉 启动完成！"
echo ""
echo "🌐 访问地址:"
echo "   - Web界面: http://localhost:8080"
echo "   - LLM API: http://localhost:8000"
echo "   - 因子API: http://localhost:8001"
echo ""
echo "📝 常用命令:"
echo "   - 查看状态: ./bin/status_services.sh"
echo "   - 停止服务: ./bin/stop_services.sh"
echo "   - 查看日志: tail -f logs/[服务名].log"
echo ""
echo "💡 提示: 如果某些服务显示为 DEAD 状态，请检查对应的日志文件。"
