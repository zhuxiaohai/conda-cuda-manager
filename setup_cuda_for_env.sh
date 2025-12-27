#!/bin/bash

# 快速为新 conda 环境配置 CUDA 脚本
# 用法: ./setup_cuda_for_env.sh <env_name> [cuda_version]
# 示例: ./setup_cuda_for_env.sh my-new-env          # 使用默认 CUDA 13.0
#       ./setup_cuda_for_env.sh my-new-env 12.4    # 使用 CUDA 12.4

# 自动检测 conda 路径
if [ -n "$CONDA_EXE" ]; then
    # 从 CONDA_EXE 推断
    CONDA_ROOT=$(dirname $(dirname "$CONDA_EXE"))
elif [ -n "$CONDA_PREFIX" ]; then
    # 如果是 base 环境，CONDA_PREFIX 就是 conda root
    if [[ "$CONDA_PREFIX" =~ /envs/ ]]; then
        CONDA_ROOT=$(dirname $(dirname "$CONDA_PREFIX"))
    else
        CONDA_ROOT="$CONDA_PREFIX"
    fi
else
    # 默认位置
    CONDA_ROOT="$HOME/miniforge3"
    if [ ! -d "$CONDA_ROOT" ]; then
        CONDA_ROOT="$HOME/anaconda3"
    fi
    if [ ! -d "$CONDA_ROOT" ]; then
        CONDA_ROOT="$HOME/miniconda3"
    fi
fi

if [ -z "$1" ]; then
    echo "用法: $0 <env_name> [cuda_version]"
    echo "示例: $0 my-new-env          # 使用默认 CUDA 13.0"
    echo "      $0 my-new-env 12.4    # 使用 CUDA 12.4"
    exit 1
fi

ENV_NAME="$1"
CUDA_VERSION="${2:-13.0}"  # 默认 13.0

ENV_PATH="$CONDA_ROOT/envs/$ENV_NAME"

if [ ! -d "$ENV_PATH" ]; then
    echo "❌ 错误: 环境 '$ENV_NAME' 不存在于 $CONDA_ROOT"
    exit 1
fi

# 创建目录
mkdir -p "$ENV_PATH/etc/conda/activate.d"
mkdir -p "$ENV_PATH/etc/conda/deactivate.d"

# 根据版本选择设置函数
if [ "$CUDA_VERSION" = "12.4" ]; then
    SETUP_FUNC="setup_cuda_1204"
    ACTIVATE_MSG="🔄 Switched to CUDA 12.4"
    DEACTIVATE_MSG="🔄 Switched back to CUDA 13.0"
else
    SETUP_FUNC="setup_default_cuda"
    ACTIVATE_MSG="🔄 Using default CUDA 13.0"
    DEACTIVATE_MSG="🔄 Back to default CUDA 13.0"
fi

# 创建 activate 脚本
cat > "$ENV_PATH/etc/conda/activate.d/cuda.sh" << EOF
#!/bin/bash
source "$CONDA_ROOT/etc/conda/cuda_utils.sh"
$SETUP_FUNC
echo "$ACTIVATE_MSG"
EOF

# 创建 deactivate 脚本
cat > "$ENV_PATH/etc/conda/deactivate.d/cuda.sh" << EOF
#!/bin/bash
source "$CONDA_ROOT/etc/conda/cuda_utils.sh"
setup_default_cuda
echo "$DEACTIVATE_MSG"
EOF

# 设置执行权限
chmod +x "$ENV_PATH/etc/conda/activate.d/cuda.sh"
chmod +x "$ENV_PATH/etc/conda/deactivate.d/cuda.sh"

echo "✅ 已为环境 '$ENV_NAME' 配置 CUDA $CUDA_VERSION"
echo "   Conda root: $CONDA_ROOT"
