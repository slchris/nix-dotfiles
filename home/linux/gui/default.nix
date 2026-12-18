# Linux 桌面层：i3（X11）或 Hyprland（Wayland），由 dotfiles.desktop.compositor 选择。
# 系统层（显卡驱动、输入法框架、登录界面）在 homelab 仓库。
# 各模块内部用 mkIf 按 compositor 控制是否生效，这里全部无条件 import。
{
  imports = [
    ../../base
    ./apps.nix
    ./dunst.nix
    ./fcitx5.nix
    ./fonts.nix
    ./gtk.nix
    ./hyprland.nix
    ./i3.nix
    ./lock.nix
    ./osd.nix
    ./picom.nix
    ./polybar.nix
    ./power.nix
    ./rofi.nix
    ./screenshot.nix
    ./terminal.nix
  ];
}
