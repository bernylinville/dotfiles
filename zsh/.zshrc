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

# Catppuccin Latte 主题（必须在 zsh-syntax-highlighting 之前加载；frappe 同目录保留）
[[ -f ~/.config/zsh/catppuccin_latte-zsh-syntax-highlighting.zsh ]] && \
    source ~/.config/zsh/catppuccin_latte-zsh-syntax-highlighting.zsh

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
