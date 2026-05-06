#!/bin/bash

# 快速为新 conda 环境配置 CUDA 脚本
# 用法: ./setup_cuda_for_env.sh <env_name> [cuda_version]
# 示例: ./setup_cuda_for_env.sh my-new-env          # 使用配置的默认 CUDA 版本
#       ./setup_cuda_for_env.sh my-new-env 12.4    # 使用 CUDA 12.4（前提是已配置路径）

# Guard: this script requires bash. If invoked via `sh`, re-exec with bash.
if [ -z "${BASH_VERSION:-}" ]; then
    exec bash "$0" "$@"
fi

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

CUDA_MANAGER_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"

if [ -z "$1" ]; then
    echo "用法: $0 <env_name> [cuda_version]"
    echo "示例: $0 my-new-env          # 使用配置的默认 CUDA 版本"
    echo "      $0 my-new-env 12.4    # 使用 CUDA 12.4"
    exit 1
fi

ENV_NAME="$1"

# Load default version from cuda_utils.sh (and optional cuda_config.sh)
if [ -f "$CUDA_MANAGER_DIR/cuda_utils.sh" ]; then
    # shellcheck disable=SC1091
    source "$CUDA_MANAGER_DIR/cuda_utils.sh"
fi

CUDA_VERSION="${2:-${CUDA_DEFAULT_VERSION:-13.0}}"

ENV_PATH="$CONDA_ROOT/envs/$ENV_NAME"

if [ ! -d "$ENV_PATH" ]; then
    echo "❌ 错误: 环境 '$ENV_NAME' 不存在于 $CONDA_ROOT"
    exit 1
fi

# 创建目录
mkdir -p "$ENV_PATH/etc/conda/activate.d"
mkdir -p "$ENV_PATH/etc/conda/deactivate.d"

# 根据版本选择设置函数/消息
DEFAULT_VER="${CUDA_DEFAULT_VERSION:-13.0}"
if [ "$CUDA_VERSION" = "$DEFAULT_VER" ] || [ "$CUDA_VERSION" = "default" ]; then
    SETUP_LINE="setup_default_cuda"
    ACTIVATE_MSG="🔄 Using default CUDA $DEFAULT_VER"
    CUDA_VERSION="$DEFAULT_VER"
else
    SETUP_LINE="setup_cuda_version \"$CUDA_VERSION\""
    ACTIVATE_MSG="🔄 Switched to CUDA $CUDA_VERSION"
fi
DEACTIVATE_MSG="🔄 Back to default CUDA $DEFAULT_VER"

# Validate the configured version has a known/valid path.
if command -v _cuda_lookup_path_for_version >/dev/null 2>&1; then
    CUDA_PATH="$(_cuda_lookup_path_for_version "$CUDA_VERSION" 2>/dev/null || true)"
    if [ -z "$CUDA_PATH" ] || [ ! -d "$CUDA_PATH" ]; then
        echo "❌ 错误: CUDA $CUDA_VERSION 未配置或路径不存在。" >&2
        echo "   先复制模板并编辑：" >&2
        echo "     cp $CUDA_MANAGER_DIR/cuda_config.sh.example $CUDA_MANAGER_DIR/cuda_config.sh" >&2
        echo "   或设置对应环境变量（例如 CUDA_1204_PATH）。" >&2
        exit 1
    fi
fi

# 创建 activate 脚本
cat > "$ENV_PATH/etc/conda/activate.d/cuda.sh" << EOF
#!/bin/bash
source "$CUDA_MANAGER_DIR/cuda_utils.sh"
if ! $SETUP_LINE; then
  echo "❌ Failed to switch CUDA (requested: $CUDA_VERSION)" >&2
  return 1
fi
echo "$ACTIVATE_MSG"
EOF

# 创建 deactivate 脚本
cat > "$ENV_PATH/etc/conda/deactivate.d/cuda.sh" << EOF
#!/bin/bash
source "$CUDA_MANAGER_DIR/cuda_utils.sh"
if ! setup_default_cuda; then
  echo "❌ Failed to switch back to default CUDA ($DEFAULT_VER)" >&2
  return 1
fi
echo "$DEACTIVATE_MSG"
EOF

# 设置执行权限
chmod +x "$ENV_PATH/etc/conda/activate.d/cuda.sh"
chmod +x "$ENV_PATH/etc/conda/deactivate.d/cuda.sh"

echo "✅ 已为环境 '$ENV_NAME' 配置 CUDA $CUDA_VERSION"
echo "   Conda root: $CONDA_ROOT"
