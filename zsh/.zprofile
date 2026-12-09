# ~/.zprofile — 登录 shell 专用
# macOS 的 /etc/zprofile 在本文件之前跑 path_helper，它会把 /etc/paths 里的 /usr/local/bin:/usr/bin:/bin
# 强制挪到最前面，把 ~/.zshenv 的路径全挤到末尾（git 会从 Homebrew 的 2.56 退回 /usr/bin 的 2.54）。
# 这里用同一套「插到首个系统路径之前」的逻辑再纠正一次；在 Linux/WSL 下同样幂等无副作用。
typeset -U path PATH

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

[[ -n "${REX_BIN_DIR:-}" && -x "$REX_BIN_DIR/rex" ]] && path=("$REX_BIN_DIR" $path)
