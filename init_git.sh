#!/bin/bash

# 初始化 Git 仓库用于管理 CUDA 配置

set -e

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo -e "${BLUE}════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  Initializing Git Repository for CUDA Configuration${NC}"
echo -e "${BLUE}════════════════════════════════════════════════════════${NC}"
echo

cd "$SCRIPT_DIR"

# 检查是否已经是 git 仓库
if [ -d ".git" ]; then
    echo -e "${YELLOW}⚠️  Git repository already exists${NC}"
    read -p "Reinitialize? [y/N] " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 0
    fi
    rm -rf .git
fi

# 初始化 git
echo -e "${BLUE}→ Initializing git repository...${NC}"
git init

# 添加核心文件
echo -e "${BLUE}→ Adding files...${NC}"
git add cuda_utils.sh
git add setup_cuda_for_env.sh
git add install.sh
git add test_cuda_config.sh
git add README.md
git add .gitignore
git add init_git.sh

# 创建初始提交
echo -e "${BLUE}→ Creating initial commit...${NC}"
git commit -m "Initial commit: Conda CUDA configuration system

Core files:
- cuda_utils.sh: Core CUDA path management
- setup_cuda_for_env.sh: Quick setup script for environments
- install.sh: Batch installation script
- test_cuda_config.sh: Test all environments
- README.md: Complete documentation
- .gitignore: Git ignore rules
"

echo
echo -e "${GREEN}✅ Git repository initialized successfully!${NC}"
echo
echo -e "${YELLOW}Next steps:${NC}"
echo
echo -e "1. Create a repository on GitHub/GitLab:"
echo -e "   ${CYAN}https://github.com/new${NC}"
echo
echo -e "2. Add remote and push:"
echo -e "   ${CYAN}git remote add origin https://github.com/YOUR_USERNAME/conda-cuda-config.git${NC}"
echo -e "   ${CYAN}git branch -M main${NC}"
echo -e "   ${CYAN}git push -u origin main${NC}"
echo
echo -e "3. On a new machine, clone the configuration:"
echo -e "   ${CYAN}cd ~/miniforge3/etc/conda${NC}"
echo -e "   ${CYAN}git clone https://github.com/YOUR_USERNAME/conda-cuda-config.git .${NC}"
echo -e "   ${CYAN}./install.sh${NC}"
echo
echo -e "${BLUE}═══════════════════════════════════════════════════════${NC}"

