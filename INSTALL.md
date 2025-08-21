# PandaFactor 项目安装指南

本文档介绍如何安装 PandaFactor 量化因子库项目的所有依赖和模块。

## 系统要求

- **Python**: 3.8 或更高版本（推荐Python 3.12）
- **操作系统**: macOS, Linux, Windows
- **内存**: 建议 8GB 以上
- **磁盘空间**: 至少 2GB 可用空间
- **Conda**: 推荐安装Anaconda或Miniconda（用于虚拟环境管理）

## 安装方式

### 使用Shell脚本安装（推荐）

提供完整的安装功能，支持conda虚拟环境和标准Python环境：

```bash
# 给脚本执行权限
chmod +x install.sh

# 标准安装（使用系统Python或当前激活的虚拟环境）
./install.sh

# 使用conda创建并激活虚拟环境
./install.sh --conda

# 查看帮助
./install.sh --help
```

## 安装流程

### 1. 环境检测与准备
- 检测conda安装路径（支持多种检测方式）
- 检查Python版本（需要3.8+）
- 检查pip是否可用
- 创建必要的目录（logs/, run/）

### 2. Conda环境管理（使用--conda选项时）
- 自动检测已存在的panda_factor环境
- 如果环境不存在，自动创建新的conda环境
- 使用Python 3.8创建环境（可配置）

### 3. 依赖安装
- 从requirements.txt安装所有Python包
- 支持conda环境内的依赖安装
- 自动处理依赖冲突和版本兼容性

### 4. 模块安装
按以下顺序安装项目模块（考虑依赖关系）：
1. `panda_common` - 公共模块（基础配置、数据库连接）
2. `panda_data` - 数据管理（因子读取、市场数据）
3. `panda_factor` - 因子计算核心（因子定义、计算引擎）
4. `panda_data_hub` - 数据清洗中心（多数据源支持）
5. `panda_factor_server` - API服务（因子管理、性能分析）
6. `panda_llm` - 大模型集成（智能因子生成）
7. `panda_web` - Web界面（可视化界面）

### 5. 安装验证
- 尝试导入所有模块
- 检查是否有导入失败的模块
- 显示安装结果摘要
- 提供详细的安装后信息和使用指南

## 常见问题

### Conda环境问题
```
[ERROR] conda not found. Please install Anaconda/Miniconda and ensure it's on PATH.
```
**解决方案**: 
- 安装Anaconda或Miniconda
- 确保conda在PATH中，或脚本会自动检测常见安装路径
- 支持CONDA_EXE环境变量

### Python版本过低
```
[ERROR] Python版本过低，需要Python 3.8或更高版本
```
**解决方案**: 升级Python到3.8或更高版本

### 依赖安装失败
```
[ERROR] Could not open requirements file: [Errno 2] No such file or directory: 'requirements.txt'
```
**解决方案**: 
- 确保在项目根目录运行脚本
- 检查requirements.txt文件是否存在
- 使用--conda选项确保在正确的环境中运行

### 模块安装失败
```
ERROR: Could not find a version that satisfies the requirement panda_factor
```
**解决方案**: 
- 确保按照正确的依赖顺序安装
- 检查setup.py文件是否正确
- 使用--conda选项确保环境一致性

### 模块导入失败
```
✗ panda_factor: No module named 'panda_common'
```
**解决方案**: 
- 检查模块安装顺序，确保依赖模块先安装成功
- 验证conda环境是否正确激活
- 检查安装日志获取详细错误信息

## 虚拟环境（推荐）

强烈建议在虚拟环境中安装项目，避免与系统Python包冲突：

### 使用Conda（推荐）
```bash
# 使用安装脚本自动创建conda环境
./install.sh --conda

# 手动创建conda环境
conda create -n panda_factor python=3.8
conda activate panda_factor

# 在conda环境中安装
./install.sh
```

### 使用Python venv
```bash
# 创建虚拟环境
python3 -m venv panda_env

# 激活虚拟环境
# macOS/Linux
source panda_env/bin/activate

# Windows
panda_env\Scripts\activate

# 在虚拟环境中安装
./install.sh

# 退出虚拟环境
deactivate
```

## 手动安装

如果自动安装失败，可以手动安装：

```bash
# 1. 激活conda环境（如果使用conda）
conda activate panda_factor

# 2. 安装依赖
pip install -r requirements.txt

# 3. 按依赖顺序安装各个模块
cd panda_common && pip install -e . && cd ..
cd panda_data && pip install -e . && cd ..
cd panda_factor && pip install -e . && cd ..
cd panda_data_hub && pip install -e . && cd ..
cd panda_factor_server && pip install -e . && cd ..
cd panda_llm && pip install -e . && cd ..
cd panda_web && pip install -e . && cd ..
```

**注意**: 必须按照上述顺序安装，因为后续模块依赖前面的模块。

## 安装后验证

