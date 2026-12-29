#!/usr/bin/env bash

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$PROJECT_DIR/scripts/common.sh" || exit 1

echo "======================================"
echo "AI Linux 故障分析系统"
echo "======================================"

echo
echo "===== 第一阶段：系统信息采集 ====="
"$PROJECT_DIR/scripts/collect_system.sh"

echo
echo "===== 第二阶段：系统日志采集 ====="
"$PROJECT_DIR/scripts/collect_logs.sh"

echo
echo "===== 第三阶段：Kubernetes 与容器运行时采集 ====="
"$PROJECT_DIR/scripts/collect_k8s.sh"

echo
echo "======================================"
echo "全部采集任务执行完成"
echo "======================================"

echo
echo "===== 本次生成的报告 ====="
shopt -s nullglob
collected_files=(
    "$LOG_DIR"/system_[0-9]*.log
    "$LOG_DIR"/system_errors_*.log
    "$LOG_DIR"/k8s_runtime_*.log
)

if [ "${#collected_files[@]}" -gt 0 ]; then
    ls -lh "${collected_files[@]}"
else
    echo "未找到采集文件，请检查采集脚本执行结果。"
fi
