# Source in ~/.bashrc:
#   export KANTI_NOTIFY_MIN_SECONDS=10
#   source ~/.kanti-notify/bash/kanti-notify.bash

KANTI_NOTIFY_MIN_SECONDS="${KANTI_NOTIFY_MIN_SECONDS:-10}"
KANTI_NOTIFY_IGNORE="${KANTI_NOTIFY_IGNORE:-vim nvim vi less more man top htop ssh tmux watch tail exit logout}"
if [ -z "${KANTI_NOTIFY_BIN:-}" ]; then
  _kanti_bash_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
  KANTI_NOTIFY_BIN="$_kanti_bash_dir/kanti-notify"
fi
_kanti_cmd_start=""
_kanti_cmd_name=""
_kanti_empty=""

# The word people know the command by: not sudo, not VAR=value, not a bracket.
_kanti_word() {
  local w
  set -f
  for w in $1; do
    w="${w#"${w%%[!(\{]*}"}"
    case "$w" in ""|*=*|sudo|env|time|nohup|command|exec|-*) continue ;; esac
    _kanti_cmd_name="${w##*/}"; _kanti_cmd_name="${_kanti_cmd_name%%[;|&)]*}"
    break
  done
  set +f
}

_kanti_bash_precmd() {
  local exit_code=$? elapsed name
  _kanti_in_prompt=1
  if [ -n "$_kanti_cmd_start" ]; then
    elapsed=$((SECONDS - _kanti_cmd_start))
    _kanti_cmd_start=""
    if [ "$elapsed" -ge "$KANTI_NOTIFY_MIN_SECONDS" ]; then
      [ -n "$_kanti_cmd_name" ] || _kanti_word "$(HISTTIMEFORMAT= history 1 | sed 's/^ *[0-9]*[* ]*//')"
      name="${_kanti_cmd_name:-Command}"
      case " $KANTI_NOTIFY_IGNORE " in
        *" $name "*) ;;
        *) ("$KANTI_NOTIFY_BIN" --cmd "$name" --status "$exit_code" --duration "$elapsed" >/dev/null 2>&1 &) ;;
      esac
    fi
  fi
  _kanti_cmd_name=""
  _kanti_in_prompt=0
}

if [ "${BASH_VERSINFO[0]}" -gt 4 ] || { [ "${BASH_VERSINFO[0]}" -eq 4 ] && [ "${BASH_VERSINFO[1]}" -ge 4 ]; }; then
  # bash 4.4 and newer expands PS0 when a command starts.
  PS0='${_kanti_empty:$((_kanti_cmd_start=SECONDS,0)):0}'"${PS0:-}"
else
  # The bash 3.2 of macOS has only the DEBUG trap. It does not see commands in ( brackets ).
  _kanti_in_prompt=1
  _kanti_bash_preexec() {
    [ -n "${COMP_LINE:-}" ] && return
    [ "$_kanti_in_prompt" -eq 1 ] && return
    case "$BASH_COMMAND" in *_kanti_bash_precmd*) return ;; esac
    [ -z "$_kanti_cmd_start" ] || return
    _kanti_cmd_start=$SECONDS
    _kanti_word "$BASH_COMMAND"
  }
  trap '_kanti_bash_preexec' DEBUG
fi
PROMPT_COMMAND="_kanti_bash_precmd${PROMPT_COMMAND:+; $PROMPT_COMMAND}"

kanti-notify() { "$KANTI_NOTIFY_BIN" "$@"; }
