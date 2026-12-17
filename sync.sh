#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BOOTSTRAP="$DOTFILES_DIR/bootstrap.sh"
IGNORE_FILE="$DOTFILES_DIR/.sync-ignore"
MODE="${1:-interactive}"

touch "$IGNORE_FILE"

extract_array_items() {
  local tag="$1"
  awk -v tag="$tag" '
    $0 == "# >>> " tag " >>>" { flag=1; next }
    $0 == "# <<< " tag " <<<" { flag=0; next }
    flag { print }
  ' "$BOOTSTRAP" \
    | grep -vE '^[A-Z_]+=\(|^\)$|^[[:space:]]*$' \
    | tr -d '"' \
    | xargs -n1 2>/dev/null \
    | sort -u || true
}

get_manual_apt() {
  if [ -f /var/log/installer/initial-status.gz ]; then
    comm -23 \
      <(apt-mark showmanual | sort -u) \
      <(gzip -dc /var/log/installer/initial-status.gz | sed -n 's/^Package: //p' | sort -u) \
      | grep -vE '^lib' || true
  else
    apt-mark showmanual | grep -vE '^lib' | sort -u || true
  fi
}

get_npm_global() {
  if command -v npm >/dev/null 2>&1 && command -v jq >/dev/null 2>&1; then
    npm list -g --depth=0 --json 2>/dev/null \
      | jq -r '.dependencies // {} | keys[]' \
      | grep -vE '^(npm|corepack)$' | sort -u || true
  fi
}

