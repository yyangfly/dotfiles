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
export PATH="$HOME/v3s/.local/toolchains/gcc-linaro-6.3.1-2017.05-x86_64_arm-linux-gnueabihf/bin:$PATH"
export PATH="$HOME/Projects/v3s/v3s_2_4inch_center_control/output/v3sfw-shortcuts-delivery-20261106-elaue2v0/scripts:$PATH"
alias awtk-designer='cd /usr/share/AWStudio/AWTK/Designer && ./awtk_designer'

# pyenv
export PYENV_ROOT="$HOME/.pyenv"
[[ -d $PYENV_ROOT/bin ]] && export PATH="$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init - zsh)"

# Android SDK & Flutter
export ANDROID_HOME="$HOME/Android/Sdk"
export PATH="$PATH:$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin"
export PATH="$HOME/development/flutter/bin:$PATH"

# nvm
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"

# --- 代理与常用工具 ---
export http_proxy=http://127.0.0.1:7890
export https_proxy=http://127.0.0.1:7890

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
