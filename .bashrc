[ -z "$PS1" ] && return
[ "$(id -un)" == "$(id -gn)" ] && umask 0002 || umask 0022

stty -echoctl

# --- ENVIRONMENT --------------------------------------------------------------

export COMP_WORDBREAKS=${COMP_WORDBREAKS//[;=]}=
export GPG_TTY=$(tty)

# --- PROMPT--------------------------------------------------------------------

PROMPT_COMMAND=(term-bg-color)

__EN_SPACE=$(echo $'\u2002')
__TITLE_SEP_CHAR=$(echo $'\u2022') # bullet
__TITLE_SEP="${__EN_SPACE}${__TITLE_SEP_CHAR}${__EN_SPACE}"

if [ -n "$STY" -o "$TERM" == 'screen' ]; then
  __TITLE_SEP_CHAR=$(echo $'\u00B7') # middle dot
  __TITLE_SEP=" ${__TITLE_SEP_CHAR} "
fi

export __TITLE_SEP_CHAR __TITLE_SEP

_pwdstr() { [ "$PWD" != "$HOME" ] && echo "${PWD##*/}$__TITLE_SEP"; }

PS1='\[\e[1;${PROMPT_COLOR}m\]\u@${HOSTNAME}\[\e[0m\] \W \$ '
_PS1='\[\e]2;${_TERM_TITLE:+${_TERM_TITLE}${__TITLE_SEP}}$(_pwdstr)\u@${HOSTNAME}\a\]'
PS1+="$_PS1"

export PS1

# --- FUNCTIONS ----------------------------------------------------------------

aliased() { alias $1 | cut -d= -f2- | sed -r "s/(^'|'$)//g"; }
cmds() { compgen -c | sort | grep --color "${1:-$^}"; }
dif() { diff --color=always "$@" | less; }
dm() { findmnt -rno SOURCE,TARGET,FSTYPE,OPTIONS ${1:+-T $1} | column -t; }
du() {
  find "${1:-.}" -mindepth 1 -maxdepth 1 -type d -exec du -sh {} + 2> /dev/null | sort -rh
}

emi() { emacs --insert <("$@" 2>&1); }

f() {
  local DIR=$(
    fd -t d -H -E .git -E node_modules . "${1:-.}" |
    fzf -e --height=16 --keep-right --layout=reverse --prompt 'f> '
  )

  [ -n "$DIR" ] && cd "$DIR"
}

h() {
  local CMD=$(fc -lnr 1 | awk '
    function flush() {
      if (buf == "") return
      gsub(/\n/, " ↵ ", buf)
      if (!seen[buf]++ && buf !~ /^[[:space:]]*[hf]?[[:space:]]*$/) print buf
      buf = ""
    }
    /^\t/ { flush(); buf = substr($0, $0 ~ /^\t / ? 3 : 2); next }
    { buf = buf "\n" $0 }
    END { flush() }
  ' | fzf --scheme=history -e --height=~16 --keep-right --layout=reverse \
          --no-sort --prompt 'h> ')

  [[ -z $CMD ]] && return
  __H_PENDING=${CMD//' ↵ '/$'\n'}
  printf '\e[5n'
}

_h_insert() {
  READLINE_LINE=$__H_PENDING
  READLINE_POINT=${#READLINE_LINE}
  unset __H_PENDING
}
bind -x '"\e[0n": _h_insert'

scad23mf() { openscad -o "${1%.scad}.3mf" "$1"; }
term() { exo-open --launch TerminalEmulator ${1:-"$PWD"}; }
timer() { nohup timer "$@" > /dev/null 2>&1 & }

title() {
  [ ${#@} == 0 ] && unset _TERM_TITLE || _TERM_TITLE="$@"
  printf '%b' "${_PS1@P}"
}

titled() {
  local PREV="$_TERM_TITLE"
  local EXEC="$1"; shift
  title "$EXEC"
  "$EXEC" "$@"
  title "$PREV"
}

cw() { [ -f "$(type -p $1)" ] && cat "$(type -p $1)" || type "$1" 2> /dev/null; }
ew() { [ -f "$(which $1)" ] && edit "$(which $1)"; }
lw() { [ -f "$(which $1)" ] && ls -lh --color "$(which $1)"; }
ow() { [ -f "$(which $1)" ] && open "$(which $1)"; }

cwr() {
  if [ "$(type -t $1)" == file -a -f "$(whichr $1)" ]; then
    cat "$(whichr $1)"
  else
    type "$1" 2> /dev/null
  fi
}
ewr() { [ -f "$(whichr $1)" ] && edit "$(whichr $1)"; }
lwr() { [ -f "$(whichr $1)" ] && ls -lh --color "$(whichr $1)"; }
owr() { [ -f "$(whichr $1)" ] && open "$(whichr $1)"; }

s() {
  if [ $# -gt 0 ]; then
    screens "$@"
    return
  fi

  local NAME
  NAME=$(screens --names | fzf --height=~16 --height=~16 --layout=reverse \
    --prompt 's> ' ) || return

  [ -n "$NAME" ] && screens "$NAME"
}

_hidden() {
  local DIRS=()
  for ARG in "$@"; do
    [ -d "$ARG" ] && DIRS+=("$ARG")
  done

  [ ${#DIRS[@]} -gt 1 ] && return
  local DIR=${DIRS[0]:-${PWD}}

  [ -r "$DIR"/.hidden ] || return
  (cd $DIR && esc .hidden | xargs /usr/bin/ls -d 2> /dev/null | uniq)
}

_ls() {
  local CMD='/usr/bin/ls $LS_ARGS "$@" '
  while read -r HIDE; do
    CMD+="--hide '$HIDE' "
  done <<<$(_hidden "$@" | esc)
  eval $CMD
}

_la() {
  local CMD='/usr/bin/ls $LS_ARGS -d '
  [ $(ls -d .* 2> /dev/null | wc -l) -ge 1 ] && CMD+='.* '
  CMD+=$(_hidden | esc)
  eval $CMD
}

# --- ALIASES ------------------------------------------------------------------

alias -- -='cd - > /dev/null'
alias ..='cd ..'
alias ,='open .'
alias acme.sh='sudo acme.sh --home /etc/ssl/acme.sh'
alias alsamixer='alsamixer --view=all'
alias bc='bc --quiet'
alias bd='. bd -s &> /dev/null'
alias cls='tput reset'
alias clx='history -c; cls'
alias curll='curl -L'
alias dc='cd'
alias dd='dd status=progress'
alias ddstat='sudo killall -s USR1 /usr/bin/dd'
alias deleted='sudo deleted'
alias df='df -Th'
alias diff='diff --color'
alias dmesg='sudo dmesg -w'
alias dt='df -t $(\df --output=fstype / | sed 1d)'
alias edid='sudo get-edid | edid-decode'
alias em='emacs'
alias entropy='cat /proc/sys/kernel/random/entropy_avail'
alias exifrotate='exiftran -ai'
alias exifstrip='exiftool -all='
alias fmount='fusermount'
alias free='free -h'
alias fumount='fmount -u'
alias gpge='gpg --armor --symmetric --cipher-algo AES256'
alias gpp='g++'
alias grep='GREP_USE_SPACE_SEPARATOR=1 grep --color'
alias hsi='echo | fwupdmgr security'
alias htop='htop -U -d5'
alias ignoreeof='set -o ignoreeof'
alias iodev='iostat -dym 1 1'
alias iotop='sudo iotop -o'
alias iowatch='S_COLORS=always watch -n0 $(aliased iodev)'
alias jc='journalctl'
alias journalctl='journalctl -aq'
alias kurl='curl --ntlm --negotiate -u :'
alias lo='losetup --show --find --partscan'
alias load='\uptime | awk -F'\'': '\'' '\''{print $NF}'\'''
alias ls='_ls'
alias la='_la'
alias lspci='lspci -nn'
alias lspkg='for PKG in */; do \ls ${PKG%/}/${PKG%/}-+([0-9])*.pkg.* 2> /dev/null; done'
alias lx='stat -c "%A %a %n"'
alias man='eman'
alias md='apostrophe'
alias mddetail='sudo mdadm --detail /dev/md/*'
alias mirrors='reflector -p https --latest 5 --score 5'
alias oc='opencode'
alias path='echo $PATH | tr : \\n'
alias pidcomm='ps -o comm= -p'
alias piduser='ps -o uname= -p'
alias ping6='\ping -6'
alias ping='ping -4'
alias rsync='rsync --info=progress2'
alias sc='systemctl'
alias scenabled='sc list-unit-files --state=enabled'
alias scfail='sc list-units --state=failed'
alias sensors='sensors -A'
alias serial='screen /dev/ttyUSB0 115200'
alias serve='serve -n'
alias sl='ls'
alias sls='screens --list'
alias sshfs='sshfs -o idmap=user'
alias startx='exec startx'
alias stopwatch="watch -pt -n0.1 'date +\"%H:%M:%S.%1N\"'"
alias su='sudo su'
alias t='title'
alias tabclip="echo -en '\t' | clip"
alias top='htop'
alias tree='gvfs-tree'
alias udevprops='udevadm info -q property'
alias updatedb='sudo updatedb'
alias uptime='uptime -p'
alias vmstat='vmstat -S M'
alias wanhostname='dig +short -x $(wanip) | sed "s/\.$//" #'
alias wanip='dig +short ch txt whoami.cloudflare @1.1.1.1 | xargs'
alias watch='watch --color'
alias webcam='fswebcam --no-banner --resolution 1920x1080'
alias xpatch='(cd / && patch -p0)'

# --- SCRIPTS ------------------------------------------------------------------

[ -n "$TERM_TITLE" ] && title "$TERM_TITLE"
unset TERM_TITLE

for SCRIPT in $HOME/.bash.d/*.sh; do
  [ -x "$SCRIPT" ] && . "$SCRIPT"
done

[ -r $HOME/.bashrc.local ] && . $HOME/.bashrc.local
[ -r $HOME/.bashrc.$USER ] && . $HOME/.bashrc.$USER

:
