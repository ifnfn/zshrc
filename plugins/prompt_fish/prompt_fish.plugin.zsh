_fish_collapsed_pwd() {
    local IFS="/"
    local pwd="$1"
    local home="$HOME"
    local size=${#home}
    [[ $# == 0 ]] && pwd="$PWD"
    [[ -z "$pwd" ]] && return
    if [[ "$pwd" == "/" ]]; then
        echo "/"
        return
    elif [[ "$pwd" == "$home" ]]; then
        echo "~"
        return
    fi
    [[ "$pwd" == "$home/"* ]] && pwd="~${pwd:$size}"
    local elements=("${(s:/:)pwd}")
    if (( ${#elements} > 4 )); then
        local prefix=''
        [[ $pwd == '~/'* ]] && prefix='~'
        print -r -- "$prefix/.../${(j:/:)elements[-3,-1]}"
    else
        print -r -- "$pwd"
    fi
}

if [ -n "$BASH_VERSION" ]; then
    if [ "$UID" -eq 0 ]; then
        export PS1='\h \[\e[31m\]$(_fish_collapsed_pwd)\[\e[0m\]# '
    else
        export PS1='\h \[\e[32m\]$(_fish_collapsed_pwd)\[\e[0m\]> '
    fi
else
    setopt PROMPT_SUBST
    if [ $UID -eq 0 ]; then
	    PROMPT='$CYAN%n@$YELLOW%m:$FG[039]$(_fish_collapsed_pwd)%f # '
    else
	    PROMPT='$CYAN%n@$YELLOW%m:$GREEN$(_fish_collapsed_pwd)%f > '
    fi
fi

# PROMPT 颜色
for color in RED GREEN YELLOW BLUE MAGENTA CYAN WHITE; do
    eval _$color='%{$terminfo[bold]$fg[${(L)color}]%}'
    eval $color='%{$fg[${(L)color}]%}'
    (( count = $count + 1 ))
done
FINISH="%{$terminfo[sgr0]%}"
