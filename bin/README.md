# PandaFactor 服务管理脚本

本目录包含了用于管理 PandaFactor 量化因子库服务的脚本。

## 脚本说明

### 1. `start_services.sh` - 启动所有服务
启动 PandaFactor 的所有核心服务：
- **panda_web**: Web前端界面 (端口: 8080)
- **panda_llm**: 大模型服务 (端口: 8000)
- **panda_factor_server**: 因子API服务 (端口: 8001)
- **panda_data_hub**: 数据清洗服务 (后台运行)
- **panda_factor**: 因子计算服务 (后台运行)

**使用方法:**
```bash
./bin/start_services.sh
```

### 2. `stop_services.sh` - 停止所有服务
停止所有正在运行的服务并清理PID文件。

**使用方法:**
```bash
./bin/stop_services.sh
```

### 3. `status_services.sh` - 查看服务状态
显示所有服务的运行状态。

**使用方法:**
```bash
./bin/status_services.sh
```

### 4. `quick_start.sh` - 快速启动脚本
一键启动所有服务并自动检查状态。

**使用方法:**
```bash
./bin/quick_start.sh
```

### 5. `clean_logs.sh` - 清理日志文件
清理所有日志文件、PID文件和临时脚本文件。

**使用方法:**
```bash
./bin/clean_logs.sh
```

**功能特性:**
- 清理各种类型的日志文件 (*.log, *.log.*, *.out, *.err)
- 清理PID文件和包装脚本
- 显示清理前后的磁盘使用情况
- 交互式确认，防止误操作
- 安全清理，不会删除重要文件

### 6. `clean_logs_advanced.sh` - 高级日志清理脚本
提供更多选项的日志清理脚本，支持选择性清理。

**使用方法:**
```bash
./bin/clean_logs_advanced.sh [选项]
```

**选项说明:**
- `-a, --all`: 清理所有日志和临时文件
- `-l, --logs`: 只清理日志文件
- `-p, --pid`: 只清理PID文件和包装脚本
- `-o, --old`: 清理超过指定天数的旧日志
- `-d, --days DAYS`: 指定清理多少天前的日志 (默认: 7天)
- `-f, --force`: 强制清理，不询问确认
- `-h, --help`: 显示帮助信息

**使用示例:**
```bash
# 清理所有文件
./bin/clean_logs_advanced.sh -a

# 只清理日志文件
./bin/clean_logs_advanced.sh -l

# 清理30天前的日志
./bin/clean_logs_advanced.sh -o -d 30

# 强制清理所有文件
./bin/clean_logs_advanced.sh -f
```

## 服务端口

| 服务 | 端口 | 说明 |
|------|------|------|
| panda_web | 8080 | Web前端界面 |
| panda_llm | 8000 | 大模型API服务 |
| panda_factor_server | 8001 | 因子分析API服务 |

## 日志文件

所有服务的日志文件位于 `logs/` 目录：
- `panda_web.log` - Web服务日志
- `panda_llm.log` - 大模型服务日志
- `panda_factor_server.log` - 因子API服务日志
- `panda_data_hub.log` - 数据清洗服务日志
- `panda_factor.log` - 因子计算服务日志

## 查看日志

```bash
# 查看特定服务的日志
tail -f logs/panda_web.log

# 查看所有服务的日志
tail -f logs/*.log
```

## 故障排除

### 服务启动失败
1. 检查 conda 环境是否正确激活
2. 查看对应服务的日志文件
3. 确保 MongoDB 服务正在运行
4. 检查端口是否被占用

### 常见问题
- **端口占用**: 使用 `lsof -i :端口号` 检查端口占用
- **权限问题**: 确保脚本有执行权限 `chmod +x bin/*.sh`
- **环境问题**: 确保在 `pandafactor` conda 环境中运行

## 环境要求

- Python 3.8+
- Conda 环境: `pandafactor`
- MongoDB 服务运行中
- 所有依赖包已安装

## 快速开始

```bash
# 1. 激活环境
conda activate pandafactor

# 2. 快速启动所有服务
./bin/quick_start.sh

# 3. 查看服务状态
./bin/status_services.sh

# 4. 停止所有服务
./bin/stop_services.sh

# 5. 清理日志文件（可选）
./bin/clean_logs.sh

# 6. 高级日志清理（可选）
./bin/clean_logs_advanced.sh -h  # 查看选项
```

## 维护建议

### 定期清理
- 建议每周或每月运行一次 `clean_logs.sh`
- 日志文件会占用大量磁盘空间
- 清理后服务会自动创建新的日志文件

### 日志备份
- 如需保留重要日志，请在清理前备份
- 可以使用 `cp logs/*.log logs/backup/` 进行备份
- 建议保留最近一周的日志用于问题排查

### 高级清理策略
- 使用 `clean_logs_advanced.sh -o -d 7` 定期清理一周前的日志
- 使用 `clean_logs_advanced.sh -l` 只清理日志文件，保留PID文件
- 使用 `clean_logs_advanced.sh -f` 在自动化脚本中强制清理
