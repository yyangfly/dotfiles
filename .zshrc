# --- 基础体验与历史记录 ---
HISTFILE=~/.zsh_history
HISTSIZE=5000
SAVEHIST=5000
setopt HIST_IGNORE_DUPS HIST_IGNORE_SPACE APPEND_HISTORY SHARE_HISTORY
setopt INTERACTIVE_COMMENTS

# --- 补全系统（zsh-completions 必须在 compinit 前，-C 跳过重复检查加速启动） ---
fpath=(~/.zsh/zsh-completions/src $fpath)
autoload -Uz compinit
compinit -C

# --- 常用颜色与 ls 别名 ---
alias ls='ls --color=auto'
alias grep='grep --color=auto'
alias fgrep='fgrep --color=auto'
alias egrep='egrep --color=auto'
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'

# --- 基础 PATH（已去重） ---
export PATH="$HOME/.local/bin:$PATH"
export PATH="$HOME/.npm-global/bin:$PATH"
export PATH="$HOME/.opencode/bin:$PATH"

# --- 开发工具与嵌入式环境 ---
alias awtk-designer='cd /usr/share/AWStudio/AWTK/Designer && ./awtk_designer'

# pyenv
export PYENV_ROOT="$HOME/.pyenv"
[[ -d $PYENV_ROOT/bin ]] && export PATH="$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init - zsh)"

# Android SDK & Flutter

# nvm
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

# --- 代理与常用工具 ---

alias bat='batcat --paging=never --style=plain'
export BAT_THEME="OneHalfLight"

# ChatGPT Pro Codex
alias codexp='CODEX_HOME="$HOME/.codex-pro" codex'

# Android Termux SSH over USB
termuxssh() {
    adb forward tcp:18082 tcp:8022 &&
    ssh termux
}

# Yazi wrapper
function y() {
    local tmp cwd
    tmp="$(mktemp -t "yazi-cwd.XXXXXX")"
    command yazi "$@" --cwd-file="$tmp"
    IFS= read -r -d '' cwd < "$tmp"
    if [ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && [ -d "$cwd" ]; then
        builtin cd -- "$cwd"
    fi
    command rm -f -- "$tmp"
}

# --- codex-terminal-kit ---
eval "$(fzf --zsh)"
eval "$(zoxide init zsh)"

# --- 补全菜单增强 & 大小写不敏感 ---
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'

# --- Starship 提示符 ---
eval "$(starship init zsh)"

# --- 历史命令灰色自动建议（按 → 或 End 键采纳） ---
# --- fzf-tab 交互式模糊补全 ---
source ~/.zsh/fzf-tab/fzf-tab.plugin.zsh
zstyle ":fzf-tab:complete:cd:*" fzf-preview "ls --color=auto $realpath"

source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh

# --- 命令语法高亮（必须放在 autosuggestions 之后） ---
source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh

# --- 关键词历史搜索（必须放在 syntax-highlighting 之后） ---
source ~/.zsh/zsh-history-substring-search/zsh-history-substring-search.zsh
bindkey '^[[A' history-substring-search-up
bindkey '^[[B' history-substring-search-down
bindkey '^P' history-substring-search-up
bindkey '^N' history-substring-search-down

# 兼容应用光标模式 (Ghostty 发送 ^[OA / ^[OB)
bindkey '^[OA' history-substring-search-up
bindkey '^[OB' history-substring-search-down
[[ -n "${terminfo[kcuu1]}" ]] && bindkey "${terminfo[kcuu1]}" history-substring-search-up
[[ -n "${terminfo[kcud1]}" ]] && bindkey "${terminfo[kcud1]}" history-substring-search-down
# >>> dotfiles: machine-local zsh config >>>
_local_zsh_config="${XDG_CONFIG_HOME:-$HOME/.config}/zsh/local.zsh"
[[ -r "$_local_zsh_config" ]] && source "$_local_zsh_config"
unset _local_zsh_config
# <<< dotfiles: machine-local zsh config <<<

# >>> dotfiles: automatic proxy detection >>>
# Auto-detect local proxy. Default port: 7890.
# Supports native Linux and WSL2 NAT / mirrored networking.

_dotfiles_proxy_port="${DOTFILES_PROXY_PORT:-7890}"

typeset -a _dotfiles_proxy_candidates
_dotfiles_proxy_candidates=()

if [[ -n "${DOTFILES_PROXY_HOST:-}" ]]; then
    _dotfiles_proxy_candidates+=("$DOTFILES_PROXY_HOST")
fi

_dotfiles_proxy_candidates+=(127.0.0.1)

if [[ -n "${WSL_DISTRO_NAME:-}" || \
      "$(uname -r 2>/dev/null)" == *[Mm]icrosoft* ]]; then

    _dotfiles_wsl_gateway="$(
        ip -4 route show default 2>/dev/null |
        awk 'NR == 1 {print $3}'
    )"

    _dotfiles_wsl_dns="$(
        awk '$1 == "nameserver" && $2 ~ /^[0-9.]+$/ {
            print $2
            exit
        }' /etc/resolv.conf 2>/dev/null
    )"

    [[ -n "$_dotfiles_wsl_gateway" ]] && \
        _dotfiles_proxy_candidates+=("$_dotfiles_wsl_gateway")

    [[ -n "$_dotfiles_wsl_dns" ]] && \
        _dotfiles_proxy_candidates+=("$_dotfiles_wsl_dns")
