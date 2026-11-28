#!/usr/bin/env bash
# Waybar custom/network: built-in network module look, plus the kernel's
# actual route decision (ip route get) in the tooltip.
# Re-renders on route/address/link changes and every 10 s for wifi signal.
set -uo pipefail

probe=1.1.1.1
wifi_icon=$''
eth_icon=$''

escape() { sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g'; }
json() { jq -cn --arg text "$1" --arg tooltip "$2" --arg class "$3" '{$text, $tooltip, $class}'; }

render() {
  local dev ip text tooltip class inuse signal ssid route
  dev=$(ip -4 route show default table main |
    awk '{m = 0; for (i = 1; i < NF; i++) { if ($i == "dev") d = $(i + 1); if ($i == "metric") m = $(i + 1) }
          if (best == "" || m < best) { best = m; bd = d } } END { print bd }')
  ip=$([[ -n $dev ]] && ip -4 -o addr show dev "$dev" | awk '{ split($4, a, "/"); print a[1]; exit }')

  if [[ -z $dev ]]; then
    text="⚠ Disconnected" tooltip="Disconnected" class=disconnected
  elif [[ -d /sys/class/net/$dev/wireless ]]; then
    IFS=: read -r inuse signal ssid < <(nmcli -t -e no -f IN-USE,SIGNAL,SSID dev wifi list ifname "$dev" --rescan no 2>/dev/null | grep '^\*')
    text="$wifi_icon ${ssid:-}" tooltip="$wifi_icon  ${ssid:-} $ip (${signal:-?}%)" class=wifi
  else
    text="$eth_icon " tooltip="$ip" class=ethernet
  fi

  route=$(ip route get "$probe" 2>&1 | awk '
    /^RTNETLINK/ { sub(/^RTNETLINK answers: /, ""); print; exit }
    { for (i = 1; i < NF; i++) { if ($i == "dev") d = $(i + 1); if ($i == "via") v = $(i + 1) }
      print "dev " d (v != "" ? " via " v : ""); exit }')
  tooltip="$(escape <<<"$tooltip")

<span size=\"small\" fgalpha=\"70%\">\$ ip route get $probe
$(escape <<<"$route")</span>"
  json "$text" "$tooltip" "$class"
}

render
ip monitor route address link 2>/dev/null | while :; do
  read -r -t 10 _
  status=$?
  ((status == 0 || status > 128)) || exit 0
  while read -r -t 0.3 _; do :; done
  render
done
