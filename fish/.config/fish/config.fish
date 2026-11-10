set --export EDITOR vim

# -- !!! Non-intearactivity early return !!! --
if not status is-interactive
    return
end
# -- -- --

set -g __t0 (date +%s%N)

function is-wsl
    test -e /run/WSL
end

if is-wsl
    set -g --export XDG_CONFIG_HOME $HOME/.config/
    set -g --export XDG_DATA_HOME   $HOME/.local/share/
    set -g --export XDG_CACHE_HOME  $HOME/.cache/

    # Fish colors break for some unknown reason
    set -g fish_color_user green
    set -g fish_color_cwd blue
    set -g fish_color_host brblack
    set -g fish_color_command blue
    set -g fish_color_param normal
    set -g fish_color_quote yellow
    set -g fish_color_redirection cyan
    set -g fish_color_end normal
    set -g fish_color_error red --bold
    set -g fish_color_escape bryellow
    set -g fish_color_operator cyan
    set -g fish_color_comment brblack
    set -g fish_color_autosuggestion brblack
    set -g fish_color_cancel red
    set -g fish_color_search_match --background=yellow
    set -g fish_color_selection --background=blue
    set -g fish_color_normal normal

    # WSL normally produces the $PATH:
    #
    #   system-regular : windows : custom
    #
    # Which can in fact break stuff.
    # We work to get:
    #
    #   system-regular : custom : windows
    #
    # Portion kept:
    set --local LINUX_PATH   (string match --entire --invert --regex '^/mnt/[a-zA-Z]/' $PATH)
    # Portion re-appended at the end:
    set --g     WINDOWS_PATH (string match --entire --regex '^/mnt/[a-zA-Z]/' $PATH)
    #
    set --export PATH $LINUX_PATH
end

set VHOME "/home/anon"
set BTS  192.168.0.206
set ROOK 192.168.0.144
set BLUE 192.168.0.227
set BIS64 "bis64wqhh3louusbd45iyj76kmn4rzw5ysawyan5bkxwyzihj67c5lid.onion"

set -g fish_greeting

function ffgrep
    set -l ignores .git .venv venv node_modules obj object .gitlab-ci-local .squish

    rg --no-ignore \
       --hidden \
       --smart-case \
       --with-filename \
       --color=always \
       --line-number \
       --max-columns=4092 \
       --max-columns-preview \
       --no-heading \
       "--glob="!$ignores \
       -- \
       $argv
end


if command -q manpager
    set --export MANPAGER 'manpager --mouse'
else
    set --export MANPAGER 'less --mouse --use-color'
end

functions -c alias __original_alias
function alias
    # In fish alias is implemented as a function that creates functions
    # Any function with the description 'alias .*' is listed by alias as an alias.
    set -f argc (count $argv)

    if test $argc -eq 0 || string match -q -- '-*' $argv[1] || test $argc -gt 2
        echo ". $argv"
        # alias || alias --help
        __original_alias $argv
        return
    end

    if test $argc -eq 1
        # alias a=b
        set -l def $argv[1]

        set -l parts (string split -m1 '=' -- $def)

        set -f name  $parts[1]
        set -f cmd   $parts[2]
    else
        # alias a b
        set -f name  $argv[1]
        set -f cmd   $argv[2]
    end

    set -ga __alias_names $name

    set -f cmd  (string trim -c "'\"" -- $cmd)
    set -f cmd1 (string split ' '     -- $cmd)[1]

    set -l blacklist echo cd mkdir ls
    if contains $cmd1 $blacklist
        __original_alias $name="$cmd"
        return
    end

    if string match -q -e "builtin" (PATH="" type --no-functions $cmd1 2> /dev/null)
        set -f executioner "builtin"
    else
        set -f executioner "command"
    end

    eval "
    function $name --wraps '$cmd1' --description 'alias $cmd'
        builtin echo -e \"\033[33;1m[alias]\033[22m '$name' -> '$cmd'\033[0m\" 1>&2
        $executioner $cmd \$argv
    end
    "
end

if command -v fd &> /dev/null
    alias fd='fd --unrestricted --glob'
end

# XXX i hate ubuntu
if command -v fdfind &> /dev/null
    alias fd='fdfind --unrestricted --glob'
end

begin
    # This is why you dont do fat CLIs, kids
    function git
        if test (count $argv) -gt 0; and test $argv[1] = pull
            set old (command git rev-parse HEAD)
            command git pull $argv[2..-1]
            and command git --no-pager log --oneline --decorate --graph --color $old..HEAD
        else if test (count $argv) -eq 1; and test $argv[1] = branch
            # XXX the logic is a bit botched
            command git branch -a
        else
            command git $argv
        end
    end

    function clone-my-repo
        git clone "https://bis64wqhh3louusbd45iyj76kmn4rzw5ysawyan5bkxwyzihj67c5lid.onion/~anon/$argv[1].git"
    end

    function git-log-short
        git --no-pager log --pretty=format:'%C(yellow)%h%Creset %C(green)%ad%Creset %C(cyan)%an%Creset %s%C(auto)%d' --date=short
    end

    function git-tree
        git log --graph --oneline --all --decorate
    end
