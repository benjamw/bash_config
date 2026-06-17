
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

# alias alive='keep-presence --seconds 30'

alias dockbash='docker exec -it skms_skms_1 bash'
alias ss='docker stop skms_skms_1 && docker start skms_skms_1'

alias tl='tsh login --proxy=teleport.adobe.net'
alias tls='tsh ls'
alias dbtunnel='tsh ssh -N -L 13316:skmsdbprdc.or1.adobe.net:3316 appdev1'
alias appdev1='tsh ssh -A appdev1'

# Add an "alert" alias for long running commands.  Use like so:
#   sleep 10; alert
# alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'


