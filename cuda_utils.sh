#!/bin/bash

# 共享的 CUDA 工具函数
# 通用版本 - 使用环境变量而不是硬编码路径

# 从 PATH 中移除所有 CUDA 相关路径
remove_cuda_from_path() {
    echo "$1" | tr ':' '\n' | grep -iv '/cuda' | tr '\n' ':' | sed 's/:$//' | sed 's/^://'
}

# 设置默认 CUDA 13.0（系统默认）
setup_default_cuda() {
    export PATH=$(remove_cuda_from_path "$PATH")
    export LD_LIBRARY_PATH=$(remove_cuda_from_path "$LD_LIBRARY_PATH")
    
    export CUDA_HOME=/usr/local/cuda-13.0
    export PATH=/usr/local/cuda-13.0/bin:$PATH
    export LD_LIBRARY_PATH=/usr/local/cuda-13.0/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}
}

# 设置 CUDA 12.4（自定义安装）
setup_cuda_1204() {
    export PATH=$(remove_cuda_from_path "$PATH")
    export LD_LIBRARY_PATH=$(remove_cuda_from_path "$LD_LIBRARY_PATH")
    
    # 使用环境变量 CUDA_1204_PATH，如果未设置则使用默认值
    local cuda_path="${CUDA_1204_PATH:-$HOME/programdata/cuda1204}"
    
    export CUDA_HOME="$cuda_path"
    export PATH="$cuda_path/bin:$PATH"
    export LD_LIBRARY_PATH="$cuda_path/lib64${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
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
