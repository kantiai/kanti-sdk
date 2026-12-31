# Says when a long command is done. Works with Oh My Zsh, zinit, antidote, zplug, or a plain "source".
#   KANTI_NOTIFY_MIN_SECONDS=10   speak only for commands that took this long
#   KANTI_NOTIFY_IGNORE="vim ssh" commands that stay silent

typeset -g KANTI_NOTIFY_MIN_SECONDS="${KANTI_NOTIFY_MIN_SECONDS:-10}"
typeset -g KANTI_NOTIFY_IGNORE="${KANTI_NOTIFY_IGNORE:-vim nvim vi less more man top htop ssh tmux watch tail exit logout}"
typeset -g KANTI_NOTIFY_BIN="${KANTI_NOTIFY_BIN:-}"
if [[ -z "$KANTI_NOTIFY_BIN" ]]; then
  KANTI_NOTIFY_BIN="${${(%):-%x}:A:h}/kanti-notify"
fi
typeset -g _kanti_cmd_active=0
typeset -g _kanti_cmd_start=0
typeset -g _kanti_cmd_name=""

_kanti_preexec() {
  local w
  _kanti_cmd_active=0
  _kanti_cmd_name="Command"
  # The word people know the command by: not sudo, not VAR=value, not a bracket.
  for w in ${(z)1}; do
    case "$w" in ("("|"{"|*=*|sudo|env|time|nohup|command|exec|noglob|-*) continue ;; esac
    _kanti_cmd_name="${w:t}"
    break
  done
  (( ${${(s: :)KANTI_NOTIFY_IGNORE}[(Ie)$_kanti_cmd_name]} )) && return
  _kanti_cmd_active=1
  _kanti_cmd_start=$SECONDS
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

kanti-notify() { "$KANTI_NOTIFY_BIN" "$@" }
