#!/usr/bin/env bash

set -euo pipefail

# 获取项目根目录并加载公共配置
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$PROJECT_DIR/scripts/common.sh" || exit 1

# 创建日志目录
mkdir -p "$LOG_DIR"

# 生成报告文件名
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
OUTPUT_FILE="$LOG_DIR/system_${TIMESTAMP}.log"

# 开始采集系统信息
{
    echo "======================================"
    echo "Linux 系统信息巡检报告"
    echo "采集时间：$(date '+%Y-%m-%d %H:%M:%S')"
    echo "======================================"

    echo
    echo "===== 1. 主机基本信息 ====="
    echo "主机名：$(hostname)"
    echo "系统版本："
    grep PRETTY_NAME /etc/os-release | cut -d '"' -f 2
    echo "内核版本：$(uname -r)"
    echo "系统架构：$(uname -m)"
    echo "运行时间：$(uptime -p 2>/dev/null || uptime)"

    echo
    echo "===== 2. CPU 信息 ====="
    echo "CPU 核心数：$(nproc)"
    echo "系统负载：$(uptime | awk -F 'load average:' '{print $2}')"

    echo
    echo "===== 2.1 CPU 详细信息 ====="
    lscpu 2>&1 || true

    echo
    echo "===== 2.2 CPU 连续采样（vmstat，每 2 秒一次） ====="
    if command -v vmstat >/dev/null 2>&1; then
        echo "说明：vmstat 第一条数据为系统启动以来的平均值，后续数据为采样间隔数据。"
        vmstat 2 6
    else
        echo "vmstat 未安装，跳过 CPU 连续采样。"
    fi

    echo
    echo "===== 2.3 CPU 占用较高的进程 ====="
    ps -eo pid,comm,%cpu,%mem --sort=-%cpu | head -10

    echo
    echo "===== 3. 内存使用情况 ====="
    free -h

    echo
    echo "===== 4. 磁盘使用情况 ====="
    df -hT

    echo
    echo "===== 5. Inode 使用情况 ====="
    df -ih

    echo
    echo "===== 6. 资源占用较高的进程 ====="
    ps aux --sort=-%cpu | head -6

    echo
    echo "===== 7. 内存占用较高的进程 ====="
    ps aux --sort=-%mem | head -6

    echo
    echo "======================================"
    echo "系统信息采集完成"
    echo "======================================"

} > "$OUTPUT_FILE" 2>&1

echo "系统信息采集完成。"
echo "报告文件：$OUTPUT_FILE"
echo "文件大小：$(du -h "$OUTPUT_FILE" | cut -f1)"
