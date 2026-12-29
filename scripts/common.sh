#!/usr/bin/env bash

# AI Linux 故障诊断系统公共配置模块
# 只读取目录配置，不执行配置文件内容。

# 限制新建文件和目录的默认权限：文件600，目录700。
umask 077

COMMON_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$COMMON_DIR/.." && pwd)"
CONFIG_FILE="$PROJECT_DIR/config/config.conf"

LOG_DIR="logs"
REPORT_DIR="reports"

trim_config_value() {
    local value="$1"
    value="${value#"${value%%[![:space:]]*}"}"
    value="${value%"${value##*[![:space:]]}"}"
    printf '%s' "$value"
}

if [ -f "$CONFIG_FILE" ]; then
    while IFS= read -r line || [ -n "$line" ]; do
        line="${line%$'\r'}"

        case "$line" in
            ""|\#*) continue ;;
        esac

        [[ "$line" == *=* ]] || continue

        key="${line%%=*}"
        value="${line#*=}"

        key="$(trim_config_value "$key")"
        value="$(trim_config_value "$value")"

        case "$key" in
            LOG_DIR)
                if [ -z "$value" ]; then
                    echo "错误：LOG_DIR 配置不能为空" >&2
                    return 1
                fi
                LOG_DIR="$value"
                ;;
            REPORT_DIR)
                if [ -z "$value" ]; then
                    echo "错误：REPORT_DIR 配置不能为空" >&2
                    return 1
                fi
                REPORT_DIR="$value"
                ;;
        esac
    done < "$CONFIG_FILE"
fi

case "$LOG_DIR" in
    /*) ;;
    *) LOG_DIR="$PROJECT_DIR/$LOG_DIR" ;;
esac

case "$REPORT_DIR" in
    /*) ;;
    *) REPORT_DIR="$PROJECT_DIR/$REPORT_DIR" ;;
esac

export PROJECT_DIR LOG_DIR REPORT_DIR
