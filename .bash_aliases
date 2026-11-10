
alias back='cd ~-'

# better alternatives
# alias cat='batcat' # https://github.com/sharkdp/bat
# alias ls='exa -F --color=auto' # https://github.com/ogham/exa
# alias du='ncdu' # https://dev.yorhel.nl/ncdu
# alias df='duf' # https://github.com/muesli/duf/
# alias top='htop' # https://htop.dev/



alias mkdir='mkdir -pv' # create directories and their parents by default

# Aliases for going up multiple directories
alias .1='cd ../'
alias .2='cd ../../'
alias .3='cd ../../../'
alias .4='cd ../../../../'
alias .5='cd ../../../../../'

# some more ls aliases
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'

alias cp='cp -i'
alias mv='mv -i'
alias rm='rm -i'

alias skms='cd ~/Development/skms'
alias ui='cd ~/Development/skms-ui-components'
alias ecs='cd ~/Development/edgecert-service'
alias acs='cd ~/Development/Adobe-Cloud-Service'
alias or='cd ~/Development/go/src/git.corp.adobe.com/TechOpsAppDev/operational-readiness'

alias k='kubectl'
alias ks="$HOME/Development/kswitch/kswitch"
alias kss="$HOME/Development/kswitch/kswitch switch"
alias ksl="$HOME/Development/kswitch/kswitch list"

# alias alive='keep-presence --seconds 30'

alias dockbash='docker exec -it skms_skms_1 bash'
alias ss='docker stop skms_skms_1 && docker start skms_skms_1'

alias tl='tsh login --proxy=teleport.adobe.net'
alias tls='tsh ls'
alias dbtunnel='tsh ssh -N -L 13316:skmsdbprdc.or1.adobe.net:3316 appdev1'
alias appdev1='tsh ssh -A appdev1'

# --- Teleport SOCKS tunnels (Git Bash on Windows) ---
# tunnel-<name> starts a background supervisor that keeps the tunnel up until
# tunnel-stop-<name>: it restarts tsh whenever it drops, and sends a byte every
# 30s from this side so Teleport's idle timeout doesn't close it.
# tsh.exe is a native Windows process that pgrep/pkill can't always see, and
# tasklist/taskkill/WMI hang on this laptop, so processes are found with
# netstat and `ps -W` and killed with `/usr/bin/kill -f -W` instead.

# Windows PID listening on localhost:<port>, if any.
_tunnel_listener_pid() {
    netstat -ano -p TCP | awk -v p=":$1\$" '$2 ~ p && $4 == "LISTENING" { print $5; exit }'
}

# Program name of a Windows PID.
_tunnel_winpid_name() {
    ps -W | awk -v p="$1" '$4 == p { print $NF; exit }'
}

# Windows PIDs of every running tsh.exe.
_tunnel_tsh_pids() {
    ps -W | awk 'tolower($NF) ~ /[\/\\]tsh(\.exe)?$/ { print $4 }' | xargs
}

# Runs detached; reconnects until killed by _tunnel_stop.
_tunnel_supervise() {
    local host="$1" port="$2" started rc
    while :; do
        echo "$(date '+%F %T') connecting to ${host}, SOCKS on localhost:${port}"
        started=$SECONDS
        { while echo; do sleep 30; done; } 2>/dev/null \
            | MSYS_NO_PATHCONV=1 tsh ssh -D "localhost:${port}" "$host" 'cat >/dev/null'
        rc=${PIPESTATUS[1]}
        if (( SECONDS - started < 60 )); then
            echo "$(date '+%F %T') tsh exited (code ${rc}) after $((SECONDS - started))s; retrying in 30s (run 'tl' if your login expired)"
            sleep 30
        else
            echo "$(date '+%F %T') tsh exited (code ${rc}); reconnecting in 5s"
            sleep 5
        fi
    done
}