安装完成后，可以验证各个模块：

```bash
# 激活conda环境（如果使用conda）
conda activate panda_factor

# 验证模块导入
python -c "
import panda_common
import panda_data
import panda_data_hub
import panda_factor
import panda_factor_server
import panda_llm
import panda_web
print('所有模块导入成功！')
"

# 测试启动服务
python -m panda_data_hub --help
python -m panda_factor_server --help
python -m panda_llm --help
python -m panda_web --help
```

安装脚本会自动进行验证，如果所有模块都导入成功，会显示"安装验证通过！"。

## 启动服务

安装完成后，可以使用以下命令启动服务：

```bash
# 激活conda环境（如果使用conda）
conda activate panda_factor

# 启动数据清洗服务
python -m panda_data_hub

# 启动因子服务
python -m panda_factor_server

# 启动LLM服务
python -m panda_llm

# 启动Web界面
python -m panda_web
```

### 使用快速启动脚本（推荐）

项目提供了完整的服务管理脚本：

```bash
# 启动所有服务
./bin/start_services.sh

# 查看服务状态
./bin/status_services.sh

# 停止所有服务
./bin/stop_services.sh
```

**服务端口信息**:
- Web界面: http://localhost:8080
- LLM API: http://localhost:8002
- 因子API: http://localhost:8111
- 数据清洗API: http://localhost:8222

**注意**: 首次启动服务可能需要几秒钟时间，请耐心等待。

## 配置文件

安装完成后，需要配置以下文件：

- **数据库配置**: `panda_common/panda_common/config.yaml`
  - MongoDB连接配置
  - Redis连接配置
  - 数据库名称和集合配置
- **数据源配置**: 配置Tushare、RiceQuant、迅投等API密钥
- **日志配置**: 日志文件位于 `logs/` 目录
- **服务配置**: 各服务的端口和运行参数配置

**重要**: 首次运行前请确保配置文件中的数据库连接信息正确。

## 故障排除

### 查看详细日志
```bash
# 查看安装日志
tail -f logs/install.log

# 查看服务日志
tail -f logs/panda_factor_server.log
tail -f logs/panda_web.log
tail -f logs/panda_llm.log
tail -f logs/panda_data_hub.log
```

### 重新安装
```bash
# 激活conda环境（如果使用conda）
conda activate panda_factor

# 清理已安装的模块
pip uninstall panda_common panda_data panda_data_hub panda_factor panda_factor_server panda_llm panda_web -y

# 重新安装
./install.sh --conda
```

### 服务启动问题
```bash
# 检查服务状态
./bin/status_services.sh

# 查看服务进程
ps aux | grep panda

# 检查端口占用
lsof -i :8080  # Web界面端口
lsof -i :8002  # LLM服务端口
lsof -i :8111  # 因子服务端口
lsof -i :8222  # 数据清洗API端口
```

### 联系支持
如果遇到无法解决的问题，请：
1. 检查Python版本和conda环境状态
2. 查看错误日志
3. 提供操作系统和Python版本信息
4. 描述具体的错误信息和复现步骤
5. 提供相关配置文件内容（注意隐藏敏感信息）

## 更新项目

要更新项目到最新版本：

```bash
# 激活conda环境（如果使用conda）
conda activate panda_factor

# 拉取最新代码
git pull origin main

# 重新安装
./install.sh --conda
```

## 项目结构

```
panda_factor/
├── bin/                    # 服务管理脚本
│   ├── start_services.sh  # 启动所有服务
│   ├── status_services.sh # 查看服务状态
│   ├── stop_services.sh   # 停止所有服务
│   └── quick_start.sh     # 快速启动
├── install.sh             # 主安装脚本
├── requirements.txt       # Python依赖列表
├── panda_common/         # 公共模块（配置、数据库、日志）
├── panda_data/           # 数据读取和管理
├── panda_data_hub/       # 数据清洗和更新
├── panda_factor/         # 因子计算核心
├── panda_factor_server/  # API服务
├── panda_llm/            # 大模型集成
├── panda_web/            # Web界面
├── logs/                 # 日志目录
└── run/                  # 进程PID文件目录
```

## 快速开始

### 一键安装和启动
```bash
# 1. 安装项目
./install.sh --conda

# 2. 启动所有服务
./bin/start_services.sh

# 3. 访问Web界面
open http://localhost:8080
```

### 开发环境设置
```bash
# 1. 克隆项目
git clone <repository-url>
cd panda_factor

# 2. 创建开发环境
./install.sh --conda

# 3. 激活环境
conda activate panda_factor

# 4. 启动开发服务
./bin/start_services.sh
```

---

**注意**: 
- 首次安装可能需要较长时间，请耐心等待
- 如果遇到网络问题，可以考虑使用国内镜像源
- 推荐使用conda环境进行安装，确保环境隔离
- 安装完成后会自动验证所有模块，确保安装成功
