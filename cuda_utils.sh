#!/bin/bash

# 共享的 CUDA 工具函数
# 通用版本 - 使用环境变量而不是硬编码路径

# Load optional config from same directory as this script.
_cuda_utils_script_dir() {
    cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd
}

CUDA_UTILS_DIR="$(_cuda_utils_script_dir)"

# Optional user config (version->path mapping, default version, etc.)
# This file is user-local and usually gitignored.
if [ -f "$CUDA_UTILS_DIR/cuda_config.sh" ]; then
    # shellcheck disable=SC1091
    source "$CUDA_UTILS_DIR/cuda_config.sh"
fi

# Built-in defaults if config doesn't define mapping.
if ! declare -p CUDA_VERSION_PATHS >/dev/null 2>&1; then
    declare -Ag CUDA_VERSION_PATHS=(
        ["13.0"]="/usr/local/cuda-13.0"
        ["12.4"]="${CUDA_1204_PATH:-$HOME/programdata/cuda1204}"
    )
fi

# Default version (can be overridden by env var)
CUDA_DEFAULT_VERSION="${CUDA_DEFAULT_VERSION:-13.0}"

# 从 PATH 中移除所有 CUDA 相关路径
remove_cuda_from_path() {
    echo "$1" | tr ':' '\n' | grep -iv '/cuda' | tr '\n' ':' | sed 's/:$//' | sed 's/^://'
}

_cuda_lookup_path_for_version() {
    local ver="$1"

    # First: config mapping
    if [ -n "${CUDA_VERSION_PATHS[$ver]+x}" ] && [ -n "${CUDA_VERSION_PATHS[$ver]}" ]; then
        echo "${CUDA_VERSION_PATHS[$ver]}"
        return 0
    fi

    # Second: env var patterns (keep compatibility with CUDA_1204_PATH style)
    local major="${ver%%.*}"
    local minor="${ver#*.}"
    if [ "$minor" = "$ver" ]; then
        minor="0"
    fi
    # Numeric forms:
    # - "12.4" -> compact=124, mm=1204
    # - "13.0" -> compact=130, mm=1300
    local compact="${major}${minor}"
    local mm
    mm="$(printf "%d%02d" "$major" "$minor" 2>/dev/null || echo "")"
    local underscore="${major}_${minor}"

    local var
    for var in \
        "CUDA_${mm}_PATH" \
        "CUDA_${underscore}_PATH" \
        "CUDA_${compact}_PATH" \
        "CUDA_${mm}0_PATH"
    do
        if [ -n "${!var:-}" ]; then
            echo "${!var}"
            return 0
        fi
    done

    return 1
}

# Setup CUDA by version string (must exist in mapping or env vars)
setup_cuda_version() {
    local ver="$1"
    if [ -z "$ver" ]; then
        echo "错误: setup_cuda_version 需要版本号参数 (例如 12.4 / 13.0)" >&2
        return 1
    fi

    local cuda_path
    cuda_path="$(_cuda_lookup_path_for_version "$ver")" || true

    if [ -z "$cuda_path" ]; then
        echo "错误: 未配置 CUDA 版本 '$ver' 的安装路径。" >&2
        echo "请在 $CUDA_UTILS_DIR/cuda_config.sh 中添加 CUDA_VERSION_PATHS 映射，或设置对应环境变量（如 CUDA_1204_PATH）。" >&2
        return 1
    fi

    if [ ! -d "$cuda_path" ]; then
        echo "错误: CUDA 路径不存在: $cuda_path (version=$ver)" >&2
        return 1
    fi

    export PATH=$(remove_cuda_from_path "$PATH")
    export LD_LIBRARY_PATH=$(remove_cuda_from_path "$LD_LIBRARY_PATH")

    export CUDA_HOME="$cuda_path"
    export PATH="$cuda_path/bin:$PATH"
    export LD_LIBRARY_PATH="$cuda_path/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
}

# 设置默认 CUDA（由 CUDA_DEFAULT_VERSION 控制）
setup_default_cuda() {
    setup_cuda_version "$CUDA_DEFAULT_VERSION"
}

# 通用的 CUDA 版本设置函数
# 用法: setup_cuda_custom "/path/to/cuda"
setup_cuda_custom() {
    local cuda_path="$1"
    
    if [ -z "$cuda_path" ]; then
        echo "错误: setup_cuda_custom 需要 CUDA 路径参数" >&2
        return 1
    fi
    
    if [ ! -d "$cuda_path" ]; then
        echo "警告: CUDA 路径不存在: $cuda_path" >&2
        return 1
    fi
    
    export PATH=$(remove_cuda_from_path "$PATH")
    export LD_LIBRARY_PATH=$(remove_cuda_from_path "$LD_LIBRARY_PATH")
    
    export CUDA_HOME="$cuda_path"
    export PATH="$cuda_path/bin:$PATH"
    export LD_LIBRARY_PATH="$cuda_path/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
}

# List available versions (from mapping keys)
list_cuda_versions() {
    local v
    for v in "${!CUDA_VERSION_PATHS[@]}"; do
        echo "$v"
    done | sort -V
}
