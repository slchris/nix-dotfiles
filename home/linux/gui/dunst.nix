{ config, lib, ... }:
let
  cfg = config.dotfiles.desktop;
  c = import ../../palette.nix;
in
{
  # 通知：i3 用 dunst、Hyprland 用 swaync（hyprland.nix）。两个都开会争 org.freedesktop.Notifications。
  # osd.nix 的提示通过 notify-send 走栈标签，两者的通知实现都支持。
  services.dunst = {
    enable = cfg.compositor == "i3";
    settings.global = {
      font = "Inter ${toString cfg.fontSize}";
      origin = "top-right";
      offset = "(16, 48)";
      width = 380;
      gap_size = 8;
      padding = 12;
      horizontal_padding = 14;
      frame_width = 2;
      corner_radius = 10;
      icon_theme = "Papirus-Dark";
      enable_recursive_icon_lookup = true;
      max_icon_size = 48;
      # 音量、亮度等提示里的进度条，颜色由 osd 脚本按类别用 hlcolor 指定。
      progress_bar_height = 8;
      progress_bar_frame_width = 0;
      progress_bar_corner_radius = 4;
      progress_bar_max_width = 380;
    };

    # osd 脚本（osd.nix）发出的提示：不进通知历史，边框用强调色。
    settings.osd = {
      appname = "OSD";
      history_ignore = true;
      frame_color = c.lavender;
    };
  };
}
