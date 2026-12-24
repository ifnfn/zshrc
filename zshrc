# Homebrew 初始化（仅 macOS）
typeset -gU path PATH
if [[ $OSTYPE == darwin* ]] && (( $+commands[brew] )); then
    eval "$(command brew shellenv)"
fi
export LANG=en_US.UTF-8
export REPO_URL=https://mirrors.tuna.tsinghua.edu.cn/git/git-repo/

export ZSH="${${(%):-%x}:A:h}"

# 补全大小写不敏感（_ 和 - 可互换）
# CASE_SENSITIVE="true"
HYPHEN_INSENSITIVE="true"

# 历史时间格式
HIST_STAMPS="yyyy-mm-dd"

DISABLE_AUTO_UPDATE=true

# 以下字符视为单词的一部分
WORDCHARS='*?_-[]~=&;!#$%^(){}<>'

plugins=(
    common-aliases sudo prompt_fish gnu-utils history
    autosuggestions zsh-history-substring-search
    git git-flow repo rsync man
    colored-man-pages extract encode64
    jira web-search
    fasd ag ripgrep vscode
)
# macOS 专有插件条件加载
[[ $OSTYPE == darwin* ]] && plugins+=(iterm2 macos)

# autosuggestions 补全部分的颜色（淡灰色）
# 可选值: fg=8(深灰/默认)  fg=240(暗灰)  fg=244(中灰)  fg=248(浅灰)
#        fg=6(暗青)  fg=4(暗蓝)  fg=5(暗紫)
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=244,bold'

source "$ZSH/oh-my-zsh.sh"

# 本机工具先加载，交互行为由下方配置决定。
path=("$HOME/.local/bin" $path)
KAKU_SMART_TAB_DISABLE=1
[[ -r "$HOME/.zshrc.local" ]] && source "$HOME/.zshrc.local"
unsetopt INC_APPEND_HISTORY

# 保留插件默认忽略列表，避免包装器在 Tab 执行前清空 POSTDISPLAY。
(( ${ZSH_AUTOSUGGEST_IGNORE_WIDGETS[(Ie)user-complete]} )) ||
    ZSH_AUTOSUGGEST_IGNORE_WIDGETS+=(user-complete)
# 粘贴会改变输入内容，清除粘贴前的历史建议，避免 Tab 再次插入。
(( ${ZSH_AUTOSUGGEST_CLEAR_WIDGETS[(Ie)bracketed-paste]} )) ||
    ZSH_AUTOSUGGEST_CLEAR_WIDGETS+=(bracketed-paste)

