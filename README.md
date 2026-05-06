# Conda CUDA 环境配置系统

一个通用的、可移植的 Conda 环境 CUDA 版本管理系统。支持在不同 conda 环境中自动切换不同的 CUDA 版本。

## 🎯 特性

- ✅ **自动切换** - 激活 conda 环境时自动切换到对应的 CUDA 版本
- ✅ **通用可移植** - 自动检测用户和 conda 路径，可在不同机器间共享
- ✅ **易于维护** - 所有逻辑集中在一个文件中
- ✅ **快速配置** - 一行命令为新环境配置 CUDA
- ✅ **Git 友好** - 可版本控制和跨机器同步

## 📦 安装

### 在新机器上安装

```bash
# 1. 克隆或复制配置文件到 conda 的 etc/conda 目录
# 假设你的 conda 安装在 ~/miniforge3
cd ~/miniforge3/etc/conda

# 如果使用 git
git clone <your-repo-url> .
# 或手动复制这些文件到此目录

# 2. 生成本地 CUDA 配置（推荐；机器相关路径不提交 Git）
cp ./conda-cuda-manager/cuda_config.sh.example ./conda-cuda-manager/cuda_config.sh
# 然后编辑 conda-cuda-manager/cuda_config.sh，填入 CUDA_DEFAULT_VERSION 和 CUDA_VERSION_PATHS

# 3. 运行安装脚本
./install.sh
```

### 手动安装

```bash
# 确保脚本有执行权限
chmod +x ~/miniforge3/etc/conda/*.sh

# 为现有环境配置 CUDA
~/miniforge3/etc/conda/conda-cuda-manager/setup_cuda_for_env.sh your-env-name
```

## 🔧 CUDA 版本安装

### 系统默认 CUDA（推荐使用驱动支持的最高版本）

```bash
# 使用系统包管理器安装
sudo apt install nvidia-cuda-toolkit

# 或从 NVIDIA 官网下载对应版本
# 本例中使用 CUDA 13.0（驱动支持的最高版本）
```

### 自定义 CUDA 版本（toolkit only）

如果需要使用驱动不直接支持的 CUDA 版本（如 CUDA 12.4），可以只安装 toolkit：

```bash
# 1. 下载 CUDA installer
wget https://developer.download.nvidia.com/compute/cuda/12.4.1/local_installers/cuda_12.4.1_550.54.15_linux.run

# 2. 只安装 toolkit 到自定义路径（不安装驱动）
sudo sh cuda_12.4.1_550.54.15_linux.run \
    --toolkit \
    --toolkitpath=$HOME/programdata/cuda1204 \
    --silent

# 或安装到其他位置
sudo sh cuda_12.4.1_550.54.15_linux.run \
    --toolkit \
    --toolkitpath=/mnt/data/cuda_1204 \
    --silent
```

**重要参数说明：**
- `--toolkit`: 只安装 CUDA toolkit（不安装驱动）
- `--toolkitpath=<path>`: 指定安装路径（避免污染系统路径）
- `--silent`: 静默安装（不创建符号链接到 /usr/local/cuda）

### 配置自定义 CUDA 路径

如果你的 CUDA 12.4 安装在非默认位置，设置环境变量：

```bash
# 在 ~/.bashrc 中添加
export CUDA_1204_PATH="/mnt/data/cuda_1204"  # 或你的实际路径
```

或直接修改 `cuda_utils.sh` 中的默认路径。

## 📁 文件结构

```
$CONDA_ROOT/etc/conda/
├── conda-cuda-manager/                 # 本仓库目录
│   ├── cuda_utils.sh                   # 核心逻辑（CUDA 路径管理）
│   ├── cuda_config.sh.example          # 本地配置模板（可提交）
│   ├── cuda_config.sh                  # 本地配置（gitignore）
│   ├── setup_cuda_for_env.sh           # 配置单个环境
│   ├── install.sh                      # 批量配置 + 安装全局默认 hook
│   ├── test_cuda_config.sh             # 测试脚本
│   ├── README.md                       # 本文档
│   └── QUICKSTART.md                   # 快速开始
└── (其他 conda 的系统脚本...)

$CONDA_ROOT/envs/
└── <env-name>/etc/conda/
    ├── activate.d/cuda.sh     # 环境激活时执行
    └── deactivate.d/cuda.sh   # 环境去激活时执行
```

## 🚀 使用方法

### 日常使用

```bash
# 直接切换环境，CUDA 版本自动切换
conda activate env-with-cuda-12.4    # 自动切换到 CUDA 12.4
conda activate env-with-cuda-13.0    # 自动切换到 CUDA 13.0
conda activate another-env           # 自动切换到默认 CUDA

# 验证 CUDA 版本
which nvcc
nvcc --version
```

