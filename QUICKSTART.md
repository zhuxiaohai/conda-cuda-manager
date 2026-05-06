# 🚀 快速开始指南

## 5 分钟快速设置

### 当前机器（首次设置）

```bash
# 1. 进入 conda 配置目录
cd ~/miniforge3/etc/conda

# 2. 初始化 Git（可选，用于跨机器同步）
./init_git.sh

# 2.1 生成本地 CUDA 配置（推荐）
cp ./conda-cuda-manager/cuda_config.sh.example ./conda-cuda-manager/cuda_config.sh
# 然后编辑 conda-cuda-manager/cuda_config.sh，填入你的 CUDA_DEFAULT_VERSION 和 CUDA_VERSION_PATHS

# 3. 为所有现有环境配置 CUDA
./install.sh --auto

# 4. 测试配置
./test_cuda_config.sh
```

### 新机器（使用已有配置）

```bash
# 1. 克隆配置
cd ~/miniforge3/etc/conda
git clone https://github.com/YOUR_USERNAME/conda-cuda-config.git .

# 2. 根据新机器调整 CUDA 路径（如果需要）
# 编辑 ~/.bashrc 添加：
export CUDA_1204_PATH="/actual/path/on/new/machine/cuda1204"

# 3. 批量配置所有环境
./install.sh --auto

# 4. 验证
./test_cuda_config.sh
```

## 常用命令

### 配置新环境

```bash
# 创建环境
conda create -n my-project python=3.10

# 配置默认 CUDA（由 cuda_config.sh 或 CUDA_DEFAULT_VERSION 决定）
~/miniforge3/etc/conda/conda-cuda-manager/setup_cuda_for_env.sh my-project

# 或配置 CUDA 12.4
~/miniforge3/etc/conda/conda-cuda-manager/setup_cuda_for_env.sh my-project 12.4
```

### 日常使用

```bash
# 正常切换环境，CUDA 自动切换
conda activate training-env    # → CUDA 12.4
conda activate inference-env   # → CUDA 13.0
conda activate base           # → CUDA 13.0

# 验证当前 CUDA
which nvcc
nvcc --version
```

### 测试和验证

```bash
# 测试所有环境
~/miniforge3/etc/conda/conda-cuda-manager/test_cuda_config.sh

# 测试特定环境
conda activate my-env
which nvcc
nvcc --version
```

## 安装自定义 CUDA 版本

### CUDA 12.4 (Toolkit Only)

```bash
# 1. 下载安装器
wget https://developer.download.nvidia.com/compute/cuda/12.4.1/local_installers/cuda_12.4.1_550.54.15_linux.run

# 2. 只安装 toolkit 到自定义路径
sudo sh cuda_12.4.1_550.54.15_linux.run \
    --toolkit \
    --toolkitpath=$HOME/programdata/cuda1204 \
    --silent

# 3. 验证安装
ls -la $HOME/programdata/cuda1204/bin/nvcc
$HOME/programdata/cuda1204/bin/nvcc --version
```

### 设置环境变量（可选）

如果 CUDA 安装在非默认位置：

```bash
# 添加到 ~/.bashrc
echo 'export CUDA_1204_PATH="$HOME/programdata/cuda1204"' >> ~/.bashrc
source ~/.bashrc
```

## 文件说明

| 文件 | 用途 | 何时使用 |
|------|------|----------|
| `cuda_utils.sh` | 核心逻辑 | 修改 CUDA 路径 |
| `setup_cuda_for_env.sh` | 配置单个环境 | 添加新环境时 |
| `install.sh` | 批量配置 | 首次设置 / 新机器 |
| `test_cuda_config.sh` | 测试验证 | 验证配置是否正确 |
| `init_git.sh` | Git 初始化 | 准备提交到 Git |
| `README.md` | 完整文档 | 详细参考 |
| `QUICKSTART.md` | 本文档 | 快速上手 |

## 故障排除

### 环境切换后 nvcc 不对

```bash
# 检查脚本
ls -la ~/miniforge3/envs/YOUR_ENV/etc/conda/activate.d/cuda.sh

# 重新配置
~/miniforge3/etc/conda/conda-cuda-manager/setup_cuda_for_env.sh YOUR_ENV

# 测试
conda activate YOUR_ENV
which nvcc
```

### 找不到 nvcc

```bash
# 检查 CUDA 安装
ls -la /usr/local/cuda-13.0/bin/nvcc
ls -la $HOME/programdata/cuda1204/bin/nvcc

# 检查环境变量
echo $CUDA_1204_PATH

# 修改 cuda_utils.sh 中的路径
```

### 新机器路径不匹配

```bash
# 方法 1: 使用环境变量
export CUDA_1204_PATH="/new/path"

# 方法 2: 修改 conda-cuda-manager/cuda_config.sh
# 把对应版本的 CUDA_VERSION_PATHS 映射改成新机器的实际路径
```

## 进阶用法

### 添加新的 CUDA 版本 (11.8)

1. 安装 CUDA 11.8 到自定义路径
2. 在 `conda-cuda-manager/cuda_config.sh` 里加一条映射（推荐用环境变量）：

```bash
export CUDA_1180_PATH="/opt/cuda-11.8"
declare -Ag CUDA_VERSION_PATHS=(
  # ... existing ...
  ["11.8"]="${CUDA_1180_PATH}"
)
```

3. 给环境配置版本即可：

```bash
~/miniforge3/etc/conda/conda-cuda-manager/setup_cuda_for_env.sh my-env 11.8
```

### 完全自定义路径

使用 `setup_cuda_custom` 函数（适合一次性临时切换/调试；不推荐作为长期方案）：

```bash
# 临时切换：只对当前 shell 生效
#!/bin/bash
source ~/miniforge3/etc/conda/conda-cuda-manager/cuda_utils.sh
setup_cuda_custom "/custom/cuda/path"
echo "🔄 Switched to custom CUDA"
```

## 获取帮助

- 📖 查看完整文档: `cat README.md`
- 🧪 运行测试: `./test_cuda_config.sh`
- ❓ 查看安装选项: `./install.sh --help`
- 🔍 检查环境配置: `cat ~/miniforge3/envs/ENV_NAME/etc/conda/activate.d/cuda.sh`

## 最佳实践

1. ✅ 新建环境后立即配置 CUDA
2. ✅ 定期运行 `test_cuda_config.sh` 验证配置
3. ✅ 使用 Git 管理配置，方便跨机器同步
4. ✅ 在 `~/.bashrc` 中使用环境变量而不是硬编码路径
5. ✅ 保持 base 环境使用系统默认 CUDA
6. ✅ 特殊需求的环境才使用自定义 CUDA 版本

---

**需要更多帮助？** 查看 [README.md](README.md) 获取完整文档。

