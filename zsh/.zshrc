#
# .zshrc
#
# @author kchou
# @desc 自建 zsh 配置，不依赖 oh-my-zsh 等框架
#       插件通过系统包管理器安装（Homebrew / apt / pacman）
#

# =============================================================================
# 1. 基础配置
# =============================================================================

# 历史记录
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt HIST_IGNORE_ALL_DUPS   # 去除所有重复记录
setopt HIST_FIND_NO_DUPS      # 搜索时跳过重复
setopt HIST_REDUCE_BLANKS     # 删除多余空格
setopt SHARE_HISTORY          # 多终端共享历史（已包含 APPEND_HISTORY）
setopt INTERACTIVE_COMMENTS   # 交互式命令行允许 # 注释
setopt HIST_IGNORE_SPACE      # 空格开头的命令不入历史（凭据防泄漏）
setopt EXTENDED_HISTORY       # 历史带时间戳

# 目录导航增强（原生 0 开销：直接输目录名进入、cd -<Tab> 选目录栈）
setopt AUTO_CD
setopt AUTO_PUSHD
setopt PUSHD_IGNORE_DUPS
setopt PUSHD_SILENT

# 自动屏蔽含常见凭据关键字的命令落盘（忽略大小写，HIST_IGNORE_SPACE 的自动兜底）
zshaddhistory() {
    local line="${(L)1}"
    [[ "$line" == *(password|passwd|token|secret|api_key|api-key|access_key|authorization:*|bearer\ )* ]] && return 1
    return 0
}

# Glob 行为：未匹配时不报错，像 bash 一样传递原始字符串
unsetopt NOMATCH

# 默认编辑器
export EDITOR='vim'
export VISUAL='vim'

# Locale
if [[ "$OSTYPE" == darwin* ]]; then
    export LANG='en_US.UTF-8'
    export LC_ALL='en_US.UTF-8'
elif [[ -f /usr/lib/locale/locale-archive || -d /usr/lib/locale/en_US.utf8 ]]; then
    export LANG="${LANG:-en_US.UTF-8}"
else
    export LANG='C.UTF-8'
fi

# =============================================================================
# 2. PATH 管理
# =============================================================================

# 基础 PATH 由 ~/.zshenv（所有 shell）和 ~/.zprofile（登录 shell，path_helper 之后）管理，
# 这里只补交互式的部分。
typeset -U PATH path  # 同步去重标量 PATH 与数组 path
[[ -d "$HOME/bin" ]] && path=("$HOME/bin" $path)

# mise（多语言版本管理）
# 不缓存 activate 输出：它会把当时的 PATH 冻成绝对快照，之后每次开 shell 都会冲掉
# 启动器注入的前缀（Rex 的 REX_BIN_DIR、VS Code、OrbStack）。裸跑只要 9ms。
if (( $+commands[mise] )); then
    eval "$(mise activate zsh)"
fi

# Rex CLI（Rex 终端里由 server 注入 REX_BIN_DIR）
# 必须在 mise activate 之后，和 ~/.zshenv、~/.zprofile 里那份靠 typeset -U 幂等去重
if [[ -n "${REX_BIN_DIR:-}" && -x "$REX_BIN_DIR/rex" ]]; then
    path=("$REX_BIN_DIR" $path)
fi

# =============================================================================
# 3. 颜色
# =============================================================================

if [[ "$OSTYPE" == darwin* ]]; then
    # macOS ls 颜色
    export CLICOLOR=1
    export CLICOLOR_FORCE=1
elif [[ "$OSTYPE" == linux* ]]; then
    # Linux ls 颜色（初始化 LS_COLORS，同时供 zsh 补全菜单着色）
    if (( $+commands[dircolors] )); then
        [[ -r ~/.dircolors ]] && eval "$(dircolors -b ~/.dircolors)" || eval "$(dircolors -b)"
    fi
    alias ls='ls --color=auto'
fi

alias grep='grep --color=auto'

# =============================================================================
# 4. 补全系统
# =============================================================================

# 补全目录检测（Homebrew / Debian-Ubuntu / Arch / 用户级）
_comp_dirs=()
if [[ -n "${HOMEBREW_PREFIX:-}" ]]; then
    _plugin_base="$HOMEBREW_PREFIX/share"

    # zsh/site-functions: Homebrew 安装的核心补全（brew/gh/git/kubectl/mise/lazygit...）
    # zsh-completions: 额外补全定义
    for _d in "$_plugin_base/zsh/site-functions" "$_plugin_base/zsh-completions"; do
        if [[ -d "$_d" ]]; then
            fpath=("$_d" $fpath)
            _comp_dirs+=("$_d")
        fi
    done
    unset _d
