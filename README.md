# AI Linux 故障诊断系统

一个基于 Shell、Python 和 DeepSeek API 的 Linux 故障信息采集与辅助分析项目。

项目通过 Shell 脚本采集 Linux 系统状态、常见日志以及 Kubernetes / 容器运行时相关信息，再由 Python 程序调用大模型分析采集结果，生成 Markdown 格式的故障诊断报告。

本项目是个人学习和实践作品，主要用于练习 Linux 运维、Shell 自动化、Python、日志分析和 AI 辅助故障排查，不是生产级监控或自动修复平台。

## 一、核心功能

### 1. Linux 系统信息采集

通过 Shell 脚本采集常见系统运行信息：

- CPU、内存和系统负载
- 磁盘空间和文件系统信息
- 系统运行状态
- 常见系统服务状态

具体采集内容以脚本实际实现为准。

### 2. 系统日志采集

采集常见系统日志和错误信息，辅助定位服务异常、系统错误等问题。

### 3. Kubernetes / 容器运行时信息采集

尝试采集 Kubernetes 和容器运行时相关状态。

采集内容取决于当前服务器安装的组件、运行环境和执行权限。未安装相关组件时，不代表采集程序能够提供完整的 Kubernetes 集群诊断。

### 4. AI 辅助故障分析

使用 Python 调用兼容 OpenAI SDK 的 DeepSeek API：

- 读取最新的系统采集结果
- 读取最新的日志采集结果
- 读取最新的 Kubernetes / 容器运行时采集结果
- 支持传入人工补充的故障背景
- 根据采集证据生成故障分析报告
- 输出问题分类、排查建议和风险汇总

AI 仅提供辅助分析和排查建议，不会自动执行修复操作。

### 5. 诊断报告结构校验

提供独立的 Python 报告校验程序，检查报告的结构和编号一致性：

- 必要章节是否存在
- 问题编号是否连续
- 优先级编号是否连续
- 摘要统计与问题分类是否一致
- 排查建议和风险汇总是否与问题对应

注意：报告校验只检查结构和内容之间的编号、统计一致性，不判断 AI 给出的故障结论在技术上是否正确。

## 二、工作流程

```mermaid
flowchart TD
    A[运行 collect.sh] --> B[系统信息采集]
    A --> C[系统日志采集]
    A --> D[Kubernetes / 容器运行时采集]
    B --> E[采集结果保存到 logs]
    C --> E
    D --> E
    E --> F[运行 ai/analyze.py]
    G[可选：人工故障背景] --> F
    F --> H[调用 DeepSeek API]
    H --> I[生成 Markdown 诊断报告]
    I --> J[执行报告结构校验]
    J --> K[输出校验结果]
```

主要程序职责：

- `collect.sh`：负责采集信息。
- `ai/analyze.py`：负责调用 AI 分析信息。
- `ai/validate_report.py`：负责检查诊断报告结构。

## 三、技术栈

| 技术 | 用途 |
|---|---|
| Linux | 项目运行环境 |
| Bash / Shell | 系统信息与日志采集 |
| Python 3 | AI 分析和报告校验 |
| OpenAI Python SDK | 调用兼容 OpenAI 接口的模型服务 |
| python-dotenv | 加载环境变量 |
| DeepSeek API | AI 故障辅助分析 |
| Markdown | 诊断报告输出 |
| Git | 项目版本管理 |

## 四、项目目录

~~~text
ai-linux-diagnosis/
├── ai/
│   ├── analyze.py
│   └── validate_report.py
├── scripts/
│   ├── collect_system.sh
│   ├── collect_logs.sh
│   └── collect_k8s.sh
├── config/
│   └── config.conf
├── logs/
├── reports/
├── collect.sh
├── requirements.txt
├── .env                 # 本地配置文件，不提交
├── .env.example         # 环境变量配置模板
├── .gitignore
└── README.md
~~~

## 五、环境准备

建议环境：

- Linux：CentOS 9 或兼容的 Linux 发行版
- Python：3.9 或更高版本，具体以依赖兼容性为准
- pip
- 可访问 DeepSeek API 的网络环境
- DeepSeek API Key

部分系统信息和日志采集需要 root 权限或相应的系统读取权限。

## 六、安装部署

### 1. 获取项目

~~~bash
git clone git@github.com:xlie262533-debug/ai-linux-diagnosis.git
cd ai-linux-diagnosis
~~~

### 2. 创建 Python 虚拟环境

~~~bash
python3 -m venv .venv
source .venv/bin/activate
~~~

### 3. 安装 Python 依赖

~~~bash
python -m pip install --upgrade pip
pip install -r requirements.txt
~~~

