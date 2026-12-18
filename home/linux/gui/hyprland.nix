# Hyprland（Wayland）桌面：与 i3.nix 等价的窗口管理与快捷键。
# 系统层（NixOS programs.hyprland、会话、输入法 waylandFrontend）由 homelab 仓库的
# nix/workstations/nixos/desktop.nix 负责；这里只做用户层配置与主题。
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.desktop;
  c = import ../../palette.nix;
  mod = "SUPER";
  hex = color: builtins.substring 1 6 color;
in
lib.mkIf (config.dotfiles.desktop.compositor == "hyprland") {
  wayland.windowManager.hyprland = {
    enable = true;
    # 包由系统层 programs.hyprland 提供（同一份），这里不再装第二份。
    package = null;
    portalPackage = null;
    # stateVersion 26.05 起 home-manager 默认生成 hyprland.lua，这里仍用 hyprlang 写法。
    configType = "hyprlang";
    xwayland.enable = true;
    systemd.enable = true;
    # 让 systemd-xdg-autostart-generator 拉起 XDG 自启动项（fcitx5、nm-applet）：
    # i3 由 xsession 包装脚本启动它们，Hyprland 走 hyprland-session.target → xdg-desktop-autostart.target。
    systemd.enableXdgAutostart = true;
    settings = {
      "$mod" = mod;

      # 显示器分辨率与缩放（scale = dpi / 96）。
      monitor = lib.optional (cfg.monitor != null) "${cfg.monitor},preferred,auto,${toString cfg.scale}";

      general = {
        gaps_in = 4;
        gaps_out = 8;
        border_size = 2;
        "col.active_border" = "rgb(${hex c.lavender})";
        "col.inactive_border" = "rgb(${hex c.surface1})";
        layout = "dwindle";
        allow_tearing = false;
      };

      decoration = {
        rounding = 10;
        active_opacity = 1.0;
        inactive_opacity = 1.0;
        shadow = {
          enabled = true;
          range = 12;
          render_power = 3;
          color = "rgba(00000066)";
        };
        blur = {
          enabled = true;
          size = 4;
          passes = 2;
          new_optimizations = true;
        };
      };

      animations = {
        enabled = true;
        bezier = [
          "smoothOut, 0.36, 0, 0.66, -0.56"
          "smoothIn, 0.25, 1, 0.5, 1"
        ];
        animation = [
          "windows, 1, 3, smoothOut"
          "windowsOut, 1, 3, smoothOut"
          "border, 1, 3, smoothOut"
          "fade, 1, 3, smoothIn"
          "workspaces, 1, 3, smoothOut"
        ];
      };

      input = {
        kb_layout = "us";
        follow_mouse = 1;
        sensitivity = 0;
        touchpad = {
          natural_scroll = true;
          tap-to-click = true;
          disable_while_typing = true;
        };
      }
      // lib.optionalAttrs (cfg.xkbOptions != "") { kb_options = cfg.xkbOptions; };

      misc = {
        force_default_wallpaper = 0;
        disable_hyprland_logo = true;
      };

      env = [
        "XCURSOR_SIZE,${toString (24 * cfg.scale)}"
        "XCURSOR_THEME,catppuccin-mocha-lavender-cursors"
        "XDG_SESSION_TYPE,wayland"
        "XDG_CURRENT_DESKTOP,Hyprland"
        "NIXOS_OZONE_WL,1"
      ];

      # 默认快捷键：窗口操作与启动器，与 i3.nix 的键位对齐。
      bind = [
        # 终端、启动器、浏览器、文件管理器、截屏
        "${mod}, Return, exec, alacritty"
        "${mod}, D, exec, rofi -show drun"
        "${mod}, Tab, exec, rofi -show window"
        "${mod}, B, exec, google-chrome-stable"
        "${mod}, E, exec, thunar"
        "${mod} SHIFT, S, exec, hyprshot -m region --clipboard-only"
        "${mod} SHIFT, X, exec, loginctl lock-session"
        "Print, exec, hyprshot -m region --clipboard-only"
        "SHIFT, Print, exec, hyprshot -m output --clipboard-only"
        "${mod} SHIFT, V, exec, cliphist list | rofi -dmenu | cliphist decode | wl-copy"

        # 窗口
        "${mod}, Q, killactive"
        "${mod}, F, fullscreen, 0"
        "${mod}, V, togglefloating"
        "${mod}, Left, movefocus, l"
        "${mod}, Right, movefocus, r"
        "${mod}, Up, movefocus, u"
        "${mod}, Down, movefocus, d"
        "${mod} SHIFT, Left, swapwindow, l"
        "${mod} SHIFT, Right, swapwindow, r"
        "${mod} SHIFT, Up, swapwindow, u"
        "${mod} SHIFT, Down, swapwindow, d"

        # 工作区
        "${mod}, 1, workspace, 1"
        "${mod}, 2, workspace, 2"
        "${mod}, 3, workspace, 3"
        "${mod}, 4, workspace, 4"
        "${mod}, 5, workspace, 5"
        "${mod}, 6, workspace, 6"
        "${mod}, 7, workspace, 7"
        "${mod}, 8, workspace, 8"
        "${mod}, 9, workspace, 9"
        "${mod}, 0, workspace, 10"
        "${mod} SHIFT, 1, movetoworkspace, 1"
        "${mod} SHIFT, 2, movetoworkspace, 2"
        "${mod} SHIFT, 3, movetoworkspace, 3"
        "${mod} SHIFT, 4, movetoworkspace, 4"
        "${mod} SHIFT, 5, movetoworkspace, 5"
        "${mod} SHIFT, 6, movetoworkspace, 6"
        "${mod} SHIFT, 7, movetoworkspace, 7"
        "${mod} SHIFT, 8, movetoworkspace, 8"
        "${mod} SHIFT, 9, movetoworkspace, 9"
        "${mod} SHIFT, 0, movetoworkspace, 10"

        # 电源菜单
        "${mod} SHIFT, E, exec, powermenu"

        # 媒体键
        ", XF86AudioPlay, exec, playerctl play-pause"
        ", XF86AudioNext, exec, playerctl next"
        ", XF86AudioPrev, exec, playerctl previous"

        # 音量、亮度等 OSD（osd.nix 里的 osd 脚本）
        ", XF86AudioRaiseVolume, exec, osd volume up"
        ", XF86AudioLowerVolume, exec, osd volume down"
        ", XF86AudioMute, exec, osd volume mute"
        ", XF86AudioMicMute, exec, osd mic"
        ", XF86RFKill, exec, osd airplane"
        ", XF86WLAN, exec, osd airplane"
      ]
      ++ lib.optional (
        cfg.backlight != null
      ) ", XF86MonBrightnessUp, exec, osd brightness ${cfg.backlight} up"
      ++ lib.optional (
        cfg.backlight != null
      ) ", XF86MonBrightnessDown, exec, osd brightness ${cfg.backlight} down"
      ++ lib.optional (
        cfg.keyboardBacklight != null
      ) ", XF86KbdLightOnOff, exec, osd keyboard ${cfg.keyboardBacklight}"
      ++ lib.optional (
        cfg.keyboardBacklight != null && cfg.keyboardBacklightAdjust
      ) ", XF86KbdBrightnessUp, exec, osd keyboard-adjust ${cfg.keyboardBacklight} up"
      ++ lib.optional (
        cfg.keyboardBacklight != null && cfg.keyboardBacklightAdjust
      ) ", XF86KbdBrightnessDown, exec, osd keyboard-adjust ${cfg.keyboardBacklight} down"
      ++ lib.optional (
        cfg.backlight != null && cfg.monitor != null
      ) ", XF86Display, exec, osd display ${cfg.monitor}"
      ++ lib.optional cfg.powerProfiles "${mod} SHIFT, P, exec, osd profile cycle";

      bindm = [
        "${mod}, mouse:272, movewindow"
        "${mod}, mouse:273, resizewindow"
      ];

      # 浮窗：对话框、设置窗口等（与 i3.nix 的 floating.criteria 对齐）。
      # Hyprland 0.55 起 windowrulev2 已废弃，改用扁平的 windowrule：match 属性带 match: 前缀，
      # 效果名后跟值；只写效果名等于设为 1（true）。
      windowrule = [
        "match:class ^(pavucontrol)$, float"
        "match:class ^([Nn]m-connection-editor)$, float"
        "match:class ^(fcitx5-config-qt)$, float"
        "match:class ^(blueman-manager)$, float"
        "match:title ^(CopyQ)$, float"
        "match:title ^(Flameshot)$, float"
      ];
    };
  };

  # 壁纸由 hyprpaper 管理（Wayland 下 feh 不能用）。
  services.hyprpaper = lib.mkIf (cfg.wallpaper != null) {
    enable = true;
    settings = {
      splash = false;
      wallpaper = [
        {
          monitor = if cfg.monitor != null then cfg.monitor else "";
          path = toString cfg.wallpaper;
        }
      ];
    };
  };

  # 状态栏用 waybar（polybar.nix 只在 i3 下启用）。
  programs.waybar = {
    enable = true;
    systemd.enable = true;
    settings.mainBar = {
      layer = "top";
      position = "top";
      height = 32 * cfg.scale;
      margin-top = 6 * cfg.scale;
      margin-left = 12 * cfg.scale;
      margin-right = 12 * cfg.scale;
      spacing = 6;
      modules-left = [
        "hyprland/workspaces"
        "hyprland/submap"
      ];
      modules-center = [ "hyprland/window" ];
      modules-right = [
        "cpu"
        "memory"
        "pulseaudio"
      ]
      ++ lib.optional (cfg.backlight != null) "backlight"
      ++ lib.optional (cfg.networkInterface != null) "network"
      ++ lib.optional (cfg.battery != null) "battery"
      ++ [
        "clock"
        "tray"
        "custom/power"
      ];
      "hyprland/workspaces" = {
        format = "{name}";
        on-click = "activate";
      };
      "hyprland/window" = {
        max-length = 60;
        separate-outputs = true;
      };
      cpu = {
        interval = 2;
        format = "󰘚 {usage}%";
      };
      memory = {
        interval = 3;
        format = "󰍛 {percentage}%";
      };
      pulseaudio = {
        format = "{icon} {volume}%";
        format-muted = "󰝟 Muted";
        format-icons = {
          default = [
            "󰕿"
            "󰖀"
            "󰕾"
          ];
        };
        on-click = "pavucontrol";
      };
      clock = {
        interval = 1;
        format = "󰃭 {:%a %b %d  %H:%M}";
      };
      tray = {
        spacing = 8;
      };
      "custom/power" = {
        format = "󰐥";
        on-click = "powermenu";
      };
    }
    // lib.optionalAttrs (cfg.backlight != null) {
      backlight = {
        device = cfg.backlight;
        format = "{icon} {percent}%";
        format-icons = [
          "󰃞"
          "󰃟"
          "󰃠"
        ];
      };
    }
    // lib.optionalAttrs (cfg.networkInterface != null) {
      network = {
        interface = cfg.networkInterface;
        interval = 3;
        format-wifi = "󰈀 {essid}";
        format-ethernet = "󰈀 {ifname}";
        format-disconnected = "󰈂 Offline";
        tooltip-format = "{ipaddr}";
      };
    }
    // lib.optionalAttrs (cfg.battery != null) {
      battery = {
        bat = cfg.battery;
        interval = 5;
        states = {
          warning = 30;
          critical = 15;
        };
        format = "{icon} {capacity}%";
        format-charging = "󰂄 {capacity}%";
        format-icons = [
          "󰁺"
          "󰁼"
          "󰁾"
          "󰂀"
          "󰁹"
        ];
      };
    };
    style = ''
      * {
        border: none;
        border-radius: 0;
        font-family: Inter, "Source Han Sans SC", "Symbols Nerd Font", sans-serif;
        font-size: ${toString (cfg.fontSize + 1)}pt;
        min-height: 0;
      }
      window#waybar {
        background: transparent;
      }
      window#waybar > box {
        background: ${c.base};
        border-radius: ${toString (10 * cfg.scale)}px;
        padding: 0 1em;
        margin: 0;
      }
      #workspaces button {
        padding: 0 0.4em;
        color: ${c.overlay1};
      }
      #workspaces button.active {
        color: ${c.lavender};
      }
      #workspaces button.empty {
        color: ${c.overlay0};
      }
      #window {
        color: ${c.subtext0};
      }
      #cpu, #memory, #pulseaudio, #backlight, #network, #battery, #clock, #tray, #custom-power {
        color: ${c.text};
        padding: 0 0.4em;
      }
      #custom-power {
        color: ${c.red};
      }
    '';
  };

  # 通知：Wayland 下 swaync（dunst.nix 的 dunst 只在 i3 下启用）。
  services.swaync = {
    enable = true;
    settings = {
      positionX = "right";
      positionY = "top";
      layer = "overlay";
      control-center-layer = "top";
      layer-shell = true;
      cssPriority = "application";
      control-center-margin-top = 48;
      control-center-margin-right = 16;
      notification-icon-size = 48;
      notification-body-image-height = 100;
      notification-body-image-width = 200;
      timeout = 5;
      timeout-low = 5;
      timeout-critical = 10;
    };
    style = lib.mkForce ''
      * {
        font-family: Inter, "Source Han Sans SC", sans-serif;
        font-size: ${toString cfg.fontSize}pt;
      }
      .notification-row {
        outline: none;
      }
      .notification {
        background: ${c.base};
        border: 2px solid ${c.lavender};
        border-radius: 10px;
        margin: 6px 12px;
        padding: 8px 12px;
        color: ${c.text};
      }
      .close-button {
        color: ${c.text};
      }
      .notification-content {
        background: transparent;
        padding: 6px;
      }
    '';
  };

  # 锁屏：hyprlock 与 hypridle；hyprlock 的 PAM 配置在系统层（NixOS programs.hyprlock）。
  programs.hyprlock = {
    enable = true;
    settings = {
      general = {
        hide_cursor = true;
        ignore_empty_input = true;
      };
      background = [
        {
          path = "screenshot";
          blur_passes = 3;
          blur_size = 8;
        }
      ];
      input-field = [
        {
          size = "${toString (220 * cfg.scale)},${toString (50 * cfg.scale)}";
          outline_color = "rgb(${hex c.lavender})";
          dots_center = true;
          fade_on_empty = false;
          placeholder_text = "Password…";
          fail_text = "Wrong password";
          checking_text = "Verifying";
          font_family = "Inter";
        }
      ];
      label = [
        {
          text = "$TIME";
          font_size = 56 * cfg.scale;
          font_family = "Inter";
          color = c.text;
          position = "0, 80";
          halign = "center";
          valign = "center";
        }
        {
          text = "$LAYOUT";
          font_size = 14 * cfg.scale;
          font_family = "Inter";
          color = c.subtext0;
          position = "0, -40";
          halign = "center";
          valign = "center";
        }
      ];
    };
  };

  services.hypridle = {
    enable = true;
    settings = {
      general = {
        lock_cmd = "pidof hyprlock || hyprlock";
        before_sleep_cmd = "loginctl lock-session";
        after_sleep_cmd = "hyprctl dispatch dpms on";
      };
      listener = [
        {
          timeout = 600;
          on-timeout = "loginctl lock-session";
        }
        {
          timeout = 660;
          on-timeout = "hyprctl dispatch dpms off";
          on-resume = "hyprctl dispatch dpms on";
        }
      ];
    };
  };

  # 身份验证弹窗（挂载磁盘、NetworkManager 修改连接等）。
  services.hyprpolkitagent.enable = true;

  # 剪贴板历史（Wayland 下的 copyq 替代）。
  services.cliphist.enable = true;

  # 截图走 hyprshot（grim + slurp），不需要 flameshot 常驻。
  programs.hyprshot = {
    enable = true;
    saveLocation = "${config.home.homeDirectory}/Pictures/Screenshots";
  };
  home.file."Pictures/Screenshots/.keep".text = "";
}