# 语法高亮可能在异步建议返回后重置颜色。重绘前只补回未接受路径的灰色。
_cd_suggestion_highlight() {
    [[ $BUFFER == [[:space:]]#cd[[:space:]]* && -n $POSTDISPLAY ]] || return 0
    local style="$#BUFFER $(( $#BUFFER + $#POSTDISPLAY )) $ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE"
    (( ${region_highlight[(Ie)$style]} )) || region_highlight+=("$style")
}
autoload -Uz add-zle-hook-widget
add-zle-hook-widget line-pre-redraw _cd_suggestion_highlight

# 自定义别名
if (( $+functions[vsplit_tab] && $+functions[split_tab] )); then
    alias vv=vsplit_tab  # 竖分屏
    alias hh=split_tab   # 横分屏
fi

# alias kdiff=kitty +kitten diff
# 截短主机名：取第一个 '-' 之前的部分（如 ea134-v-sw-remote-dev02 → ea134）
_short_host=${HOST%%[.-]*}
PROMPT='$CYAN%n@$YELLOW${_short_host}:$GREEN$(_fish_collapsed_pwd)%f > '

# {{{ 杂项
# 允许在交互模式中使用注释  例如：
# cmd #这是注释
setopt INTERACTIVE_COMMENTS

#禁用 core dumps
limit coredumpsize 0

# Vi 模式，缩短 Esc 等待时间（单位：百分之一秒）
bindkey -v
KEYTIMEOUT=10

# vi 模式下恢复 Ctrl-r 增量历史搜索
bindkey '^r' history-incremental-search-backward

# vi 模式下恢复 bash/emacs 习惯快捷键
# 光标移动
bindkey '^a' beginning-of-line      # Ctrl-a 行首（增量搜索中可退出搜索）
bindkey '^e' .end-of-line           # Ctrl-e 到已输入文本末尾，不接受灰色建议
bindkey '^f' .forward-char          # Ctrl-f 仅移动光标，右方向键接受建议
bindkey '^b' backward-char          # Ctrl-b 后退一字符
bindkey '^[f' forward-word          # Alt-f 前进一词
bindkey '^[b' backward-word         # Alt-b 后退一词

# 删除/剪切
bindkey '^k' kill-line              # Ctrl-k 删到行尾
bindkey '^u' backward-kill-line     # Ctrl-u 删到行首
bindkey '^w' backward-kill-word     # Ctrl-w 删前一词
bindkey '^d' delete-char-or-list    # Ctrl-d 删除当前字符/列补全
bindkey '^[d' kill-word             # Alt-d 删后一词

# 撤销/粘贴
bindkey '^_' undo                   # Ctrl-/ 撤销
bindkey '^y' yank                   # Ctrl-y 粘贴

# 历史导航
bindkey '^p' up-line-or-history     # Ctrl-p 上一条历史
bindkey '^n' down-line-or-history   # Ctrl-n 下一条历史
bindkey '^[.' insert-last-word      # Alt-. 上一条命令最后一个参数

# 词操作
bindkey '^t' transpose-chars        # Ctrl-t 交换两个字符
bindkey '^[t' transpose-words       # Alt-t 交换两个词
bindkey '^[c' capitalize-word       # Alt-c 首字母大写
bindkey '^[u' up-case-word          # Alt-u 全大写
bindkey '^[l' down-case-word        # Alt-l 全小写

#}}}


# {{{ 自定义补全
#补全 ping
zstyle ':completion:*:ping:*' hosts 192.168.1.{1,50,51,100,101} www.google.com

#错误校正
zstyle ':completion:*' completer _complete _match _approximate
zstyle ':completion:*:approximate:*' max-errors 1 numeric

# cd ~ 补全顺序
zstyle ':completion:*:-tilde-:*' group-order 'named-directories' 'path-directories' 'users' 'expand'
# }}}

## {{{ 空行(光标在行首)补全 "cd "
user-complete(){
    # cd 的历史路径每次只接受一级，右方向键仍接受整条建议。
    if [[ -n "$POSTDISPLAY" && $CURSOR -eq ${#BUFFER} ]]; then
        if [[ $BUFFER == [[:space:]]#cd[[:space:]]* ]]; then
            local suggestion="$BUFFER$POSTDISPLAY"
            local level='^/*(\\.|[^/[:space:];&|<>])+/*'
            if [[ $POSTDISPLAY == /* && $BUFFER != *[[:space:]] ]]; then
                LBUFFER+=/
            elif [[ $POSTDISPLAY =~ $level ]]; then
                LBUFFER+=$MATCH
            else
                zle expand-or-complete
                return
            fi
            zle autosuggest-suggest -- "$suggestion"
        else
            zle autosuggest-accept
        fi
        return
    fi
    case $BUFFER in
        "" )                       # 空行填入 "cd "
            BUFFER="cd "
            ;;
        "cd --" )                  # "cd --" 替换为 "cd +"
            BUFFER="cd +"
            ;;
        "cd +-" )                  # "cd +-" 替换为 "cd -"
            BUFFER="cd -"
            ;;
        * ) zle expand-or-complete; return ;;
    esac
    CURSOR=${#BUFFER}
    zle expand-or-complete
}

zle -N user-complete
bindkey "\t" user-complete
#}}}

zmodload zsh/mathfunc
autoload -U zsh-mime-setup
zsh-mime-setup
# .sh 文件用编辑器打开而非直接执行
zstyle ':mime:.sh:' handler '${EDITOR:-vi} %s'

# 文件批量重命名
autoload -U zmv

# 扩展通配符
setopt EXTENDED_GLOB

# 安装器会自动维护以下标记区块，保留在入口文件中。
# >>> ai-coding-trace >>>
export PATH="$HOME/.r2c/bin:$PATH"
# <<< ai-coding-trace <<<
# >>> cli-hub install (managed) >>>
[[ -r "$HOME/.cli-hub/env" ]] && source "$HOME/.cli-hub/env"
# <<< cli-hub install (managed) <<<

# loongsuite-pilot BEGIN qodercli-intercept
if ! alias qodercli >/dev/null 2>&1 && ! typeset -f qodercli >/dev/null 2>&1; then
  eval 'qodercli() { "$HOME/.loongsuite-pilot/hooks/qodercli-runtime-wrapper.sh" "$@"; }'
fi
# loongsuite-pilot END qodercli-intercept

# >>> ai-coding-trace qoder-token-usage >>>
export QODER_EXPOSE_TOKEN_USAGE=1
export QODERCN_EXPOSE_TOKEN_USAGE=1
# <<< ai-coding-trace qoder-token-usage <<<

# loongsuite-pilot BEGIN qoderclicn-intercept
if ! alias qoderclicn >/dev/null 2>&1 && ! typeset -f qoderclicn >/dev/null 2>&1; then
  eval 'qoderclicn() { LOONGSUITE_QODERCLI_FLAVOR=qoderclicn "$HOME/.loongsuite-pilot/hooks/qodercli-runtime-wrapper.sh" "$@"; }'
fi
# loongsuite-pilot END qoderclicn-intercept

# loongsuite-pilot BEGIN claude-code-intercept
if ! alias claude >/dev/null 2>&1 && ! typeset -f claude >/dev/null 2>&1; then
  eval 'claude() { BUN_OPTIONS="--preload=$HOME/.loongsuite-pilot/hooks/claude-code-fetch-intercept.mjs ${BUN_OPTIONS}" command claude "$@"; }'
fi
# loongsuite-pilot END claude-code-intercept

# QODER_DISPATCHER_PATH v1
path=("$HOME/.qoder/entry" ${path:#"$HOME/.qoder/entry"})
export PATH
# END QODER_DISPATCHER_PATH v1

# added by dbx installer
path=("$HOME/.dbx/bin" $path)
# >>> loongsuite-pilot copilot otel >>>
if [[ -f "$HOME/.loongsuite-pilot/state/copilot/otel-enabled" ]] && [[ -z "${COPILOT_OTEL_FILE_EXPORTER_PATH+x}" ]] && [[ -z "${OTEL_EXPORTER_OTLP_ENDPOINT+x}" ]] && [[ -z "${COPILOT_OTEL_EXPORTER_TYPE+x}" ]] && [[ -z "${COPILOT_OTEL_ENABLED+x}" ]]; then
  if (umask 077; mkdir -p "$HOME/.loongsuite-pilot/state/copilot/otel"); then
    export COPILOT_OTEL_FILE_EXPORTER_PATH="$HOME/.loongsuite-pilot/state/copilot/otel"/copilot-$(date -u +%Y%m%dT%H%M%S)-$$.jsonl
  fi
fi
# <<< loongsuite-pilot copilot otel <<<
