#!/bin/bash
set -uo pipefail

input=$(cat)
event=$(jq -r '.hook_event_name // empty' <<<"$input")
kind=$(jq -r '.notification_type // empty' <<<"$input")
message=$(jq -r '.message // empty' <<<"$input")
cwd=$(jq -r '.cwd // empty' <<<"$input")

case $event in
  UserPromptSubmit | PostToolUse) state="" ;;
  Stop) state=done ;;
  *) state=waiting ;;
esac
if [[ -n ${TMUX_PANE:-} ]]; then
  if [[ -n $state ]]; then
    tmux set -w -t "$TMUX_PANE" @claude "$state"
  else
    tmux set -wu -t "$TMUX_PANE" @claude
  fi
fi
[[ -z $state ]] && exit 0

urgency=normal
case "$event:$kind" in
  Stop:*) message="Done" ;;
  Notification:permission_prompt | Notification:elicitation_dialog) urgency=critical ;;
esac

ancestor_kitty_pid() {
  local pid=$1
  while [[ $pid -gt 1 ]]; do
    [[ $(ps -o comm= -p "$pid") == kitty ]] && { echo "$pid"; return; }
    pid=$(ps -o ppid= -p "$pid" | tr -d ' ')
  done
}

focused_pid=$(swaymsg -t get_tree 2>/dev/null | jq -r '.. | objects | select(.focused == true) | .pid // empty')

title="Claude · ${cwd##*/}"
client_tty=""
kitty_pid=${KITTY_PID:-}
visible=1
if [[ -n ${TMUX_PANE:-} ]]; then
  IFS=$'\t' read -r session window_name visible < <(tmux display -p -t "$TMUX_PANE" \
    $'#{session_name}\t#{window_name}\t#{&&:#{session_attached},#{&&:#{window_active},#{pane_active}}}')
  title="Claude · $session:$window_name"
  read -r client_pid client_tty < <(tmux list-clients -t "$session" -F '#{client_pid} #{client_tty}' | head -1)
  kitty_pid=""
  [[ -n ${client_pid:-} ]] && kitty_pid=$(ancestor_kitty_pid "$client_pid")
fi
[[ $visible == 1 && -n $kitty_pid && $kitty_pid == "$focused_pid" ]] && exit 0

state_dir="${XDG_RUNTIME_DIR:-/tmp}/claude-notify"
mkdir -p "$state_dir"
id_file="$state_dir/${TMUX_PANE:-${KITTY_WINDOW_ID:-default}}"
replace=()
[[ -s $id_file ]] && replace=(-r "$(<"$id_file")")

jump() {
  [[ -n $kitty_pid ]] && swaymsg "[pid=$kitty_pid] focus" >/dev/null
  [[ -n ${TMUX_PANE:-} && -n $client_tty ]] &&
    tmux select-window -t "$TMUX_PANE" \; select-pane -t "$TMUX_PANE" \; switch-client -c "$client_tty" -t "$TMUX_PANE"
}

(
  notify-send -a "Claude Code" -u "$urgency" -p "${replace[@]}" -A default=Show "$title" "$message" | {
    read -r id && echo "$id" >"$id_file"
    read -r action && [[ $action == default ]] && jump
  }
) </dev/null >/dev/null 2>&1 &
disown
exit 0
