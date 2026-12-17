#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> 1. 安装 APT 核心 CLI 与通用开发工具"
sudo apt update && sudo apt install -y \
  build-essential clang clang-format cmake ninja-build pkg-config gdb strace \
  openjdk-17-jdk-headless \
  python3 python3-pip python3-venv python3-dev \
  postgresql-client \
  git gh curl wget vim tmux \
  zsh zsh-autosuggestions zsh-syntax-highlighting \
  fzf zoxide yazi lazygit ripgrep bat fd-find \
  jq yq just tree btop htop shellcheck cloc \
  bc lsof pv zip unzip p7zip-full

# Ubuntu 下 fd 命令名是 fdfind，补一个 fd 软链接到 ~/.local/bin
mkdir -p ~/.local/bin
command -v fdfind >/dev/null 2>&1 && ln -sf "$(command -v fdfind)" ~/.local/bin/fd

echo "==> 2. 安装 Starship 提示符"
if ! command -v starship >/dev/null 2>&1; then
  curl -sS https://starship.rs/install.sh | sh -s -- -y
fi

echo "==> 3. 安装 pyenv & nvm (Node 22 + codex)"
if [ ! -d "$HOME/.pyenv" ]; then
  curl -fsSL https://pyenv.run | bash
fi

if [ ! -d "$HOME/.nvm" ]; then
  curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash
fi
export NVM_DIR="$HOME/.nvm"
if [ -s "$NVM_DIR/nvm.sh" ]; then
  set +u 
  # shellcheck disable=SC1091
  source "$NVM_DIR/nvm.sh"
  nvm install 22
  command -v codex >/dev/null 2>&1 || npm install -g @openai/codex
  set -u
fi

echo "==> 4. 拉取 Zsh 插件"
mkdir -p ~/.zsh
[ ! -d ~/.zsh/zsh-completions ] && git clone https://github.com/zsh-users/zsh-completions ~/.zsh/zsh-completions
[ ! -d ~/.zsh/zsh-history-substring-search ] && git clone https://github.com/zsh-users/zsh-history-substring-search ~/.zsh/zsh-history-substring-search
[ ! -d ~/.zsh/fzf-tab ] && git clone https://github.com/Aloxaf/fzf-tab ~/.zsh/fzf-tab

echo "==> 5. 建立配置文件软链接"
mkdir -p ~/.config
for pair in \
  ".zshrc:$HOME/.zshrc" \
  "starship.toml:$HOME/.config/starship.toml"
do
  src="$DOTFILES_DIR/${pair%%:*}"
  dst="${pair#*:}"
  if [ -f "$src" ]; then
    [ -e "$dst" ] && [ ! -L "$dst" ] && mv "$dst" "${dst}.bak"
    ln -sf "$src" "$dst"
  fi
done

echo "==> 6. 切换默认 Shell 为 Zsh"
if [ "$SHELL" != "$(command -v zsh)" ]; then
  chsh -s "$(command -v zsh)"
fi

echo "完成！请重新打开终端使配置生效。"
