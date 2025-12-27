#!/bin/bash

# 批量为现有 conda 环境配置 CUDA
# 使用方法：
#   ./install.sh              # 交互式配置
#   ./install.sh --auto       # 自动配置（所有环境使用默认 CUDA）

set -e

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 自动检测 conda 路径
detect_conda_root() {
    if [ -n "$CONDA_EXE" ]; then
        CONDA_ROOT=$(dirname $(dirname "$CONDA_EXE"))
    elif [ -n "$CONDA_PREFIX" ]; then
        # 如果是 base 环境，CONDA_PREFIX 就是 conda root
        if [[ "$CONDA_PREFIX" =~ /envs/ ]]; then
            CONDA_ROOT=$(dirname $(dirname "$CONDA_PREFIX"))
        else
            CONDA_ROOT="$CONDA_PREFIX"
        fi
    else
        # 尝试常见位置
        for path in "$HOME/miniforge3" "$HOME/anaconda3" "$HOME/miniconda3"; do
            if [ -d "$path" ]; then
                CONDA_ROOT="$path"
                break
            fi
        done
    fi
    
    if [ -z "$CONDA_ROOT" ] || [ ! -d "$CONDA_ROOT" ]; then
        echo -e "${RED}错误: 无法检测到 conda 安装路径${NC}"
        echo "请手动设置: export CONDA_ROOT=/path/to/conda"
        exit 1
    fi
    
    echo -e "${GREEN}✓ 检测到 Conda root: $CONDA_ROOT${NC}"
}

# 获取所有环境（除了 base）
get_environments() {
    conda env list | grep -v "^#" | awk '{print $1}' | grep -v "^$" | grep -v "^base$"
}

# 检查环境是否已配置
is_configured() {
    local env_name="$1"
    local script_path="$CONDA_ROOT/envs/$env_name/etc/conda/activate.d/cuda.sh"
    [ -f "$script_path" ]
}

# 配置单个环境
configure_env() {
    local env_name="$1"
    local cuda_version="$2"
    
    echo -e "${BLUE}配置环境: $env_name (CUDA $cuda_version)${NC}"
    "$CONDA_ROOT/etc/conda/setup_cuda_for_env.sh" "$env_name" "$cuda_version"
}

# 交互式模式
interactive_mode() {
    echo -e "${YELLOW}=== Conda CUDA 配置向导 ===${NC}"
    echo
    
    local envs=$(get_environments)
    
    if [ -z "$envs" ]; then
        echo -e "${YELLOW}没有找到需要配置的环境（base 除外）${NC}"
        exit 0
    fi
    
    echo "发现以下环境："
    echo "$envs" | nl
    echo
    
    for env in $envs; do
        if is_configured "$env"; then
            echo -e "${GREEN}✓ $env 已配置${NC}"
            read -p "是否重新配置? [y/N] " -n 1 -r
            echo
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                continue
            fi
        fi
        
        echo -e "${YELLOW}配置环境: $env${NC}"
        echo "选择 CUDA 版本："
        echo "  1) CUDA 13.0 (默认)"
        echo "  2) CUDA 12.4"
        echo "  3) 跳过"
        read -p "请选择 [1-3]: " -n 1 -r
        echo
        
        case $REPLY in
            1)
                configure_env "$env" "13.0"
                ;;
            2)
                configure_env "$env" "12.4"
                ;;
            3)
                echo "跳过 $env"
                ;;
            *)
                echo -e "${YELLOW}无效选择，跳过 $env${NC}"
                ;;
        esac
        echo
    done
    
    echo -e "${GREEN}=== 配置完成 ===${NC}"
}

# 自动模式
auto_mode() {
    local cuda_version="${1:-13.0}"
    
    echo -e "${YELLOW}=== 自动配置模式 (CUDA $cuda_version) ===${NC}"
    echo
    
    local envs=$(get_environments)
    
    if [ -z "$envs" ]; then
        echo -e "${YELLOW}没有找到需要配置的环境${NC}"
        exit 0
    fi
    
    for env in $envs; do
        if is_configured "$env"; then
            echo -e "${YELLOW}⊙ $env 已配置，跳过${NC}"
        else
            configure_env "$env" "$cuda_version"
        fi
    done
    
    echo
    echo -e "${GREEN}=== 配置完成 ===${NC}"
}

# 显示帮助
show_help() {
    cat << EOF
Conda CUDA 批量配置工具

用法:
  $0                    交互式配置所有环境
  $0 --auto            自动配置（默认 CUDA 13.0）
  $0 --auto 12.4       自动配置（指定版本）
  $0 --help            显示此帮助

示例:
  $0                   # 逐个询问每个环境的配置
  $0 --auto            # 所有环境使用 CUDA 13.0
  $0 --auto 12.4       # 所有环境使用 CUDA 12.4

注意:
  - base 环境不会被配置（使用 ~/.bashrc 中的默认配置）
  - 已配置的环境在自动模式下会被跳过
  - 在交互模式下可以选择重新配置已有环境

EOF
}

# 主函数
main() {
    # 检测 conda 路径
    detect_conda_root
    
    # 检查核心文件
    if [ ! -f "$CONDA_ROOT/etc/conda/cuda_utils.sh" ]; then
        echo -e "${RED}错误: 找不到 cuda_utils.sh${NC}"
        echo "请确保核心文件已正确放置在 $CONDA_ROOT/etc/conda/"
        exit 1
    fi
    
    if [ ! -f "$CONDA_ROOT/etc/conda/setup_cuda_for_env.sh" ]; then
        echo -e "${RED}错误: 找不到 setup_cuda_for_env.sh${NC}"
        exit 1
    fi
    
    # 确保脚本可执行
    chmod +x "$CONDA_ROOT/etc/conda/setup_cuda_for_env.sh"
    chmod +x "$CONDA_ROOT/etc/conda/cuda_utils.sh"
    
    # 解析参数
    case "${1:-}" in
        --help|-h)
            show_help
            ;;
        --auto|-a)
            auto_mode "${2:-13.0}"
            ;;
        "")
            interactive_mode
            ;;
        *)
            echo -e "${RED}未知选项: $1${NC}"
            echo "使用 --help 查看帮助"
            exit 1
            ;;
    esac
}

main "$@"