_tunnel_start() {
    local name="$1" host="$2" port="$3"
    local log="$HOME/.tunnel-${name}.log" pidfile="$HOME/.tunnel-${name}.pid"
    local pid holder i

    pid=$(cat "$pidfile" 2>/dev/null)
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
        echo "tunnel-${name}: already running on localhost:${port} (supervisor pid ${pid})"
        return 0
    fi

    holder=$(_tunnel_listener_pid "$port")
    if [ -n "$holder" ]; then
        echo "tunnel-${name}: port ${port} is held by Windows PID ${holder} ($(_tunnel_winpid_name "$holder"))." >&2
        echo "tunnel-${name}: run tunnel-stop-${name} to clear it." >&2
        return 1
    fi

    if ! tsh status >/dev/null 2>&1; then
        echo "tunnel-${name}: not logged in to Teleport. Run 'tl' first." >&2
        return 1
    fi

    nohup "$BASH" -c "$(declare -f _tunnel_supervise); _tunnel_supervise '$host' '$port'" >"$log" 2>&1 &
    pid=$!
    disown "$pid" 2>/dev/null
    echo "$pid" >"$pidfile"

    for i in $(seq 1 30); do
        if [ -n "$(_tunnel_listener_pid "$port")" ]; then
            echo "tunnel-${name}: up on localhost:${port} (supervisor pid ${pid}, log ${log})"
            return 0
        fi
        sleep 0.5
    done

    echo "tunnel-${name}: no listener on ${port} after 15s; it will keep retrying. Last log lines:" >&2
    tail -n 5 "$log" >&2
    return 1
}

_tunnel_stop() {
    local name="$1" port="$2"
    local pidfile="$HOME/.tunnel-${name}.pid" pid holder holder_name i

    # Supervisor first, so it can't reconnect after tsh dies.
    pid=$(cat "$pidfile" 2>/dev/null)
    [ -n "$pid" ] && { kill -- -"$pid" 2>/dev/null || kill "$pid" 2>/dev/null; }
    rm -f "$pidfile"

    holder=$(_tunnel_listener_pid "$port")
    if [ -z "$holder" ]; then
        echo "tunnel-${name}: nothing listening on port ${port}"
        return 0
    fi

    holder_name=$(_tunnel_winpid_name "$holder")
    if [[ "${holder_name,,}" != *tsh* ]]; then
        echo "tunnel-${name}: port ${port} is held by Windows PID ${holder} (${holder_name}), not tsh; leaving it alone" >&2
        return 1
    fi

    /usr/bin/kill -f -W "$holder" 2>/dev/null
    for i in $(seq 1 10); do
        [ -z "$(_tunnel_listener_pid "$port")" ] && { echo "tunnel-${name}: stopped (killed tsh PID ${holder})"; return 0; }
        sleep 0.5
    done
    echo "tunnel-${name}: tsh PID ${holder} still holds port ${port}" >&2
    return 1
}

_tunnel_status() {
    local name="$1" port="$2"
    local pidfile="$HOME/.tunnel-${name}.pid" log="$HOME/.tunnel-${name}.log"
    local pid supervisor="not running" holder listening="no" last

    pid=$(cat "$pidfile" 2>/dev/null)
    [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null && supervisor="pid ${pid}"
    holder=$(_tunnel_listener_pid "$port")
    [ -n "$holder" ] && listening="yes (PID ${holder})"
    printf 'tunnel-%-5s localhost:%s  listening: %-16s supervisor: %s\n' \
        "$name" "$port" "$listening" "$supervisor"
    last=$(grep -v '^nohup' "$log" 2>/dev/null | grep . | tail -n 1)
    [ -n "$last" ] && echo "    last log: ${last}"
}

_tunnel_status_all() {
    _tunnel_status prod 59009
    _tunnel_status stage 59010
    echo "all tsh.exe PIDs: $(_tunnel_tsh_pids)"
}

alias tunnel-prod='_tunnel_start prod ecutil-prod 59009'
alias tunnel-stage='_tunnel_start stage ecutil-stage 59010'
alias tunnel-stop-prod='_tunnel_stop prod 59009'
alias tunnel-stop-stage='_tunnel_stop stage 59010'
alias tunnel-stop='tunnel-stop-prod; tunnel-stop-stage'
alias tunnel-status='_tunnel_status_all'
alias tunnel-kill-all='for p in $(_tunnel_tsh_pids); do /usr/bin/kill -f -W "$p" && echo "killed tsh PID $p"; done'
alias tunnel-close-prod='tunnel-stop-prod'
alias tunnel-close-stage='tunnel-stop-stage'
alias tunnel-close='tunnel-stop'

# Add an "alert" alias for long running commands.  Use like so:
#   sleep 10; alert
# alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'


