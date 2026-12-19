#!/usr/bin/env bash
set -euo pipefail
bin=$1
server=${LOPIX_SERVER:-../lopix-server/build/lopix-server}
private() (
  set -euo pipefail
  umask 077
  HOME=$(mktemp -d)
  export HOME
  export XAUTHORITY=$HOME/auth XDG_RUNTIME_DIR=$HOME
  unset WAYLAND_DISPLAY DBUS_SESSION_BUS_ADDRESS SESSION_MANAGER DISPLAY
  unset cm host wm other client
  await_line() {
    for i in {1..150}; do
      if grep -q "^$1" "$HOME/$2"; then return 0; fi
      sleep .02
    done
    cat "$HOME/$2"
    return 1
  }
  cleanup() {
    for pid in ${client:-} ${other:-} ${cm:-} ${wm:-} ${host:-}; do
      kill "$pid" 2>/dev/null || :
      wait "$pid" 2>/dev/null || :
    done
    if [[ -f $HOME/cm ]]; then cat "$HOME/cm"; fi
    rm -rf "$HOME"
  }
  trap cleanup EXIT
  n=$((1000 + RANDOM % 20000))
  while [[ -e /tmp/.X11-unix/X$n || -e /tmp/.X$n-lock ]]; do ((n+=1)); done
  export DISPLAY=:$n
  echo "Testing $1"
  if [[ $1 == lopix ]]; then
    "$server" "$DISPLAY" --headless --software --no-reset --width 640 --height 480 --auth-out "$XAUTHORITY" >"$HOME/server" 2>&1 &
  else
    touch "$XAUTHORITY"
    xauth add "$DISPLAY" . "$(mcookie)"
    Xvfb "$DISPLAY" -auth "$XAUTHORITY" -nolisten tcp -noreset -screen 0 640x480x24 -screen 1 640x480x24 >"$HOME/server" 2>&1 &
  fi
  host=$!
  for i in {1..100}; do
    if [[ -s $XAUTHORITY ]] && xdpyinfo >/dev/null 2>&1; then break; fi
    sleep .03
  done
  kill -0 "$host" && xdpyinfo >/dev/null || { cat "$HOME/server"; exit 1; }
  if [[ $1 == wm ]]; then
    mkdir -p "$HOME/.config"
    printf '[Compositing]\nEnabled=false\n' >"$HOME/.config/kwinrc"
    cp "$HOME/.config/kwinrc" "$HOME/.config/sonic-winrc"
    env -i PATH=/usr/bin HOME="$HOME" DISPLAY="$DISPLAY" XAUTHORITY="$XAUTHORITY" \
      XDG_RUNTIME_DIR="$HOME" QT_QPA_PLATFORM=xcb LIBGL_ALWAYS_SOFTWARE=1 KWIN_COMPOSE=N \
      dbus-run-session -- sonic-win >"$HOME/wm" 2>&1 &
    wm=$!
    for i in {1..100}; do
      if xprop -root _NET_SUPPORTING_WM_CHECK | grep -q 'window id'; then break; fi
      sleep .05
    done
    xprop -root _NET_SUPPORTING_WM_CHECK | grep 'window id' || { tail "$HOME/wm"; exit 1; }
  else
    mkfifo "$HOME/control"
    exec 3<>"$HOME/control"
    "$bin/observer" retained <&3 >"$HOME/client" &
    client=$!
    await_line mapped client
    "$bin/observer" baseline
  fi
  "$bin/lopix-composite" --display "$DISPLAY" --stats >"$HOME/cm" 2>&1 &
  cm=$!
  for i in {1..100}; do
    if grep -q '^ready' "$HOME/cm"; then break; fi
    kill -0 "$cm" || exit 1
    sleep .03
  done
  grep -q '^ready' "$HOME/cm"
  status=0
  timeout 3 "$bin/lopix-composite" || status=$?
  [[ $status == 3 ]]
  if [[ $1 == wm ]]; then
    "$bin/observer" managed
  else
    "$bin/observer" composite
    sleep .1
    snapshot() {
      local before=$(wc -l <"$HOME/cm")
      kill -USR1 "$cm"
      for i in {1..100}; do
        if (( $(wc -l <"$HOME/cm") > before )); then tail -1 "$HOME/cm"; return; fi
        sleep .01
      done
      return 1
    }
    first=$(snapshot)
    sleep .3
    second=$(snapshot)
    [[ $first == "$second" && $second == frames=*' errors=0' ]]
    printf a >&3
    await_line burst client
    sleep .1
    third=$(snapshot)
    before=${second%% *}
    after=${third%% *}
    delta=$((${after#frames=} - ${before#frames=}))
    echo "256 clears, frames=$delta"
    ((delta>=1 && delta<=3))
    if [[ $1 == xvfb ]]; then
      "$bin/lopix-composite" --display "$DISPLAY.1" >"$HOME/other" 2>&1 &
      other=$!
      for i in {1..100}; do
        if grep -q ready "$HOME/other"; then break; fi
        sleep .02
      done
      grep -q ready "$HOME/other"
      DISPLAY="$DISPLAY.1" "$bin/observer" replace
      for i in {1..100}; do
        if ! kill -0 "$other" 2>/dev/null; then break; fi
        sleep .02
      done
      ! kill -0 "$other" 2>/dev/null || exit 1
      wait "$other"
      other=
    fi
  fi
  kill -TERM "$cm"
  wait "$cm"
  cm=
  "$bin/observer" released
  if [[ -n ${client:-} ]]; then
    printf b >&3
    wait "$client"
    client=
    exec 3>&-
  fi
  ! grep -q '^X error=' "$HOME/cm" || exit 1
)
if [[ ${2:-} == wm ]]; then private wm; exit; fi
count=0
if [[ -x $server ]]; then private lopix; ((count+=1)); fi
if command -v Xvfb >/dev/null; then private xvfb; ((count+=1)); fi
((count>0))
