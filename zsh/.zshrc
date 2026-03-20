#
# .zshrc
#
# @author kchou
# @desc 自建 zsh 配置，不依赖 oh-my-zsh 等框架
#       插件通过系统包管理器安装（Homebrew / pacman）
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
setopt SHARE_HISTORY          # 多终端共享历史
setopt APPEND_HISTORY         # 追加而非覆盖

# Glob 行为：未匹配时不报错，像 bash 一样传递原始字符串
unsetopt NOMATCH

# 默认编辑器
export EDITOR='vim'
export VISUAL='vim'

# Locale
export LANG='en_US.UTF-8'
export LC_ALL='en_US.UTF-8'

# =============================================================================
# 2. PATH 管理
# =============================================================================

# 检测 Homebrew 路径（macOS Intel vs Apple Silicon）
if [[ -f /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -f /usr/local/bin/brew ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
fi

# 用户级 bin 目录
typeset -U path  # 去重
path=(
    $HOME/.local/bin
    $HOME/bin
    $path
)

# mise（多语言版本管理）
if command -v mise &>/dev/null; then
    eval "$(mise activate zsh)"
fi

# =============================================================================
# 3. 颜色
# =============================================================================

# macOS ls 颜色
export CLICOLOR=1
export CLICOLOR_FORCE=1

# Linux ls 颜色
if [[ "$(uname)" == "Linux" ]]; then
    alias ls='ls --color=auto'
fi

alias grep='grep --color=auto'

# =============================================================================
# 4. 补全系统
# =============================================================================

# 插件路径检测（Homebrew vs pacman）
typeset -A _plugin_paths
if [[ -n "$HOMEBREW_PREFIX" ]]; then
    # macOS: Homebrew 安装的插件
    _plugin_base="$HOMEBREW_PREFIX/share"

    # zsh-completions: 额外补全定义
    [[ -d "$_plugin_base/zsh-completions" ]] && \
        fpath=("$_plugin_base/zsh-completions" $fpath)
elif [[ -d /usr/share/zsh/plugins ]]; then
    # Arch Linux: pacman/paru 安装的插件
    _plugin_base="/usr/share/zsh/plugins"
fi

# 初始化补全系统
autoload -Uz compinit && compinit

# 大小写不敏感补全
zstyle ':completion:*' matcher-list \
    'm:{[:lower:][:upper:]}={[:upper:][:lower:]}' \
    'r:|=*' 'l:|=* r:|=*'

# 补全菜单选择模式
zstyle ':completion:*' menu select

# 补全列表着色
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"

# =============================================================================
# 5. 插件加载
# =============================================================================
# 加载顺序：autosuggestions → syntax-highlighting → history-substring-search
# history-substring-search 必须在 syntax-highlighting 之后加载

_load_plugin() {
    local plugin_name="$1"
    local plugin_file

    if [[ -n "$HOMEBREW_PREFIX" ]]; then
        plugin_file="$HOMEBREW_PREFIX/share/$plugin_name/$plugin_name.zsh"
    elif [[ -d "/usr/share/zsh/plugins/$plugin_name" ]]; then
        # Arch Linux: pacman/paru 安装的插件
        plugin_file="/usr/share/zsh/plugins/$plugin_name/$plugin_name.zsh"
    fi

    if [[ -f "$plugin_file" ]]; then
        source "$plugin_file"
    fi
}

# zsh-autosuggestions: 灰色提示历史命令，按 → 接受
_load_plugin "zsh-autosuggestions"
export ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=8'
export ZSH_AUTOSUGGEST_STRATEGY=(history completion)

# Catppuccin Frappé 主题（必须在 zsh-syntax-highlighting 之前加载）
[[ -f ~/.config/zsh/catppuccin_frappe-zsh-syntax-highlighting.zsh ]] && \
    source ~/.config/zsh/catppuccin_frappe-zsh-syntax-highlighting.zsh

# zsh-syntax-highlighting: 命令语法高亮（使用 Catppuccin 配色）
_load_plugin "zsh-syntax-highlighting"

# zsh-history-substring-search: 上下箭头搜索包含当前输入的历史
_load_plugin "zsh-history-substring-search"

unfunction _load_plugin

# =============================================================================
# 6. 键绑定
# =============================================================================

# 上下箭头绑定历史子串搜索
bindkey '^[[A' history-substring-search-up
bindkey '^[[B' history-substring-search-down

# Home / End 键
bindkey '^[[H' beginning-of-line
bindkey '^[[F' end-of-line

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
# 主题: Catppuccin Frappé
if command -v starship &>/dev/null; then
    eval "$(starship init zsh)"
else
    # Starship 未安装时的 fallback 提示符
    export PS1=$'\n'"%F{green}%*%f %F{blue}%3~%f"$'\n'"%F{white}$ %f"
fi

# =============================================================================
# 9. 平台特定设置
# =============================================================================

if [[ "$(uname)" == "Darwin" ]]; then
    # Homebrew 每周自动更新一次
    export HOMEBREW_AUTO_UPDATE_SECS=604800

    # Bash 风格的 time 输出
    export TIMEFMT=$'\nreal\t%*E\nuser\t%*U\nsys\t%*S'
fi

# =============================================================================
# 10. 本地配置（不纳入版本控制）
# =============================================================================

[[ -f ~/.zshrc.local ]] && source ~/.zshrc.local