### 为新环境配置 CUDA

```bash
# 创建新环境
conda create -n my-new-env python=3.10

# 配置默认 CUDA（由 conda-cuda-manager/cuda_config.sh 或 CUDA_DEFAULT_VERSION 决定）
$CONDA_ROOT/etc/conda/conda-cuda-manager/setup_cuda_for_env.sh my-new-env

# 或配置 CUDA 12.4
$CONDA_ROOT/etc/conda/conda-cuda-manager/setup_cuda_for_env.sh my-new-env 12.4
```

### 测试所有环境

```bash
$CONDA_ROOT/etc/conda/conda-cuda-manager/test_cuda_config.sh
```

## ⚙️ 配置说明

### 用 `cuda_config.sh` 做通用配置（推荐）

这是**本地配置文件**（通常不提交 Git）。建议从模板复制生成：

```bash
cp $CONDA_ROOT/etc/conda/conda-cuda-manager/cuda_config.sh.example \
   $CONDA_ROOT/etc/conda/conda-cuda-manager/cuda_config.sh
```

然后编辑 `cuda_config.sh`，实现：

- 配置任意 **默认 CUDA 版本**
- 配置任意 **版本 → 安装路径** 的映射（11.8/12.2/12.4/13.0…都可以）

示例（按你的机器实际路径改）：

```bash
# $CONDA_ROOT/etc/conda/conda-cuda-manager/cuda_config.sh
export CUDA_DEFAULT_VERSION="12.4"

declare -Ag CUDA_VERSION_PATHS=(
  ["13.0"]="/usr/local/cuda-13.0"
  ["12.4"]="${CUDA_1204_PATH:-$HOME/programdata/cuda1204}"
  ["11.8"]="${CUDA_1180_PATH:-/opt/cuda-11.8}"
)
```

之后给环境配置时即可：

```bash
$CONDA_ROOT/etc/conda/conda-cuda-manager/setup_cuda_for_env.sh my-env            # 使用默认版本（如 12.4）
$CONDA_ROOT/etc/conda/conda-cuda-manager/setup_cuda_for_env.sh my-env 11.8       # 使用任意其他版本
```

### 修改默认 CUDA 路径

优先在 `cuda_config.sh` 里改（无需改逻辑脚本）：

```bash
# $CONDA_ROOT/etc/conda/conda-cuda-manager/cuda_config.sh
export CUDA_DEFAULT_VERSION="13.0"

declare -Ag CUDA_VERSION_PATHS=(
  ["13.0"]="/usr/local/cuda-13.0"                  # 改为你的实际路径
  ["12.4"]="${CUDA_1204_PATH:-$HOME/programdata/cuda1204}"
)
```

### 添加新的 CUDA 版本

只需要在 `cuda_config.sh` 里增加映射即可：

```bash
declare -Ag CUDA_VERSION_PATHS=(
  # ... existing ...
  ["11.8"]="${CUDA_1180_PATH:-/opt/cuda-11.8}"
)
```

### 手动调用（可选，主要用于临时切换/调试）

你这个仓库的**推荐用法**是：用 `setup_cuda_for_env.sh` 生成 `activate.d/cuda.sh`，之后只要 `conda activate` 就会自动切换。

下面这种 `source + setup_cuda_*` 的写法一般用于：

- 临时切换（只对当前 shell 生效，不想改任何 env 配置）
- 调试（验证某个版本路径是否正确、PATH 是否被正确清理/追加）
- 在非 conda 的脚本里显式指定 CUDA 版本（例如某个 build 脚本）

```bash
#!/bin/bash
source $CONDA_ROOT/etc/conda/conda-cuda-manager/cuda_utils.sh
setup_cuda_version "11.8"
echo "🔄 Switched to CUDA 11.8"
```

### 使用自定义 CUDA 路径

对于完全自定义的路径，使用 `setup_cuda_custom`：

```bash
#!/bin/bash
source $CONDA_ROOT/etc/conda/conda-cuda-manager/cuda_utils.sh
setup_cuda_custom "/custom/path/to/cuda"
echo "🔄 Switched to custom CUDA"
```

## 🔍 环境变量

系统支持以下环境变量（在 `~/.bashrc` 中设置；例如 `CUDA_1206_PATH` 也同理）：

```bash
# CUDA 12.4 的安装路径
export CUDA_1204_PATH="/mnt/data/cuda_1204"

# CUDA 11.8 的安装路径（如果添加了支持）
export CUDA_1180_PATH="/opt/cuda-11.8"

# 系统默认 CUDA 在 .bashrc 中的配置（可选）
export CUDA_HOME=/usr/local/cuda-13.0
export PATH=/usr/local/cuda-13.0/bin:$PATH
export LD_LIBRARY_PATH=/usr/local/cuda-13.0/lib64:$LD_LIBRARY_PATH
```

