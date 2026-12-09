# kchou's dotfiles

个人配置文件，使用 [GNU Stow](https://www.gnu.org/software/stow/) 管理 symlink。

## 支持平台

- macOS (arm64 / x86_64)
- Ubuntu / WSL2 (apt)
- Arch Linux (pacman / paru)

## 目录结构

```
dotfiles/
├── zsh/                        # zsh 配置（stow 包）
│   ├── .zshenv
│   ├── .zprofile
│   ├── .zshrc
│   └── .config/zsh/
│       ├── catppuccin_latte-zsh-syntax-highlighting.zsh
│       └── catppuccin_frappe-zsh-syntax-highlighting.zsh
├── starship/                   # starship 配置（stow 包）
│   └── .config/starship.toml
├── ghostty/                    # ghostty 终端配置（stow 包）
│   └── .config/ghostty/config
├── install.sh                  # 安装脚本（基于 stow）
└── README.md
```

## 主题

- **提示符**：[Starship](https://starship.rs) + [Catppuccin Latte](https://github.com/catppuccin/starship)（保留 Frappé 色板）
- **语法高亮**：[Catppuccin Latte](https://github.com/catppuccin/zsh-syntax-highlighting)（保留 Frappé 主题）
- **终端**：[Ghostty](https://ghostty.org) + [Catppuccin Frappé](https://github.com/catppuccin/ghostty) + Maple Mono NF CN

## 前置依赖

### macOS (Homebrew)

```bash
brew install stow starship zoxide fzf \
    zsh-completions zsh-autosuggestions \
    zsh-history-substring-search zsh-syntax-highlighting
```

### Ubuntu / WSL2 (apt)

```bash
sudo apt update
sudo apt install -y locales zsh zsh-autosuggestions zsh-syntax-highlighting starship stow zoxide fzf
sudo locale-gen en_US.UTF-8

# Ubuntu apt 未收录以下两项，放到用户目录兜底
mkdir -p ~/.local/share/zsh/plugins
git clone --depth=1 https://github.com/zsh-users/zsh-history-substring-search \
    ~/.local/share/zsh/plugins/zsh-history-substring-search
git clone --depth=1 https://github.com/zsh-users/zsh-completions \
    ~/.local/share/zsh/plugins/zsh-completions
chmod -R go-w ~/.local/share/zsh/plugins
```

### Arch Linux (paru / pacman)

```bash
# 使用 paru（推荐，支持 AUR）
paru -S stow starship zsh-completions zsh-autosuggestions \
    zsh-history-substring-search zsh-syntax-highlighting

# 或使用 pacman
sudo pacman -S stow starship zsh-completions zsh-autosuggestions \
    zsh-history-substring-search zsh-syntax-highlighting
```

## 安装

```bash
cd ~/Code/dotfiles
./install.sh          # 安装所有模块（zsh + starship + ghostty）
./install.sh zsh      # 只安装 zsh 模块
```

## 卸载

```bash
./install.sh --uninstall        # 卸载所有模块
./install.sh --uninstall zsh    # 只卸载 zsh 模块
```

## 本地覆盖

不纳入版本控制的本地配置可以放在 `~/.zshrc.local` 中。
