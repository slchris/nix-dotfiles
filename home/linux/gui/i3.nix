{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.desktop;
  c = import ../../palette.nix;
  mod = "Mod4";

  # 窗口配色取自 Catppuccin 官方的 i3 配色方案。
  colorSet = border: text: {
    inherit border text;
    background = c.base;
    indicator = c.rosewater;
    childBorder = border;
  };
in
lib.mkIf (config.dotfiles.desktop.compositor == "i3") {
  # 由 home-manager 生成 ~/.xsession 启动 i3。部署时重启 display-manager 会直接杀掉会话，
  # graphical-session.target 与旧的 DISPLAY 留在 systemd 用户实例里；~/.xprofile 在下次登录时先清理它们。
  xsession.enable = true;
  # ~/.xsession 取代了 NixOS 的会话脚本，fcitx5、nm-applet 这些 XDG 自启动项要由它拉起。
  xdg.autostart.enable = true;

  xsession.windowManager.i3 = {
    enable = true;
    config = {
      modifier = mod;
      terminal = "alacritty";
      menu = "rofi -show drun";
      fonts = {
        names = [
          "Inter"
          "Source Han Sans SC"
          "Symbols Nerd Font"
        ];
        size = cfg.fontSize + 0.0;
      };

      window = {
        border = 2 * cfg.scale;
        titlebar = false;
        hideEdgeBorders = "none";
      };
      floating = {
        border = 2 * cfg.scale;
        titlebar = false;
        criteria = [
          { class = "Pavucontrol"; }
          { class = "Nm-connection-editor"; }
          { class = "fcitx5-config-qt"; }
          { class = ".blueman-manager-wrapped"; }
          { window_role = "pop-up"; }
          { window_role = "dialog"; }
          { window_type = "dialog"; }
        ];
      };
      gaps = {
        inner = 8 * cfg.scale;
        outer = 4 * cfg.scale;
      };
      focus.followMouse = false;

      colors = {
        focused = colorSet c.lavender c.text;
        focusedInactive = colorSet c.overlay0 c.text;
        unfocused = colorSet c.surface1 c.subtext0;
        urgent = colorSet c.peach c.peach;
        placeholder = colorSet c.overlay0 c.text;
        background = c.base;
      };

      # 状态栏用 polybar，不用 i3 自带的 i3bar。
      bars = [ ];

      startup = [
        # polybar 不由 tray.target 自启（见 polybar.nix）：那样它会在 i3 之前启动，
        # i3/xwindow 模块初始化失败后被永久禁用，状态栏缺块且不会自愈。这里由 i3
        # 在启动和重载时负责拉起/重启，此时 i3 的 IPC 一定可用。
        {
          command = "systemctl --user restart polybar";
          always = true;
          notification = false;
        }
      ]
      ++ lib.optional (cfg.wallpaper != null) {
        command = "${pkgs.feh}/bin/feh --no-fehbg --bg-fill ${cfg.wallpaper}";
        always = true;
        notification = false;
      };

      # 在默认快捷键基础上追加或覆盖。音量、亮度、性能模式这些调节后要弹提示的按键在 osd.nix。
      keybindings = lib.mkOptionDefault {
        "${mod}+d" = "exec --no-startup-id rofi -show drun";
        "${mod}+Tab" = "exec --no-startup-id rofi -show window";
        "${mod}+b" = "exec google-chrome-stable";
        "${mod}+e" = "exec thunar";
        "${mod}+Shift+x" = "exec --no-startup-id loginctl lock-session";
        # polybar 的 tray 图标增减偶发错位（上游 polybar#3044），一键重启状态栏恢复。
        "${mod}+Shift+b" = "exec --no-startup-id systemctl --user restart polybar";
        "XF86AudioPlay" = "exec --no-startup-id ${pkgs.playerctl}/bin/playerctl play-pause";
        "XF86AudioNext" = "exec --no-startup-id ${pkgs.playerctl}/bin/playerctl next";
        "XF86AudioPrev" = "exec --no-startup-id ${pkgs.playerctl}/bin/playerctl previous";
      };
    };
  };
}
