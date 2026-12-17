#!/usr/bin/env bash
set -euo pipefail

# >>> dotfiles: automatic proxy detection >>>
# Detect proxy before installing packages or downloading tools.

_dotfiles_find_proxy_host() {
    local port="${DOTFILES_PROXY_PORT:-7890}"
    local candidate gateway dns
    local -a candidates=()

    if [[ -n "${DOTFILES_PROXY_HOST:-}" ]]; then
        candidates+=("$DOTFILES_PROXY_HOST")
    fi

    candidates+=("127.0.0.1")

    if [[ -n "${WSL_DISTRO_NAME:-}" || \
          "$(uname -r 2>/dev/null)" == *[Mm]icrosoft* ]]; then

        gateway="$(
            ip -4 route show default 2>/dev/null |
            awk 'NR == 1 {print $3}' || true
        )"

        dns="$(
            awk '$1 == "nameserver" && $2 ~ /^[0-9.]+$/ {
                print $2
                exit
            }' /etc/resolv.conf 2>/dev/null || true
        )"

        if [[ -n "$gateway" ]]; then
            candidates+=("$gateway")
        fi

        if [[ -n "$dns" && "$dns" != "$gateway" ]]; then
            candidates+=("$dns")
        fi
    fi

    for candidate in "${candidates[@]}"; do
        if command -v timeout >/dev/null 2>&1 && \
           timeout 0.3 bash -c \
           ': > "/dev/tcp/$1/$2"' _ \
           "$candidate" "$port" >/dev/null 2>&1; then

            printf '%s' "$candidate"
            return 0
        fi
    done

    return 1
}

_dotfiles_proxy_port="${DOTFILES_PROXY_PORT:-7890}"

if _dotfiles_proxy_host="$(_dotfiles_find_proxy_host)"; then

    export http_proxy="http://${_dotfiles_proxy_host}:${_dotfiles_proxy_port}"
    export https_proxy="$http_proxy"

    export HTTP_PROXY="$http_proxy"
    export HTTPS_PROXY="$https_proxy"

    export no_proxy="${no_proxy:-localhost,127.0.0.1,::1}"
    export NO_PROXY="${NO_PROXY:-$no_proxy}"

    export DOTFILES_AUTO_PROXY=1

    echo "==> Proxy detected: $http_proxy"

else

    if [[ "${DOTFILES_AUTO_PROXY:-0}" == "1" ]]; then
        unset http_proxy https_proxy HTTP_PROXY HTTPS_PROXY
    fi

    unset DOTFILES_AUTO_PROXY

    echo "==> No local proxy detected. Keeping existing network settings."
fi

unset _dotfiles_proxy_host
unset _dotfiles_proxy_port
unset -f _dotfiles_find_proxy_host

# <<< dotfiles: automatic proxy detection <<<


DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# >>> APT_PACKAGES >>>
APT_PACKAGES=(
  "bat"
  "bc"
  "btop"
  "build-essential"
  "clang"
  "clang-format"
  "cloc"
  "cmake"
  "curl"
  "fd-find"
  "fzf"
  "gdb"
  "gh"
  "git"
  "htop"
  "jq"
  "just"
  "lazygit"
  "lsof"
  "ninja-build"
  "openjdk-17-jdk-headless"
  "p7zip-full"
  "pkg-config"
  "postgresql-client"
  "pv"
  "python3"
  "python3-dev"
  "python3-pip"
  "python3-venv"
  "ripgrep"
  "shellcheck"
  "strace"
  "tmux"
  "tree"
  "unzip"
  "vim"
  "wget"
  "yazi"
  "yq"
  "zip"
  "zoxide"
  "zsh"
  "zsh-autosuggestions"
  "zsh-syntax-highlighting"
)
# <<< APT_PACKAGES <<<

# >>> NPM_PACKAGES >>>
NPM_PACKAGES=(
  "@openai/codex"
)
# <<< NPM_PACKAGES <<<

# >>> ZSH_PLUGINS >>>
ZSH_PLUGINS=(
  "fzf-tab|https://github.com/Aloxaf/fzf-tab"
  "zsh-completions|https://github.com/zsh-users/zsh-completions"
  "zsh-history-substring-search|https://github.com/zsh-users/zsh-history-substring-search"
)
# <<< ZSH_PLUGINS <<<

echo "==> 1. 安装 APT 核心 CLI 与通用开发工具"
sudo apt update && sudo apt install -y "${APT_PACKAGES[@]}"

# Ubuntu 下 fd 命令名是 fdfind，补一个 fd 软链接到 ~/.local/bin
mkdir -p ~/.local/bin
command -v fdfind >/dev/null 2>&1 && ln -sf "$(command -v fdfind)" ~/.local/bin/fd

echo "==> 2. 安装 Starship 提示符"
if ! command -v starship >/dev/null 2>&1; then
  curl -sS https://starship.rs/install.sh | sh -s -- -y
fi

# >>> dotfiles: pyenv build dependencies >>>
if command -v apt-get >/dev/null 2>&1; then
  if [ "$(id -u)" -eq 0 ]; then
    apt-get install -y --no-install-recommends \
      build-essential curl git libssl-dev zlib1g-dev libbz2-dev \
      libreadline-dev libsqlite3-dev wget llvm libncursesw5-dev \
      xz-utils tk-dev libxml2-dev libxmlsec1-dev libffi-dev liblzma-dev
  else
    sudo apt-get install -y --no-install-recommends \
      build-essential curl git libssl-dev zlib1g-dev libbz2-dev \
      libreadline-dev libsqlite3-dev wget llvm libncursesw5-dev \
      xz-utils tk-dev libxml2-dev libxmlsec1-dev libffi-dev liblzma-dev
  fi
fi
# <<< dotfiles: pyenv build dependencies <<<

echo "==> 3. 安装 pyenv & nvm (Node 22 + npm 全局工具)"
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
  for pkg in "${NPM_PACKAGES[@]}"; do
    npm list -g --depth=0 "$pkg" >/dev/null 2>&1 || npm install -g "$pkg"
  done
  set -u
fi

echo "==> 4. 拉取 Zsh 插件"
mkdir -p ~/.zsh
for entry in "${ZSH_PLUGINS[@]}"; do
  name="${entry%%|*}"
  url="${entry#*|}"
  [ ! -d "$HOME/.zsh/$name" ] && git clone "$url" "$HOME/.zsh/$name"
done

echo "==> 5. 建立配置文件软链接"
mkdir -p ~/.config
for pair in \
  ".zshrc:$HOME/.zshrc" \
  "starship.toml:$HOME/.config/starship.toml" \
  ".vimrc:$HOME/.vimrc"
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
