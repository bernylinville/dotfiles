#!/usr/bin/env bash
#
# Dotfiles 安装脚本
# 使用 GNU Stow 管理 symlink
#
# 用法:
#   ./install.sh          # 安装所有模块
#   ./install.sh zsh      # 只安装 zsh 模块
#

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"
TARGET_DIR="$HOME"

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

info()  { echo -e "${GREEN}[INFO]${NC} $*"; }
warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
error() { echo -e "${RED}[ERROR]${NC} $*" >&2; }

# 检查 stow 是否安装
check_stow() {
    if ! command -v stow &>/dev/null; then
        error "GNU Stow 未安装"
        if [[ "$(uname)" == "Darwin" ]]; then
            echo "  请运行: brew install stow"
        elif command -v apt &>/dev/null; then
            echo "  请运行: sudo apt install -y stow"
        elif command -v pacman &>/dev/null; then
            echo "  请运行: sudo pacman -S stow"
        else
            echo "  请通过系统包管理器安装 stow"
        fi
        exit 1
    fi
}

# 备份已有文件（如果不是 symlink）
backup_if_needed() {
    local file="$1"
    if [[ -f "$TARGET_DIR/$file" && ! -L "$TARGET_DIR/$file" ]]; then
        local backup="$TARGET_DIR/${file}.bak.$(date +%Y%m%d%H%M%S)"
        warn "备份已有文件: $TARGET_DIR/$file → $backup"
        mv "$TARGET_DIR/$file" "$backup"
    fi
}

# 获取所有可用的 stow 包（即 dotfiles 下的子目录）
get_packages() {
    local packages=()
    for dir in "$DOTFILES_DIR"/*/; do
        local pkg="$(basename "$dir")"
        # 跳过隐藏目录和非 stow 包目录
        [[ "$pkg" == .* ]] && continue
        packages+=("$pkg")
    done
    echo "${packages[@]}"
}

# 安装指定的 stow 包
install_package() {
    local pkg="$1"

    if [[ ! -d "$DOTFILES_DIR/$pkg" ]]; then
        error "包 '$pkg' 不存在"
        return 1
    fi

    # 备份该包中所有文件
    for file in $(find "$DOTFILES_DIR/$pkg" -maxdepth 1 -type f -name '.*' -printf '%f\n' 2>/dev/null || \
                  find "$DOTFILES_DIR/$pkg" -maxdepth 1 -type f -name '.*' -exec basename {} \;); do
        backup_if_needed "$file"
    done

    info "安装模块: $pkg"
    stow -d "$DOTFILES_DIR" -t "$TARGET_DIR" --restow "$pkg"
}

# 卸载指定的 stow 包
uninstall_package() {
    local pkg="$1"
    info "卸载模块: $pkg"
    stow -d "$DOTFILES_DIR" -t "$TARGET_DIR" --delete "$pkg"
}

# 主逻辑
main() {
    check_stow

    local action="install"
    local packages=()

    # 解析参数
    while [[ $# -gt 0 ]]; do
        case "$1" in
            --uninstall|-u)
                action="uninstall"
                ;;
            --help|-h)
                echo "用法: $0 [选项] [包名...]"
                echo ""
                echo "选项:"
                echo "  --uninstall, -u    卸载（移除 symlink）"
                echo "  --help, -h         显示帮助"
                echo ""
                echo "可用模块: $(get_packages)"
                exit 0
                ;;
            *)
                packages+=("$1")
                ;;
        esac
        shift
    done

    # 如果没指定包，安装所有
    if [[ ${#packages[@]} -eq 0 ]]; then
        read -ra packages <<< "$(get_packages)"
    fi

    if [[ ${#packages[@]} -eq 0 ]]; then
        warn "没有找到可安装的模块"
        exit 0
    fi

    for pkg in "${packages[@]}"; do
        if [[ "$action" == "install" ]]; then
            install_package "$pkg"
        else
            uninstall_package "$pkg"
        fi
    done

    echo ""
    info "完成！请重新打开终端或运行 'source ~/.zshrc' 使配置生效。"
}

main "$@"
