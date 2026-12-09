# ~/.zshenv — 所有 zsh 进程（交互/非交互/登录/脚本）都会读
# 只放 PATH 与基础变量；插件、补全、hook 一律留在 ~/.zshrc
#
# PATH 必须 export：干净环境（env -i / cron / LaunchAgent / systemd）里 zsh 初始 PATH 没有
# export 属性，不导出的话子进程（含 macOS /etc/zprofile 的 path_helper）看不到这里的修改。

export PATH
typeset -U path PATH

# 禁止 Ubuntu /etc/zsh/zshrc 在 ~/.zshrc 之前重复执行无缓存的全量 compinit
skip_global_compinit=1

# Homebrew 基础变量（仅 macOS 存在时生效）
if [[ -x /opt/homebrew/bin/brew ]]; then
    export HOMEBREW_PREFIX=/opt/homebrew
    export HOMEBREW_CELLAR=/opt/homebrew/Cellar
    export HOMEBREW_REPOSITORY=/opt/homebrew
    [[ ":${INFOPATH:-}:" == *":/opt/homebrew/share/info:"* ]] || \
        export INFOPATH="/opt/homebrew/share/info:${INFOPATH:-}"
elif [[ -x /usr/local/bin/brew && -z "${HOMEBREW_PREFIX:-}" ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
fi

# 核心路径插到「首个系统路径」之前
# 前置会把 .venv / 项目级 mise / 启动器注入的前缀顶到后面；追加又会让 mise/brew 输给 /usr/bin。
# typeset -U 按首次出现去重，所以这条对子 shell 是幂等的（已在前面的不会动位置）。
_core=()
for _d in "$HOME/.local/share/mise/shims" /opt/homebrew/bin /opt/homebrew/sbin "$HOME/bin" "$HOME/.local/bin"; do
    [[ -d "$_d" ]] && _core+=("$_d")
done
if (( ${#_core} )); then
    _i=${path[(i)(/usr/bin|/bin|/usr/sbin|/sbin|/usr/local/bin|/usr/local/sbin)]}
    (( _i == 0 )) && _i=$(( ${#path} + 1 ))
    path[_i,0]=($_core)
fi
unset _core _d _i

# Rex CLI：Rex 终端里 server 注入 REX_BIN_DIR
[[ -n "${REX_BIN_DIR:-}" && -x "$REX_BIN_DIR/rex" ]] && path=("$REX_BIN_DIR" $path)
