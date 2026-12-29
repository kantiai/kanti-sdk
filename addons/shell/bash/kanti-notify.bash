# Source in ~/.bashrc:
#   export KANTI_NOTIFY_MIN_SECONDS=10
#   source /path/to/kanti-sdk/addons/shell/bash/kanti-notify.bash

KANTI_NOTIFY_MIN_SECONDS="${KANTI_NOTIFY_MIN_SECONDS:-10}"
KANTI_NOTIFY_IGNORE="${KANTI_NOTIFY_IGNORE:-vim nvim vi less more man top htop ssh tmux watch tail exit logout}"
if [ -z "${KANTI_NOTIFY_BIN:-}" ]; then
  if command -v kanti-notify >/dev/null 2>&1; then
    KANTI_NOTIFY_BIN="kanti-notify"
  else
    _kanti_bash_dir="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
    KANTI_NOTIFY_BIN="$_kanti_bash_dir/../kanti-notify"
  fi
fi
_kanti_cmd_start=0
_kanti_cmd_name=""
_kanti_in_prompt=1

_kanti_bash_preexec() {
  [ -n "${COMP_LINE:-}" ] && return
  [ "${_kanti_in_prompt:-0}" -eq 1 ] && return
  case "$BASH_COMMAND" in
    _kanti_bash_precmd*|*"_kanti_bash_precmd"*) return ;;
  esac
  if [ "$_kanti_cmd_start" -eq 0 ]; then
    local first="${BASH_COMMAND%% *}"
    first="${first##*/}"
    for ign in $KANTI_NOTIFY_IGNORE; do
      [ "$first" = "$ign" ] && return
    done
    _kanti_cmd_start="$(date +%s)"
    _kanti_cmd_name="$first"
  fi
}

_kanti_bash_precmd() {
  local exit_code=$?
  _kanti_in_prompt=1
  if [ "$_kanti_cmd_start" -gt 0 ]; then
    local now elapsed cmd
    now="$(date +%s)"
    elapsed=$((now - _kanti_cmd_start))
    cmd="$_kanti_cmd_name"
    _kanti_cmd_start=0
    _kanti_cmd_name=""
    if [ "$elapsed" -ge "$KANTI_NOTIFY_MIN_SECONDS" ]; then
      ("$KANTI_NOTIFY_BIN" --cmd "$cmd" --status "$exit_code" --duration "$elapsed" >/dev/null 2>&1 &)
    fi
  fi
  _kanti_in_prompt=0
}

trap '_kanti_bash_preexec' DEBUG
if [ -n "${PROMPT_COMMAND:-}" ]; then
  PROMPT_COMMAND="_kanti_bash_precmd; $PROMPT_COMMAND"
else
  PROMPT_COMMAND="_kanti_bash_precmd"
fi