elif [[ -d /usr/share/zsh/plugins ]]; then
    # Arch Linux: pacman/paru 安装的插件
    _plugin_base="/usr/share/zsh/plugins"
fi

# 用户级静态补全目录（例如 Linux/WSL 上离线生成的 _mise/_uv/_gh/_kubectl/_helm）
if [[ -d "$HOME/.local/share/zsh/completions" ]]; then
    fpath=("$HOME/.local/share/zsh/completions" $fpath)
    _comp_dirs+=("$HOME/.local/share/zsh/completions")
fi

# 用户级 zsh-completions（例如 Ubuntu/WSL 下无 apt 包时 clone 到此处）
if [[ -d "$HOME/.local/share/zsh/plugins/zsh-completions/src" ]]; then
    fpath=("$HOME/.local/share/zsh/plugins/zsh-completions/src" $fpath)
    _comp_dirs+=("$HOME/.local/share/zsh/plugins/zsh-completions/src")
fi

# Debian/Ubuntu 系统包补全目录（已在默认 fpath 中，仅用于监控 mtime）
[[ -d /usr/share/zsh/vendor-completions ]] && _comp_dirs+=(/usr/share/zsh/vendor-completions)

# 初始化补全系统
autoload -Uz compinit
_zcompdump="${ZDOTDIR:-$HOME}/.zcompdump"
_zcomp_rebuild=0
if [[ ! -s "$_zcompdump" ]]; then
    _zcomp_rebuild=1