fi

# Clear only a proxy previously configured by this mechanism.
if [[ "${DOTFILES_AUTO_PROXY:-0}" == "1" ]]; then
    unset http_proxy https_proxy HTTP_PROXY HTTPS_PROXY
fi

unset DOTFILES_AUTO_PROXY
_dotfiles_proxy_host=""

for _dotfiles_candidate in "${_dotfiles_proxy_candidates[@]}"; do
    if command -v timeout >/dev/null 2>&1 && \
       timeout 0.3 bash -c \
       ': > "/dev/tcp/$1/$2"' _ \
       "$_dotfiles_candidate" "$_dotfiles_proxy_port" \
       >/dev/null 2>&1; then

        _dotfiles_proxy_host="$_dotfiles_candidate"
        break
    fi
done

if [[ -n "$_dotfiles_proxy_host" ]]; then
    export http_proxy="http://${_dotfiles_proxy_host}:${_dotfiles_proxy_port}"
    export https_proxy="$http_proxy"

    export HTTP_PROXY="$http_proxy"
    export HTTPS_PROXY="$https_proxy"

    export no_proxy="${no_proxy:-localhost,127.0.0.1,::1}"
    export NO_PROXY="${NO_PROXY:-$no_proxy}"

    export DOTFILES_AUTO_PROXY=1
fi

unset _dotfiles_proxy_port
unset _dotfiles_proxy_host
unset _dotfiles_proxy_candidates
unset _dotfiles_candidate
unset _dotfiles_wsl_gateway
unset _dotfiles_wsl_dns

# <<< dotfiles: automatic proxy detection <<<

# 跨平台复制：支持 `copy 文件名` 或 `命令 | copy`
copy() {
    local clip_cmd
    if [[ -n "$WAYLAND_DISPLAY" ]] && command -v wl-copy >/dev/null 2>&1; then
        clip_cmd=(wl-copy)
    elif command -v clip.exe >/dev/null 2>&1; then
        clip_cmd=(clip.exe)
    elif command -v xclip >/dev/null 2>&1; then
        clip_cmd=(xclip -selection clipboard)
    else
        echo "未找到可用的剪贴板工具 (wl-copy / clip.exe / xclip)" >&2
        return 1
    fi

    if [[ -t 0 && -n "$1" ]]; then
        "${clip_cmd[@]}" < "$1"
    else
        "${clip_cmd[@]}"
    fi
}