get_zsh_plugins() {
  if [ -d "$HOME/.zsh" ]; then
    for d in "$HOME/.zsh"/*/; do
      [ -d "${d}.git" ] || continue
      local name url
      name="$(basename "$d")"
      url="$(git -C "$d" remote get-url origin 2>/dev/null || true)"
      [ -n "$url" ] && echo "${name}|${url}"
    done | sort -u
  fi
}

in_array() {
  local needle="$1"
  shift
  local item
  for item in "$@"; do
    [ "$item" = "$needle" ] && return 0
  done
  return 1
}

is_ignored() {
  grep -Fxq "$1" "$IGNORE_FILE" 2>/dev/null
}

update_block() {
  local tag="$1"
  local var_name="$2"
  shift 2
  local content_file tmp_file
  content_file="$(mktemp)"
  tmp_file="$(mktemp)"

  {
    echo "${var_name}=("
    printf '%s\n' "$@" | grep -v '^$' | sort -u | while IFS= read -r item; do
      echo "  \"${item}\""
    done
    echo ")"
  } > "$content_file"

  awk -v tag="$tag" -v cfile="$content_file" '
    $0 == "# >>> " tag " >>>" {
      print
      while ((getline line < cfile) > 0) print line
      close(cfile)
      skip=1
      next
    }
    $0 == "# <<< " tag " <<<" {
      skip=0
      print
      next
    }
    !skip { print }
  ' "$BOOTSTRAP" > "$tmp_file"

  mv "$tmp_file" "$BOOTSTRAP"
  chmod +x "$BOOTSTRAP"
  rm -f "$content_file"
}

mapfile -t cur_apt < <(extract_array_items "APT_PACKAGES")
mapfile -t cur_npm < <(extract_array_items "NPM_PACKAGES")
mapfile -t cur_zsh < <(extract_array_items "ZSH_PLUGINS")

candidates=()

while IFS= read -r pkg; do
  [ -z "$pkg" ] && continue
  in_array "$pkg" "${cur_apt[@]}" && continue
  is_ignored "apt:$pkg" && continue
  candidates+=("apt:$pkg")
done < <(get_manual_apt)

while IFS= read -r pkg; do
  [ -z "$pkg" ] && continue
  in_array "$pkg" "${cur_npm[@]}" && continue
  is_ignored "npm:$pkg" && continue
  candidates+=("npm:$pkg")
done < <(get_npm_global)

while IFS= read -r entry; do
  [ -z "$entry" ] && continue
  in_array "$entry" "${cur_zsh[@]}" && continue
  is_ignored "zsh:${entry%%|*}" && continue
  candidates+=("zsh:$entry")
done < <(get_zsh_plugins)

if [ "$MODE" = "--init-ignore" ]; then
  if [ "${#candidates[@]}" -eq 0 ]; then
    echo "没有需要加入基线忽略的项。"
    exit 0
  fi
  for c in "${candidates[@]}"; do
    if [[ "$c" == zsh:* ]]; then
      echo "zsh:${c#zsh:}" | cut -d'|' -f1 >> "$IGNORE_FILE"
    else
      echo "$c" >> "$IGNORE_FILE"
    fi
  done
  sort -u -o "$IGNORE_FILE" "$IGNORE_FILE"
  echo "已将当前 ${#candidates[@]} 项非核心软件写入 .sync-ignore，今后只提示新安装的增量工具。"
  exit 0
fi

if [ "${#candidates[@]}" -eq 0 ]; then
  echo "没有发现新的增量工具，bootstrap.sh 已是最新。"
  exit 0
fi

selected=()
if [ "$MODE" = "-y" ] || [ "$MODE" = "--yes" ]; then
  selected=("${candidates[@]}")
else
  if command -v fzf >/dev/null 2>&1; then
    mapfile -t selected < <(
      printf '%s\n' "${candidates[@]}" | fzf -m \
        --header="发现 ${#candidates[@]} 项增量工具 | Tab 多选要写入 bootstrap.sh 的项，回车确认（Esc 跳过）" \
        --height=60% --reverse || true
    )
  else
    printf '%s\n' "${candidates[@]}"
    read -r -p "是否全部写入 bootstrap.sh？[y/N] " ans
    [[ "$ans" =~ ^[Yy]$ ]] && selected=("${candidates[@]}")
  fi
fi

apt_changed=0
npm_changed=0
zsh_changed=0

for item in "${selected[@]}"; do
  [ -z "$item" ] && continue
  case "$item" in
    apt:*) cur_apt+=("${item#apt:}"); apt_changed=1 ;;
    npm:*) cur_npm+=("${item#npm:}"); npm_changed=1 ;;
    zsh:*) cur_zsh+=("${item#zsh:}"); zsh_changed=1 ;;
  esac
done

[ "$apt_changed" -eq 1 ] && update_block "APT_PACKAGES" "APT_PACKAGES" "${cur_apt[@]}"
[ "$npm_changed" -eq 1 ] && update_block "NPM_PACKAGES" "NPM_PACKAGES" "${cur_npm[@]}"
[ "$zsh_changed" -eq 1 ] && update_block "ZSH_PLUGINS" "ZSH_PLUGINS" "${cur_zsh[@]}"

# 未选中的项可选择加入忽略列表
if [ "$MODE" = "interactive" ]; then
  unselected=()
  for c in "${candidates[@]}"; do
    in_array "$c" "${selected[@]}" || unselected+=("$c")
  done
  if [ "${#unselected[@]}" -gt 0 ]; then
    read -r -p "是否将未选中的 ${#unselected[@]} 项加入 .sync-ignore（以后不再提示）？[y/N] " ans
    if [[ "$ans" =~ ^[Yy]$ ]]; then
      for c in "${unselected[@]}"; do
        if [[ "$c" == zsh:* ]]; then
          echo "zsh:${c#zsh:}" | cut -d'|' -f1 >> "$IGNORE_FILE"
        else
          echo "$c" >> "$IGNORE_FILE"
        fi
      done
      sort -u -o "$IGNORE_FILE" "$IGNORE_FILE"
    fi
  fi
fi

if [ "$apt_changed" -eq 1 ] || [ "$npm_changed" -eq 1 ] || [ "$zsh_changed" -eq 1 ]; then
  bash -n "$BOOTSTRAP"
  echo "已自动更新 bootstrap.sh，变更如下："
  git -C "$DOTFILES_DIR" diff -- "$BOOTSTRAP" || true
else
  echo "未修改 bootstrap.sh。"
fi