else
    # 全量 compinit 重建 .zcompdump 约 150-220ms，所以按 24h 兜底；
    # 新装工具更新补全目录 mtime 时立刻触发重建，不必等一天。
    _zcomp_stale=(${_zcompdump}(Nmh+24))
    (( ${#_zcomp_stale} )) && _zcomp_rebuild=1
    for _d in "${_comp_dirs[@]}"; do
        [[ "$_d" -nt "$_zcompdump" ]] && { _zcomp_rebuild=1; break; }
    done
    unset _zcomp_stale _d
fi
if (( _zcomp_rebuild )); then
    compinit -d "$_zcompdump"
else
    compinit -C -d "$_zcompdump"
fi
unset _zcompdump _zcomp_rebuild _comp_dirs

# 大小写不敏感补全
zstyle ':completion:*' matcher-list \
    'm:{[:lower:][:upper:]}={[:upper:][:lower:]}' \
    'r:|=*' 'l:|=* r:|=*'

# 补全菜单选择模式
zstyle ':completion:*' menu select

# 补全列表着色
# LS_COLORS 为空时这行注册的是空串，会启用 zsh/complist 内置的默认文件类型配色；
# 直接删掉反而会让补全菜单变成纯文本，所以保留并把空值显式化。
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS:-''}

# SSH/SCP/rsync 补全：优先读取 ~/.ssh/config 里的 Host（过滤通配符与 /etc/hosts 噪点）
_ssh_config_hosts() {
    local -a files=(~/.ssh/config(N.) ~/.ssh/config.d/*(N.))
    (( ${#files} )) || return
    reply=(${=${${(M)${(f)"$(cat "${files[@]}" 2>/dev/null)"}:#[Hh][Oo][Ss][Tt] *}#[Hh][Oo][Ss][Tt] }:#*[\*\?]*})
}
zstyle -e ':completion:*:(ssh|scp|sftp|rsync):*:hosts' hosts _ssh_config_hosts

# =============================================================================
# 5. 插件加载
# =============================================================================
# 加载顺序：autosuggestions → syntax-highlighting → history-substring-search
# history-substring-search 必须在 syntax-highlighting 之后加载

_load_plugin() {
    local plugin_name="$1"
    local -a candidates=()
    local f

    # 1. macOS (Homebrew)
    [[ -n "${HOMEBREW_PREFIX:-}" ]] && \
        candidates+=("$HOMEBREW_PREFIX/share/$plugin_name/$plugin_name.zsh")
    # 2. Arch Linux (pacman/paru)
    candidates+=("/usr/share/zsh/plugins/$plugin_name/$plugin_name.zsh")
    # 3. Debian / Ubuntu (apt)
    candidates+=("/usr/share/$plugin_name/$plugin_name.zsh")
    # 4. 用户级兜底（如 Ubuntu apt 缺失的 zsh-history-substring-search）
    candidates+=("$HOME/.local/share/zsh/plugins/$plugin_name/$plugin_name.zsh")

    for f in "${candidates[@]}"; do
        if [[ -f "$f" ]]; then
            source "$f"
            return 0
        fi
    done
}

# zsh-autosuggestions: 灰色提示历史命令，按 → 接受
# 配置放在 source 之前；这些是插件内部变量，不需要 export
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=8'
ZSH_AUTOSUGGEST_STRATEGY=(history completion)
_load_plugin "zsh-autosuggestions"

# 主题联动：同步切换 Starship + zsh-syntax-highlighting + fzf（Catppuccin Latte / Frappé）
# 状态存在 ~/.cache/zsh/theme，不污染 git 仓库；零外部子进程开销。
_apply_theme() {
    local flavor="${1:-latte}"
    local cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
    local hl_theme="$HOME/.config/zsh/catppuccin_${flavor}-zsh-syntax-highlighting.zsh"

    [[ -f "$hl_theme" ]] && source "$hl_theme"

    if [[ "$flavor" == "frappe" ]]; then
        export FZF_DEFAULT_OPTS="--height=40% --layout=reverse --border \
--color=bg+:#414559,bg:#303446,spinner:#f2d5cf,hl:#e78284 \
--color=fg:#c6d0f5,header:#e78284,info:#ca9ee6,pointer:#f2d5cf \
--color=marker:#babbf1,fg+:#c6d0f5,prompt:#ca9ee6,hl+:#e78284 \
--color=selected-bg:#51576d --color=border:#737994,label:#c6d0f5"
        if [[ -r "$HOME/.config/starship.toml" ]]; then
            local frappe_cfg="$cache_dir/starship-frappe.toml"
            if [[ ! -s "$frappe_cfg" || "$HOME/.config/starship.toml" -nt "$frappe_cfg" ]]; then
                mkdir -p "$cache_dir"
                local _cfg="$(<"$HOME/.config/starship.toml")"
                print -r -- "${_cfg/palette = \"catppuccin_latte\"/palette = \"catppuccin_frappe\"}" >| "$frappe_cfg"
            fi
            export STARSHIP_CONFIG="$frappe_cfg"
        fi
    else
        export FZF_DEFAULT_OPTS="--height=40% --layout=reverse --border \
--color=bg+:#ccd0da,bg:#eff1f5,spinner:#dc8a78,hl:#d20f39 \
--color=fg:#4c4f69,header:#d20f39,info:#8839ef,pointer:#dc8a78 \
--color=marker:#7287fd,fg+:#4c4f69,prompt:#8839ef,hl+:#d20f39 \
--color=selected-bg:#bcc0cc --color=border:#9ca0b0,label:#4c4f69"
        unset STARSHIP_CONFIG
    fi
}

theme() {
    local cache_file="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/theme"
    local arg="${1:-}"
    case "$arg" in
        latte|light)
            mkdir -p "${cache_file:h}"
            print -r -- "latte" >| "$cache_file"
            _apply_theme latte
            echo "Theme switched to Catppuccin Latte (light)"
            ;;
        frappe|dark)
            mkdir -p "${cache_file:h}"
            print -r -- "frappe" >| "$cache_file"
            _apply_theme frappe
            echo "Theme switched to Catppuccin Frappé (dark)"
            ;;
        "")
            local cur="latte"
            [[ -r "$cache_file" ]] && cur="$(<"$cache_file")"
            echo "Current theme: $cur (usage: theme latte|frappe|light|dark)"
            ;;
        *)
            echo "Usage: theme [latte|frappe|light|dark]" >&2
            return 1
            ;;
    esac
}

# 读取持久化主题（默认 latte），必须在 zsh-syntax-highlighting 之前执行
_zsh_theme="latte"
[[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/theme" ]] && _zsh_theme="$(<"${XDG_CACHE_HOME:-$HOME/.cache}/zsh/theme")"
_apply_theme "$_zsh_theme"
unset _zsh_theme

# zsh-syntax-highlighting: 命令语法高亮（使用 Catppuccin 配色）
_load_plugin "zsh-syntax-highlighting"

# zsh-history-substring-search: 上下箭头搜索包含当前输入的历史
_load_plugin "zsh-history-substring-search"

unfunction _load_plugin

# =============================================================================
# 6. 键绑定
# =============================================================================

# 上下箭头绑定历史子串搜索（未装插件时降级为内置前缀搜索；同时兼容 tmux / application 模式）
if (( $+widgets[history-substring-search-up] )); then
    bindkey '^[[A' history-substring-search-up
    bindkey '^[[B' history-substring-search-down
    bindkey '^[OA' history-substring-search-up
    bindkey '^[OB' history-substring-search-down
else
    autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
    zle -N up-line-or-beginning-search
    zle -N down-line-or-beginning-search
    bindkey '^[[A' up-line-or-beginning-search
    bindkey '^[[B' down-line-or-beginning-search
    bindkey '^[OA' up-line-or-beginning-search
    bindkey '^[OB' down-line-or-beginning-search
fi

# Home / End 键（兼容 xterm / tmux / Windows Terminal）
bindkey '^[[H' beginning-of-line
bindkey '^[[F' end-of-line
bindkey '^[OH' beginning-of-line
bindkey '^[OF' end-of-line
bindkey '^[[1~' beginning-of-line
bindkey '^[[4~' end-of-line

# Delete 键
bindkey '^[[3~' delete-char

# Ctrl+X Ctrl+E：用 $EDITOR（vim）编辑当前长命令行，保存退出即执行
autoload -Uz edit-command-line
zle -N edit-command-line
bindkey '^X^E' edit-command-line

# 双击 Esc：行首自动补/取消 sudo（空行时拉取上一条命令补 sudo）
_sudo_command_line() {
    [[ -z "$BUFFER" ]] && LBUFFER="$(fc -ln -1)"
    if [[ "$BUFFER" == sudo\ * ]]; then
        if [[ "$LBUFFER" == sudo\ * ]]; then
            LBUFFER="${LBUFFER#sudo }"
        else
            BUFFER="${BUFFER#sudo }"
        fi
    else
        LBUFFER="sudo $LBUFFER"
    fi
}
zle -N _sudo_command_line
bindkey '\e\e' _sudo_command_line

# fzf：Ctrl+R 历史模糊搜索 / Ctrl+T 文件 / Alt+C 目录（按二进制 mtime 缓存初始化脚本；仅真实终端加载）
if [[ -o interactive && -t 0 ]] && (( $+commands[fzf] )); then
    _fzf_cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/fzf-init.zsh"
    _fzf_bin="$commands[fzf]"
    if [[ ! -s "$_fzf_cache" || "$_fzf_bin" -nt "$_fzf_cache" ]]; then
        mkdir -p "${_fzf_cache:h}"
        fzf --zsh >| "$_fzf_cache" 2>/dev/null || rm -f "$_fzf_cache"
    fi
    [[ -s "$_fzf_cache" ]] && source "$_fzf_cache"
    unset _fzf_cache _fzf_bin
fi

# zoxide：智能目录跳转 z / zi（按二进制 mtime 缓存初始化脚本）
if [[ -o interactive ]] && (( $+commands[zoxide] )); then
    _zoxide_cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zoxide-init.zsh"
    _zoxide_bin="$commands[zoxide]"
    if [[ ! -s "$_zoxide_cache" || "$_zoxide_bin" -nt "$_zoxide_cache" ]]; then
        mkdir -p "${_zoxide_cache:h}"
        zoxide init zsh >| "$_zoxide_cache"
    fi
    source "$_zoxide_cache"
    unset _zoxide_cache _zoxide_bin
fi

# =============================================================================
# 7. 别名
# =============================================================================

# Git 别名
alias gs='git status'
alias gc='git commit'
alias gp='git pull --rebase'
alias gcam='git commit -am'
alias gl='git log --graph --pretty=format:"%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr) %C(bold blue)<%an>%Creset" --abbrev-commit'
alias gd='git diff'
alias ga='git add'
alias gco='git checkout'

# 常用别名
alias ll='ls -lah'
alias la='ls -A'
alias ..='cd ..'
alias ...='cd ../..'

# kubectl 0ms 简写（复用已有静态 _kubectl 补全，不跑动态 eval）
if (( $+commands[kubectl] )); then
    alias k='kubectl'
    compdef k=kubectl 2>/dev/null
fi

# kc：安全切换 ~/.kube 下的多份 kubeconfig（永远导出绝对路径，避免 ~ 未展开陷阱）
kc() {
    local kube_dir="$HOME/.kube"
    if [[ $# -eq 0 ]]; then
        echo "KUBECONFIG: ${KUBECONFIG:-<default: $kube_dir/config>}"
        (( $+commands[kubectl] )) && echo "Context:    $(kubectl config current-context 2>/dev/null || echo '<none>')"
        echo "Available:"
        local f
        for f in "$kube_dir"/*(N.); do
            echo "  - ${f:t}"
        done
        return 0
    fi
    if [[ "$1" == "-" || "$1" == "unset" ]]; then
        unset KUBECONFIG
        echo "KUBECONFIG unset (fallback to $kube_dir/config)"
        return 0
    fi
    local target=""
    if [[ -f "$1" ]]; then
        target="${1:A}"
    elif [[ -f "$kube_dir/$1" ]]; then
        target="$kube_dir/$1"
    elif [[ -f "$kube_dir/$1.conf" ]]; then
        target="$kube_dir/$1.conf"
    elif [[ -f "$kube_dir/$1.yml" ]]; then
        target="$kube_dir/$1.yml"
    else
        echo "kc: kubeconfig not found: $1" >&2
        return 1
    fi
    export KUBECONFIG="$target"
    echo "KUBECONFIG=$KUBECONFIG"
    (( $+commands[kubectl] )) && echo "Context:    $(kubectl config current-context 2>/dev/null || echo '<none>')"
}
_kc() {
    local -a files
    files=(${HOME}/.kube/*(N.:t) -)
    _describe 'kubeconfig' files
}
compdef _kc kc 2>/dev/null

# yazi 包装函数：退出时自动 cd 到 yazi 停留的目录（按 Q 保持原目录）
if (( $+commands[yazi] )); then
    y() {
        local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
        yazi "$@" --cwd-file="$tmp"
        IFS= read -r -d '' cwd < "$tmp"
        [[ -n "$cwd" && "$cwd" != "$PWD" ]] && builtin cd -- "$cwd"
        rm -f -- "$tmp"
    }
fi

# 加载用户别名文件
[[ -f ~/.aliases ]] && source ~/.aliases

# =============================================================================
# 8. 提示符 (Starship)
# =============================================================================

# Starship: 跨 shell 的现代化提示符
# 配置文件: ~/.config/starship.toml (通过 stow 管理)
# 主题: Catppuccin Latte
if [[ "$TERM" != "dumb" && -o interactive ]] && command -v starship &>/dev/null; then
    _starship_cache="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/starship-init.zsh"
    _starship_bin="$(command -v starship)"
    if [[ ! -s "$_starship_cache" || "$_starship_bin" -nt "$_starship_cache" ]]; then
        mkdir -p "${_starship_cache:h}"
        starship init zsh >| "$_starship_cache"
    fi
    source "$_starship_cache"
    unset _starship_cache _starship_bin
elif [[ "$TERM" == "dumb" ]]; then
    export PS1='$ '
else
    # Starship 未安装时的 fallback 提示符
    export PS1=$'\n'"%F{green}%*%f %F{blue}%3~%f"$'\n'"%F{white}$ %f"
fi

# =============================================================================
# 9. 平台特定设置
# =============================================================================

if [[ "$OSTYPE" == darwin* ]]; then
    # Homebrew 每周自动更新一次
    export HOMEBREW_AUTO_UPDATE_SECS=604800
fi

# Bash 风格的 time 输出
export TIMEFMT=$'\nreal\t%*E\nuser\t%*U\nsys\t%*S'

# =============================================================================
# 10. 本地配置（不纳入版本控制）
# =============================================================================

[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local

[[ -d "$HOME/.config/kaku/zsh/bin" ]] && path+=("$HOME/.config/kaku/zsh/bin") # Kaku PATH Integration
[[ -f "$HOME/.config/kaku/zsh/kaku.zsh" ]] && source "$HOME/.config/kaku/zsh/kaku.zsh" # Kaku Shell Integration
[[ -d "$HOME/.kimi-code/bin" ]] && path+=("$HOME/.kimi-code/bin") # kimi-code
[[ -d "$HOME/.mavis/bin" ]] && path+=("$HOME/.mavis/bin") # MiniMax Code