### 4. 配置 DeepSeek API

~~~bash
cp .env.example .env
chmod 600 .env
vi .env
~~~

填写自己的 API 配置：

~~~ini
DEEPSEEK_API_KEY=你的DeepSeek_API_Key
DEEPSEEK_BASE_URL=https://api.deepseek.com
DEEPSEEK_MODEL=填写当前账号可用的模型名称
~~~

模型名称以 DeepSeek 官方当前支持的模型为准。

不要将真实 API Key 提交到 GitHub。

## 七、运行项目

### 配置文件说明

项目配置文件位于 `config/config.conf`：

| 配置项 | 默认值 | 说明 |
|---|---|---|
| `LOG_DIR` | `logs` | 采集日志目录 |
| `REPORT_DIR` | `reports` | AI 诊断报告输出目录 |
| `API_TIMEOUT` | `60` | API 请求超时时间，单位为秒 |
| `MAX_LOG_CHARS` | `40000` | 发送给 AI 的最大日志字符数 |

目录配置支持相对路径和绝对路径：

- 相对路径以项目根目录为基准，例如 `logs`。
- 绝对路径直接使用指定位置，例如 `/data/ai-diagnosis/logs`。

修改配置后，程序会按照配置指定的位置读取采集文件和保存诊断报告。

### 1. 执行信息采集

~~~bash
./collect.sh
~~~

脚本负责执行 Linux 系统信息、系统日志以及 Kubernetes / 容器运行时相关信息采集。

采集结果默认保存在 `logs/` 目录。

采集目录可通过 `config/config.conf` 中的 `LOG_DIR` 修改。

部分采集内容可能需要 root 权限。

### 2. 执行 AI 故障分析

~~~bash
.venv/bin/python ai/analyze.py
~~~

程序读取最新的采集文件，调用 DeepSeek API 并生成诊断报告。

报告默认保存在 `reports/` 目录。

报告输出目录可通过 `config/config.conf` 中的 `REPORT_DIR` 修改。

### 3. 补充人工故障背景

如果已知故障发生的背景，可以创建文本文件：

~~~bash
umask 077
cat > logs/operator_context.txt <<'EOF'
本次故障背景：

1. 运维人员观察到服务器负载异常。
2. 本次排查由运维人员主动发起。
3. 请结合采集到的系统信息和日志进行分析。
4. 不要将未经验证的推测当作已确认故障。
EOF
~~~

人工背景文件用于补充 AI 分析所需的上下文。

程序不会自动读取 `logs/operator_context.txt`，需要通过 `--context` 参数显式指定：

~~~bash
.venv/bin/python ai/analyze.py --context logs/operator_context.txt
~~~

也可以指定其他文本文件路径。

### 4. 执行报告结构校验

~~~bash
LATEST_REPORT=$(find reports -maxdepth 1 -type f -name 'ai_diagnosis_*.md' -printf '%T@ %p\n' | sort -nr | head -n 1 | cut -d' ' -f2-)

if [ -z "$LATEST_REPORT" ]; then
    echo "未找到诊断报告，请先执行 AI 故障分析。"
    exit 1
fi

.venv/bin/python ai/validate_report.py "$LATEST_REPORT"
~~~

校验程序用于检查诊断报告的结构、编号和统计一致性。

具体校验范围以程序实际实现为准。

## 八、项目特点

1. Shell 与 Python 配合，实现 Linux 故障信息采集和分析流程。
2. 将系统信息、日志和人工故障背景结合起来，补充 AI 分析上下文。
3. 使用 DeepSeek API 实现 AI 辅助故障分析。
4. 将诊断报告结构校验独立出来，检查报告格式和统计一致性。
5. 采用模块化脚本结构，方便后续增加新的采集和分析功能。

## 九、项目限制

- AI 分析结果可能存在误判，需要运维人员结合实际环境验证。
- 诊断结果依赖采集信息的完整性和准确性。
- Kubernetes 相关分析受当前环境和采集权限限制。
- 报告结构校验不等于故障结论正确性校验。
- 当前项目不提供自动故障修复功能。
- 不建议未经安全审查直接用于生产环境。

## 十、后续改进方向

- 增加更多 Linux 常见故障采集项。
- 优化日志过滤和异常信息提取。
- 增强 AI 分析结果的证据引用能力。
- 完善诊断报告校验规则。
- 增加历史诊断记录和结果对比功能。
- 优化异常处理和 API 调用稳定性。

## 十一、项目说明

本项目为个人学习和实践项目，主要用于展示 Linux 运维、Shell 自动化、Python 开发以及 AI 辅助故障分析方面的学习成果。

项目功能和技术实现以实际代码为准。
