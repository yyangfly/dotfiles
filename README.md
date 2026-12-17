# Dotfiles

个人 Linux 终端与开发环境配置仓库，用于统一管理 Zsh、Starship、常用 CLI 工具及开发环境。

目标是在新机器上通过一个脚本，快速恢复熟悉的终端体验和基础开发环境。

## Features

- **Zsh** — Shell 配置、命令补全、历史记录及自动建议。
- **Starship** — 统一的跨平台终端提示符。
- **Zsh Plugins** — fzf-tab、zsh-completions、历史搜索等插件。
- **CLI Tools** — fzf、ripgrep、fd、bat、btop、yazi、zoxide、lazygit、tmux 等。
- **Development** — GCC、Clang、CMake、GDB、Python、Node.js 等开发工具。
- **AI Tools** — Codex CLI。
- **Environment Sync** — 自动检测新增软件包，交互式同步到安装清单。

## Quick Start

适用于 Ubuntu / Debian 系统（目前主要在 Ubuntu 26.04 测试）。

### 1. Clone

```bash
sudo apt update && sudo apt install -y git

git clone https://github.com/yyangfly/dotfiles.git ~/dotfiles

cd ~/dotfiles
```

### 2. One-click Install

```bash
./bootstrap.sh
```

安装脚本会自动：

1. 安装 APT 软件包及常用开发工具。
2. 安装 Starship。
3. 安装 pyenv、nvm 和 Node.js 22。
4. 安装 Codex CLI。
5. 下载 Zsh 插件。
6. 建立配置文件软链接。
7. 将默认 Shell 切换为 Zsh。

安装完成后，重新打开终端即可。

## Configuration

| File | Description |
|---|---|
| `.zshrc` | Zsh 主配置 |
| `.vimrc` | Vim 主配置 |
| `starship.toml` | Starship 提示符配置 |
| `bootstrap.sh` | 一键环境安装脚本 |
| `sync.sh` | 软件清单增量同步脚本 |
| `.sync-ignore` | 同步忽略列表 |

## Sync

在当前机器安装了新的软件包或 Zsh 插件后，可以执行：

```bash
./sync.sh
```

脚本会检测新增的 APT 软件包、全局 NPM 包及 Zsh 插件，并通过交互选择需要加入 `bootstrap.sh` 的项目。

## Update

在新机器或已有机器上更新配置：

```bash
cd ~/dotfiles
git pull --ff-only
```

由于配置采用软链接管理，仓库更新后配置文件也会同步更新。

---

**Note:** 这是个人开发环境配置，安装前请检查 `.zshrc` 中与当前机器有关的代理、工具链和本地路径设置。

