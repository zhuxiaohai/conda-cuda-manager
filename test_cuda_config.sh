#!/bin/bash

# 测试所有 conda 环境的 CUDA 配置

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# 自动检测 conda 路径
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
    for path in "$HOME/miniforge3" "$HOME/anaconda3" "$HOME/miniconda3"; do
        if [ -d "$path" ]; then
            CONDA_ROOT="$path"
            break
        fi
    done
fi

if [ -z "$CONDA_ROOT" ] || [ ! -d "$CONDA_ROOT" ]; then
    echo -e "${RED}错误: 无法检测到 conda 安装路径${NC}"
    exit 1
fi

echo -e "${CYAN}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║     Testing CUDA Configuration for Conda Environments      ║${NC}"
echo -e "${CYAN}╚════════════════════════════════════════════════════════════╝${NC}"
echo
echo -e "${BLUE}Conda Root: $CONDA_ROOT${NC}"
echo

# 获取所有环境
ENVS=$(conda env list | grep -v "^#" | awk '{print $1}' | grep -v "^$")

# 统计
TOTAL=0
CONFIGURED=0
WORKING=0
FAILED=0

for ENV in $ENVS; do
    ((TOTAL++))
    
    echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${CYAN}Environment: ${BLUE}$ENV${NC}"
    echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    
    # 检查是否是 base 环境
    if [ "$ENV" = "base" ]; then
        echo -e "${BLUE}  ℹ  Base environment - using ~/.bashrc default${NC}"
        
        # 在 base 环境中测试
        NVCC_PATH=$(which nvcc 2>/dev/null || echo "")
        if [ -n "$NVCC_PATH" ]; then
            echo -e "${GREEN}  ✓  nvcc: $NVCC_PATH${NC}"
            CUDA_VERSION=$($NVCC_PATH --version 2>/dev/null | grep "release" | awk '{print $5}' | tr -d ',' || echo "unknown")
            echo -e "${GREEN}  ✓  CUDA version: $CUDA_VERSION${NC}"
            ((WORKING++))
        else
            echo -e "${RED}  ✗  nvcc not found${NC}"
            ((FAILED++))
        fi
        echo
        continue
    fi
    
    # 检查配置文件
    ACTIVATE_SCRIPT="$CONDA_ROOT/envs/$ENV/etc/conda/activate.d/cuda.sh"
    DEACTIVATE_SCRIPT="$CONDA_ROOT/envs/$ENV/etc/conda/deactivate.d/cuda.sh"
    
    if [ ! -f "$ACTIVATE_SCRIPT" ]; then
        echo -e "${RED}  ✗  Not configured (no activate script)${NC}"
        echo -e "${YELLOW}  →  Run: $CONDA_ROOT/etc/conda/setup_cuda_for_env.sh $ENV${NC}"
        echo
        continue
    fi
    
    ((CONFIGURED++))
    echo -e "${GREEN}  ✓  Configuration files found${NC}"
    
    # 检查脚本是否可执行
    if [ ! -x "$ACTIVATE_SCRIPT" ]; then
        echo -e "${YELLOW}  ⚠  Activate script not executable${NC}"
        chmod +x "$ACTIVATE_SCRIPT"
        echo -e "${GREEN}  ✓  Fixed permissions${NC}"
    fi
    
    # 检查配置的 CUDA 版本
    if grep -q "setup_cuda_1204" "$ACTIVATE_SCRIPT"; then
        EXPECTED_CUDA="12.4"
    elif grep -q "setup_default_cuda" "$ACTIVATE_SCRIPT"; then
        EXPECTED_CUDA="13.0 (default)"
    elif grep -q "setup_cuda_custom" "$ACTIVATE_SCRIPT"; then
        EXPECTED_CUDA="custom"
    else
        EXPECTED_CUDA="unknown"
    fi
    echo -e "${BLUE}  →  Expected CUDA: $EXPECTED_CUDA${NC}"
    
    # 激活环境并测试
    echo -e "${BLUE}  →  Testing activation...${NC}"
    
    # 使用子 shell 进行测试，避免影响当前环境
    TEST_RESULT=$(bash -c "
        eval \"\$(conda shell.bash hook)\"
        conda activate $ENV 2>&1 | grep -E '(🔄|Switched|Using)' || true
        NVCC_PATH=\$(which nvcc 2>/dev/null || echo '')
        if [ -n \"\$NVCC_PATH\" ]; then
            echo \"NVCC:\$NVCC_PATH\"
            CUDA_VERSION=\$(\$NVCC_PATH --version 2>/dev/null | grep 'release' | awk '{print \$5}' | tr -d ',' || echo 'unknown')
            echo \"VERSION:\$CUDA_VERSION\"
        else
            echo \"NVCC:NOT_FOUND\"
        fi
    " 2>&1)
    
    # 解析结果
    ACTIVATION_MSG=$(echo "$TEST_RESULT" | grep -E '🔄' || echo "")
    NVCC_PATH=$(echo "$TEST_RESULT" | grep "^NVCC:" | cut -d':' -f2-)
    CUDA_VERSION=$(echo "$TEST_RESULT" | grep "^VERSION:" | cut -d':' -f2)
    
    if [ -n "$ACTIVATION_MSG" ]; then
        echo -e "${GREEN}  ✓  $ACTIVATION_MSG${NC}"
    fi
    
    if [ "$NVCC_PATH" = "NOT_FOUND" ] || [ -z "$NVCC_PATH" ]; then
        echo -e "${RED}  ✗  nvcc not found after activation${NC}"
        echo -e "${YELLOW}  →  Check CUDA installation path in cuda_utils.sh${NC}"
        ((FAILED++))
    else
        echo -e "${GREEN}  ✓  nvcc: $NVCC_PATH${NC}"
        echo -e "${GREEN}  ✓  CUDA version: $CUDA_VERSION${NC}"
        ((WORKING++))
    fi
    
    echo
done

# 显示统计
echo -e "${CYAN}╔════════════════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║                         Summary                             ║${NC}"
echo -e "${CYAN}╚════════════════════════════════════════════════════════════╝${NC}"
echo
echo -e "${BLUE}Total environments:     ${CYAN}$TOTAL${NC}"
echo -e "${GREEN}Configured:             ${CYAN}$CONFIGURED${NC}"
echo -e "${GREEN}Working correctly:      ${CYAN}$WORKING${NC}"
echo -e "${RED}Failed/Not configured:  ${CYAN}$((TOTAL - WORKING))${NC}"
echo

if [ $WORKING -eq $TOTAL ]; then
    echo -e "${GREEN}✅ All environments are working correctly!${NC}"
    exit 0
elif [ $WORKING -gt 0 ]; then
    echo -e "${YELLOW}⚠️  Some environments need attention${NC}"
    exit 1
else
    echo -e "${RED}❌ No environments are working${NC}"
    exit 1
fi
