#!/usr/bin/env bash

set -uo pipefail

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$PROJECT_DIR/scripts/common.sh" || exit 1

mkdir -p "$LOG_DIR"

TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
OUTPUT_FILE="$LOG_DIR/k8s_runtime_${TIMESTAMP}.log"

{
    echo "======================================"
    echo "Kubernetes 与容器运行时采集报告"
    echo "采集时间：$(date '+%Y-%m-%d %H:%M:%S')"
    echo "======================================"

    echo
    echo "===== 1. 容器相关服务状态 ====="

    for service in docker containerd kubelet; do
        echo
        echo "--- $service ---"

        if systemctl list-unit-files "${service}.service" --no-legend 2>/dev/null \
            | grep -q "${service}.service"; then
            echo "运行状态：$(systemctl is-active "$service" 2>&1 || true)"
            echo "开机启动：$(systemctl is-enabled "$service" 2>&1 || true)"
        else
            echo "未发现该服务单元"
        fi
    done

    echo
    echo "===== 2. kubelet 容器运行时配置 ====="

    KUBELET_CONFIG="/var/lib/kubelet/config.yaml"

    if [ -f "$KUBELET_CONFIG" ]; then
        grep -n 'containerRuntimeEndpoint' "$KUBELET_CONFIG" \
            || echo "未找到 containerRuntimeEndpoint 配置"
    else
        echo "kubelet 配置文件不存在"
    fi

    echo
    echo "===== 3. containerd 运行时信息 ====="

    if command -v crictl >/dev/null 2>&1; then
        CRI_ENDPOINT="unix:///var/run/containerd/containerd.sock"

        echo "--- crictl 版本 ---"
        crictl --version 2>&1 || true

        echo
        echo "--- CRI 运行时状态 ---"
        crictl --runtime-endpoint "$CRI_ENDPOINT" info 2>&1 \
            | grep -iE '"runtimeName"|"runtimeVersion"|"runtimeApiVersion"|"lastCNILoadStatus"' \
            || echo "未能提取运行时状态字段"

        echo
        echo "--- 容器列表 ---"
        crictl --runtime-endpoint "$CRI_ENDPOINT" ps -a 2>&1 || true
    else
        echo "crictl 命令不可用"
    fi

    echo
    echo "===== 4. Kubernetes 节点状态 ====="

    if command -v kubectl >/dev/null 2>&1; then
        kubectl get nodes -o wide 2>&1 || true

        echo
        echo "===== 5. Kubernetes Pod 状态和重启次数 ====="

        kubectl get pods -A \
            -o custom-columns='NAMESPACE:.metadata.namespace,NAME:.metadata.name,STATUS:.status.phase,RESTARTS:.status.containerStatuses[*].restartCount,NODE:.spec.nodeName' \
            2>&1 || true
    else
        echo "kubectl 命令不可用"
    fi

    echo
    echo "===== 6. 内核 OOM 相关记录 ====="

    if command -v journalctl >/dev/null 2>&1; then
        journalctl -k --no-pager 2>&1 \
            | grep -iE 'out of memory|oom-kill|oom killer|killed process' \
            | tail -30

        PIPE_STATUS=("${PIPESTATUS[@]}")

        if [ "${PIPE_STATUS[0]}" -ne 0 ]; then
            echo "内核日志读取失败，退出码：${PIPE_STATUS[0]}"
        elif [ "${PIPE_STATUS[1]}" -ne 0 ]; then
            echo "当前可读取的内核日志中未发现匹配的 OOM 记录"
        fi
    else
        echo "journalctl 命令不可用"
    fi

    echo
    echo "======================================"
    echo "Kubernetes 与容器运行时采集完成"
    echo "======================================"

} > "$OUTPUT_FILE" 2>&1

echo "Kubernetes 与容器运行时采集完成。"
echo "报告文件：$OUTPUT_FILE"
echo "文件大小：$(du -h "$OUTPUT_FILE" | cut -f1)"
