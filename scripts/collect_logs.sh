#!/usr/bin/env bash

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$PROJECT_DIR/scripts/common.sh" || exit 1

mkdir -p "$LOG_DIR"

TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
OUTPUT_FILE="$LOG_DIR/system_errors_${TIMESTAMP}.log"

{
    echo "======================================"
    echo "Linux 系统日志采集报告"
    echo "采集时间：$(date '+%Y-%m-%d %H:%M:%S')"
    echo "======================================"

    echo
    echo "===== 1. 最近系统错误日志 ====="
    if command -v journalctl >/dev/null 2>&1; then
        journalctl -p err -n 100 --no-pager 2>&1 || true
    else
        echo "journalctl 命令不可用"
    fi

    echo
    echo "===== 2. 最近服务失败记录 ====="
    if command -v systemctl >/dev/null 2>&1; then
        systemctl --failed --no-pager 2>&1 || true
    else
        echo "systemctl 命令不可用"
    fi

    echo
    echo "===== 3. 最近内核异常信息 ====="
    if command -v dmesg >/dev/null 2>&1; then
        dmesg --level=err,warn 2>&1 | tail -100 || true
    else
        echo "dmesg 命令不可用"
    fi

    echo
    echo "===== 4. 最近登录失败记录 ====="
    if command -v lastb >/dev/null 2>&1; then
        lastb -n 20 2>&1 || true
    else
        echo "lastb 命令不可用"
    fi

    echo
    echo "======================================"
    echo "系统日志采集完成"
    echo "======================================"

} > "$OUTPUT_FILE" 2>&1

echo "系统日志采集完成。"
echo "报告文件：$OUTPUT_FILE"
echo "文件大小：$(du -h "$OUTPUT_FILE" | cut -f1)"
