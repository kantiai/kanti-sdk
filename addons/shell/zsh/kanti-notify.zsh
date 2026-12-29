# Source in ~/.zshrc:
#   export KANTI_NOTIFY_MIN_SECONDS=10
#   source /path/to/kanti-sdk/addons/shell/zsh/kanti-notify.zsh

typeset -g KANTI_NOTIFY_MIN_SECONDS="${KANTI_NOTIFY_MIN_SECONDS:-10}"
typeset -g KANTI_NOTIFY_IGNORE="${KANTI_NOTIFY_IGNORE:-vim nvim vi less more man top htop ssh tmux watch tail exit logout}"
typeset -g KANTI_NOTIFY_BIN="${KANTI_NOTIFY_BIN:-}"
if [[ -z "$KANTI_NOTIFY_BIN" ]]; then
  if command -v kanti-notify >/dev/null 2>&1; then
    KANTI_NOTIFY_BIN="kanti-notify"
  else
    KANTI_NOTIFY_BIN="${${(%):-%x}:A:h}/../kanti-notify"
  fi
fi
typeset -g _kanti_cmd_active=0
typeset -g _kanti_cmd_start=0
typeset -g _kanti_cmd_name=""

_kanti_preexec() {
  local first_word="${1%% *}"
  first_word="${first_word##*/}"
  for ign in ${(s: :)KANTI_NOTIFY_IGNORE}; do
    if [[ "$first_word" == "$ign" ]]; then
      _kanti_cmd_active=0
      _kanti_cmd_start=0
      _kanti_cmd_name=""
      return
    fi
  done
  _kanti_cmd_active=1
  _kanti_cmd_start=$SECONDS
  _kanti_cmd_name="$first_word"
}

_kanti_precmd() {
  local exit_code=$?
  if (( _kanti_cmd_active == 1 )); then
    local elapsed=$(( SECONDS - _kanti_cmd_start ))
    local cmd="$_kanti_cmd_name"
    _kanti_cmd_active=0
    _kanti_cmd_start=0
    _kanti_cmd_name=""
    if (( elapsed >= KANTI_NOTIFY_MIN_SECONDS )); then
      ("$KANTI_NOTIFY_BIN" --cmd "$cmd" --status "$exit_code" --duration "$elapsed" >/dev/null 2>&1 &!)
    fi
  fi
}

autoload -Uz add-zsh-hook
add-zsh-hook preexec _kanti_preexec
add-zsh-hook precmd _kanti_precmd
