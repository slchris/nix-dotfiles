# nix-dotfiles

个人的 home-manager 配置，目前用在 taiki 与 hanrin（NixOS + i3/X11）和 sairin（NixOS + Hyprland/Wayland）上。

系统层的配置（显卡驱动、输入法框架、LightDM、备份）不在 nix-dotfiles 里，但桌面合成器需要系统层配合：`dotfiles.desktop.compositor`（`i3` 或 `hyprland`，默认 `i3`）要与 NixOS 侧的 `workstation.desktop.compositor` 设成同一个值。私密配置放在私有仓库 nix-secrets。

## 目录

- `home/base`：bash、git、tmux、配色、命令行工具
- `home/linux/gui`：按 `dotfiles.desktop.compositor` 切换两套桌面：i3（polybar、picom、rofi、dunst、flameshot、锁屏）或 Hyprland（hyprland.conf、waybar、swaync、hyprlock/hypridle、hyprpaper、cliphist、hyprshot、hyprpolkitagent）；另含 alacritty、字体、fcitx5 皮肤、osd、power
- `hosts/<主机>.nix`：每台机器的合成器、显示器、缩放、字号、壁纸和软件分组
- `users/<用户>.nix`：个人身份，包括 git 提交者、签名密钥和私密配置

配色是 Catppuccin Mocha。字体用 Inter、思源黑体和 Maple Mono NF CN。

## 使用

在 NixOS 的 flake 里加入：

```nix
inputs.nix-dotfiles = {
  url = "github:slchris/nix-dotfiles";
  inputs.nixpkgs.follows = "nixpkgs";
  inputs.home-manager.follows = "home-manager";
};
```

然后同时引用主机和用户的模块：

```nix
home-manager.users.chris.imports = [
  nix-dotfiles.homeModules.taiki
  nix-dotfiles.homeModules.chris
];
nixpkgs.config.allowUnfreePredicate =
  pkg: builtins.elem (lib.getName pkg) nix-dotfiles.lib.unfreePackages;
```

系统层还需要配合：
- i3：`services.xserver.windowManager.i3`、`programs.i3lock`。
- Hyprland：`programs.hyprland`（含 XWayland）、`security.pam.services.hyprlock`、fcitx5 的 `waylandFrontend`，以及 `dotfiles.desktop.compositor = "hyprland"`。
- 两者都要 `programs.dconf` 与 fcitx5。

## Hyprland 桌面

`home/linux/gui/hyprland.nix` 只在 `dotfiles.desktop.compositor == "hyprland"` 时生效，其余 i3 相关模块用 `mkIf` 关掉，互不冲突：

- 窗口规则与快捷键在 `hyprland.conf`（`$mod = SUPER`），键位与 i3 对齐；`xkbOptions` 写进 `input:kb_options`，`monitor` 由 `cfg.monitor` 与 `cfg.scale`（`dpi / 96`）生成 `monitor=...,preferred,auto,<scale>`。
- 状态栏 waybar、通知 swaync、锁屏 hyprlock + 空闲 hypridle、壁纸 hyprpaper、剪贴板 cliphist、截图 hyprshot、认证弹窗 hyprpolkitagent。
- XDG 自启动由 `systemd.enableXdgAutostart = true` 打开（fcitx5、nm-applet 随 `hyprland-session.target` 启动）。
- catppuccin 的 hyprland 模块只支持 lua 配置格式，已关闭，配色用 `home/linux/gui/palette.nix` 手写。

私密配置通过 `dotfiles.secrets.sopsFile` 传入，不设置就不启用。

同一台机器上的其他用户引用同一个主机模块，再写自己的身份：

```nix
home-manager.users.alice.imports = [
  nix-dotfiles.homeModules.taiki
  {
    dotfiles.git = {
      name = "Alice";
      email = "alice@example.com";
      signingKey = "0x0123456789ABCDEF";
      publicKeys = [ ./alice.asc ];
    };
  }
];
```

一个用户有多把密钥时，用 `dotfiles.git.includes` 按目录切换身份，例如 `condition = "gitdir:~/work/"`。

## pass

`dotfiles.pass` 设置密码库的 git 远端。登录后如果 `~/.password-store` 不存在，会自动克隆，解密条目时需要插入 OpenPGP 卡。`Mod+p` 用 rofi 搜索条目。

## OpenPGP 卡

签名密钥在 YubiKey 这类 OpenPGP 卡上时，登录桌面或插卡后会自动执行一次 `gpg --card-status`，记下卡上的私钥，之后 git 提交直接签名。系统层需要启用 pcscd，并允许用户的 systemd 服务访问读卡器，taiki 的做法见 homelab 仓库的 `nix/workstations/nixos/apps.nix`。

## 新增主机

复制 `hosts/taiki.nix` 并修改，再把主机名加进 `flake.nix` 的 `hosts`。

atuin 要在新机器上登录一次。先在已有机器上执行 `atuin key` 得到助记词，再在新机器上执行下面的命令，按提示输入口令和助记词：

```sh
atuin login -u chris
atuin sync
```

## CI

每次推送执行 `.github/workflows/check.yml`：用 gitleaks 扫描全部提交、`nix fmt -- --ci` 检查格式、测试 OpenCode 配置迁移、求值所有 homeConfigurations。提交前在本机执行 `nix fmt`。

### 移除旧 codex-cu

`home/base/opencode.nix` 不再注册 `codex-cu`，原来的 `codex-cu-proxy.py` 已删除。激活时使用 `opencode-config-merge.jq` 合并配置，并显式删除 `.mcp["codex-cu"]`，避免旧 JSONC 条目残留；已有的模型、provider、权限和其他 MCP 设置仍优先保留。Codex 应用和 `~/.local/state/codex-cu-proxy` 中的历史记录不在清理范围内。

配置变更后退出并重新启动 OpenCode，运行中的会话不会热重载 MCP。迁移测试验证旧条目清理、其他设置保留、重复合并和错误输入：

```sh
nix build --no-link path:.#checks.aarch64-darwin.opencode-config-merge
```

## 备注

- catppuccin/nix 的 polybar、starship、fzf 模块在求值时要读取主题文件（IFD），没有 Linux 构建机的 Mac 上会求值失败。这三个模块已关闭，颜色按 `home/linux/gui/palette.nix` 手写。
- 新增 unfree 软件时，同时修改 `unfree.nix`。