end

set --export PYTHON_HISTORY "$HOME/.local/share/.python_history"
set --export CARGO_HOME "$HOME/.local/share/"

begin
    set --export PATH ".:$PATH"
    set --export PATH "/home/anon/bin:$PATH"
    set --export PATH "$PATH:$HOME/go/bin/"
    set --export PATH "$PATH:/home/anon/perl5/bin"
    set --export PATH "$PATH:$CARGO_HOME/.cargo/bin/"
    set --export PATH "$HOME/.zvm/bin/:$HOME/.zvm/self/:$PATH"
    set --export PATH "$PATH:$HOME/.local/share/bin/"
    set --export PATH "$PATH:$HOME/venv/bin/"

    for i in /home/anon/.local/share/gem/ruby/*/bin
        set --export PATH "$PATH:$i"
    end

    # Do not, under any circomstance, expose me to snap
    set --export PATH (string match -v "/snap/bin" $PATH)
end

#export GCC_COLORS='error=01;31:warning=01;35:note=01;36:caret=01;32:locus=01:quote=01'
#export GPG_TTY
#export PINENTRY_USER_DATA='USE_CURSES=1'
set --export FIGLET_FONTDIR "$HOME/stow/.data/figlet/" # XXX VHOME
set --export VIMDIRRM 'gio trash'
set --export PERL5LIB "$PERL5LIB:."
set --export PERL5LIB "/home/anon/perl5/lib/perl5:$PERL5LIB"
set --export PERL5LIB "local/lib/perl5/:$PERL5LIB"
set --export PERLDOC_PAGER $MANPAGER
#set --export PYTHONSTARTUP "$VHOME/.pythonrc"
#export BETTER_EXCEPTIONS=1
#export MCS_COLORS='brightwhite,red'
#export TEXINPUTS='/usr/local/texlive/2024/texmf-dist/tex//:.'
#export PATH="$PATH:/usr/local/texlive/2024/bin/x86_64-linux/"
#export ERRTAGS_CACHE_FILE="$VHOME/stow/.cache/errtags.tags"
#     export PS1=$prompt_color'┌──${debian_chroot:+($debian_chroot)──}('$info_color'\u${prompt_symbol}\h'$prompt_color')-[\[\033[0;1m\]\w'$prompt_color']\n'$prompt_color'└─'$info_color'#\[\033[0m\] '

#alias alias="recursivelyExpandedAlias"
set MM /home/anon/Master/

set -l __alias_cache ~/.cache/fish/aliases.fish

if test -f $__alias_cache; and test $__alias_cache -nt (status filename)
    source $__alias_cache
else
    alias bashrc="$EDITOR $HOME/.bashrc"
    alias fishrc="$EDITOR $HOME/.config/fish/config.fish"
    alias psrc="$EDITOR $HOME/stow/powershell/Microsoft.PowerShell_profile.ps1"
    alias vimrc="$EDITOR $VHOME/.vimrc"
    alias tmuxrc="$EDITOR $VHOME/.tmux.conf"
    alias pufka="$EDITOR $MM/pufka/pufka.cdd"
    alias gateway="$EDITOR $MM/gateway/gateway.cdd"
    alias random="$EDITOR $MM/RANDOM.outpost.txt"
    alias echo='echo -e'
    alias s='sudo'
    alias :e="$EDITOR"
    alias :q="exit"
    alias :qa="xdotool getactivewindow windowkill"
    alias vimcd="cdvim"
    alias cp='cp -v'
    alias mv='mv -v'
    alias rm='rm --verbose -I'
    alias chmod='chmod -v'
    alias chown='chown -v'
    alias mkdir='mkdir --verbose --parents'
    alias tar='tar -v'
    alias gzip='gzip -v'
    alias bc='bc -q -l'
    alias grep='grep --color=auto'
    alias fgrep='fgrep --color=auto'
    alias egrep='egrep --color=auto'
    alias diff='diff -s -y -t --color=auto'		# report identical; side-by-side; expand tabs; color
    alias dir='dir --color=auto'
    alias vdir='vdir --color=auto'
    alias df='df --print-type'
    alias ip='ip --color=auto'
    alias tshark='tshark --color'
    alias bat='bat --paging=never --italic-text always'
    alias hexedit='hexedit --color'
    alias less='less --use-color --mouse'
    alias wget='wget --restrict-file-names=windows,ascii'
    alias yt-dlp='yt-dlp --restrict-filenames --no-overwrites'
    alias wgetpaste='wgetpaste -s bpaste'
    #alias sudo=doas
    alias curl='curl --insecure'
    alias lsblk='lsblk -o LABEL,NAME,SIZE,FSUSE%,RM,RO,TYPE,FSTYPE,MOUNTPOINTS'
    alias cal='cal --monday'
    alias nmap='nmap --stats-every 5s'
    alias gdb='gdb -q --tui'
    alias info='info --vi-keys'
    alias ls='ls -aFh --color=auto'
    alias ll='ls -l'
    alias info='info --vi-keys'
    alias ls='ls -aFh --color=auto'
    alias ll='ls -l'
    alias gpg='gpg -i --no-symkey-cache'
    alias locate='locate --ignore-case --regex'
    alias figlet="figlet -w 120"
    alias tmux='tmux new-session -t '0' || tmux'
    #alias stat="statAlias"
    alias updatedb="sudo updatedb"
    alias vimdir='vimdir -r -p -o'
    alias ipython="ipython -i '$PYTHONSTARTUP'"
    alias vsource='source ./venv/bin/activate.fish'
    alias cbash='bash --norc --noprofile --init-file <(echo "unset HISTFILE")'
    alias dmake='make --debug --trace --warn-undefined-variables'
    alias resource='unalias -a; source ~/.bashrc'
    alias xclip='xclip -selection clipboard'
    alias tt='tt_with_high_score.sh'
    alias darkTheme='cp ~/.xThemeDark ~/.xTheme; xrdb -merge ~/.Xresources'
    alias lightTheme='cp ~/.xThemeLight ~/.xTheme; xrdb -merge ~/.Xresources'
    alias totp='watch -n 1 --color --precise --no-title firejail --quiet --net=none gauth'
    alias is-diff='\diff -q'
    alias make='make --no-builtin-rules -k -j(nproc) -l(math 1 + (nproc))'
    alias rsync='rsync --progress'
    alias calrc='vim ~/stow/.data/dates.cfg'
    alias docker='sudo docker'
    alias markdownlint='markdownlint --disable MD013 MD022 MD031 MD032 MD060 --'
    alias vim-peru "peru --file=$HOME/stow/vim/peru-vim.yaml --sync-dir=$HOME/stow/vim/"

    # ---
    mkdir -p (path dirname $__alias_cache)
    functions (printf '%s\n' $__alias_names | sort -u) > $__alias_cache
end

begin
    set HISTUICMD "histui" "tui" "--execute" "--caseless" "--fuzzy" "--group"

    if type -q histui
        eval (histui enable)
    end
end

begin
    function qckcmd_wrapper
        echo ""
        commandline (qckcmd -i $HOME/.qckcmd -r $HOME/.qckcmd-registers)
        commandline --function repaint
    end

    function qckcmd_yank_wrapper
        set --local cmd (commandline)
        echo ""
        QCKCMD_REGISTER_YANK_MODE=1 QCKCMD_REGISTER_YANK=$cmd qckcmd -i $HOME/.qckcmd -r $HOME/.qckcmd-registers
        commandline --function repaint
    end

    bind \cp qckcmd_wrapper
    bind \co qckcmd_yank_wrapper
end

bind \e\[Z 'complete --do-complete (commandline); commandline --function repaint'


function disass
    if test -z "$argv[1]"
        echo 'Nothing to disassemble.'
        return
    end

    objdump \
        --disassemble-all \
        --disassembler-color=extended \
        --visualize-jumps=extended-color \
        $argv[1] | less
end

source ~/stow/fish/cd.fish

# Under WSL, even given a beast of a machine, its so slow
#  that its disturbing instead of rewarding.
if ! is-wsl
    source ~/stow/fish/hitmarkers.fish
end

# ----
#source /home/anon/Swap/termventure/termventure.fish
# ----

#fish_vi_key_bindings
#set fish_cursor_insert block
#set fish_cursor_default line
#

function edit_command_buffer_exec
    edit_command_buffer
    eval (commandline) # XXX does not work!
    commandline ''
end
bind ctrl-e edit_command_buffer_exec

alias mpv-chud 'mpv https://radio.chud.cyou/'

alias sbcl 'rlwrap sbcl'

function powershell
    if command -q pwsh.exe
        pwsh.exe $argv
    else
        powershell.exe $argv
    end
end

function cls
    clear
    env echo -e "\033[36m###\033[0m"
    dirs
end

function tree --wraps 'tree' --description 'alias tree -a -I my-ignore-list'
    builtin echo -e "\033[33;1m[alias]\033[22m 'tree' -> 'tree -a -I my-ignore-list'\033[0m" 1>&2

    set -l ignore_list \
        .git \
        node_modules \
        build \
        .squish \
        .venv \
        venv \
        __pycache__ \
        local

    # Tree has its own regex
    set -l pattern (string join '|' $ignore_list)

    # -a: Show hidden files
    # -I: Apply the ignore pattern
    command tree -a -I "$pattern" $argv
end

function cd-previous-pane
    set -l target (command tmux display-message -p -t ! '#{pane_current_path}' 2>/dev/null)

    if test -z "$target"
        echo "cd-previous-pane: Failed to query tmux"
        return 1
    end

    if not test -d "$target"
        echo "cd-previous-pane: Path '$target' is not a valid directory"
        return 1
    end

    cd "$target"
    commandline -f repaint
end

if is-wsl
    set --export PATH $PATH $WINDOWS_PATH
end

# XXX
set --export PATH "/home/anon/Swap/my-notes/symbol-rename-tool:$PATH"
set --export PATH "/home/anon/Swap/my-notes/bish/:$PATH"

set -l __t1 (date +%s%N)
echo "Loading config.fish took: "(math --scale 0 "($__t1 - $__t0) / 1000000")" ms"