## 🐛 故障排除

### 问题：环境切换后 CUDA 版本不对

```bash
# 1. 检查脚本是否存在
ls -la $CONDA_ROOT/envs/YOUR_ENV/etc/conda/activate.d/cuda.sh

# 2. 检查脚本是否可执行
ls -l $CONDA_ROOT/envs/YOUR_ENV/etc/conda/activate.d/cuda.sh

# 3. 手动执行脚本测试
source $CONDA_ROOT/envs/YOUR_ENV/etc/conda/activate.d/cuda.sh
which nvcc
```

### 问题：找不到 nvcc

```bash
# 检查 CUDA 路径是否存在
ls -la /usr/local/cuda-13.0/bin/nvcc
ls -la $HOME/programdata/cuda1204/bin/nvcc

# 检查当前 PATH
echo $PATH | tr ':' '\n' | grep cuda
```

### 问题：新机器上路径不匹配

```bash
# 设置环境变量指向实际路径
export CUDA_1204_PATH="/actual/path/to/cuda1204"

# 或修改 cuda_utils.sh 中的默认路径
```

## 📋 示例配置

### 示例 1：基础配置

```bash
# 环境配置
- base: CUDA 13.0 (系统默认)
- llama-factory: CUDA 13.0
- training-env: CUDA 12.4
- inference-env: CUDA 13.0
```

### 示例 2：多版本配置

```bash
# CUDA 安装
- /usr/local/cuda-13.0        # 系统默认
- $HOME/cuda/cuda-12.4        # 训练专用
- $HOME/cuda/cuda-11.8        # 旧项目兼容

# 环境变量 (~/.bashrc)
export CUDA_1204_PATH="$HOME/cuda/cuda-12.4"
export CUDA_1180_PATH="$HOME/cuda/cuda-11.8"

# 环境配置
- base: CUDA 13.0
- pytorch-train: CUDA 12.4
- legacy-project: CUDA 11.8
```

## 🔄 迁移到新机器

```bash
# 1. 在旧机器上
cd ~/miniforge3/etc/conda
git init
git add cuda_utils.sh setup_cuda_for_env.sh install.sh test_cuda_config.sh README.md .gitignore
git commit -m "Initial CUDA config"
git remote add origin <your-repo-url>
git push -u origin main

# 2. 在新机器上
cd ~/miniforge3/etc/conda
git clone <your-repo-url> .

# 3. 根据新机器的实际情况修改 CUDA 路径
# 方式 A: 设置环境变量
echo 'export CUDA_1204_PATH="/new/path/to/cuda1204"' >> ~/.bashrc

# 方式 B: 直接修改 cuda_utils.sh

# 4. 为现有环境配置
./install.sh
```

## 📝 维护

### 核心文件

- **`cuda_utils.sh`**: 所有 CUDA 路径逻辑在此文件中，修改一次，所有环境生效
- **环境脚本**: 每个环境的脚本只有 4 行，调用 `cuda_utils.sh` 中的函数

### 更新所有环境

如果修改了 `cuda_utils.sh`，无需更新现有环境脚本（它们会自动使用新逻辑）。

如果需要重新生成环境脚本：

```bash
# 删除旧脚本
rm $CONDA_ROOT/envs/YOUR_ENV/etc/conda/activate.d/cuda.sh
rm $CONDA_ROOT/envs/YOUR_ENV/etc/conda/deactivate.d/cuda.sh

# 重新生成
$CONDA_ROOT/etc/conda/conda-cuda-manager/setup_cuda_for_env.sh YOUR_ENV [cuda_version]
```

## ⚠️ 注意事项

1. **驱动兼容性**: 确保 NVIDIA 驱动支持你要使用的最高 CUDA 版本
2. **Toolkit Only**: 使用 `--toolkit` 安装时不会安装驱动，只安装编译工具
3. **路径不要有空格**: CUDA 安装路径中避免使用空格
4. **新环境不自动配置**: 创建新 conda 环境后需要手动运行配置脚本
5. **Git 管理**: 只提交核心脚本，不要提交环境特定的配置文件

## 📚 参考资料

- [NVIDIA CUDA Toolkit 下载](https://developer.nvidia.com/cuda-downloads)
- [CUDA 安装指南](https://docs.nvidia.com/cuda/cuda-installation-guide-linux/)
- [Conda 环境管理](https://docs.conda.io/projects/conda/en/latest/user-guide/tasks/manage-environments.html)

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

## 📄 许可

MIT License
