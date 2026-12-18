{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.desktop;
  c = import ../../palette.nix;
  size = toString cfg.fontSize;
  px = n: n * cfg.scale;
in
lib.mkIf (config.dotfiles.desktop.compositor == "i3") {
  # 不让 systemd 在会话启动时自启 polybar（tray.target 会早于 i3）：它的 i3/xwindow
  # 模块只在启动时探测一次，早于 i3 会失败并被永久禁用。改由 i3 启动/重载时拉起，
  # 见 i3.nix 的 startup 命令。
  systemd.user.services.polybar.Install.WantedBy = lib.mkForce [ ];

  services.polybar = {
    enable = true;
    package = pkgs.polybar.override {
      i3Support = true;
      pulseSupport = true;
    };
    script = "polybar main &";
    settings = {
      "bar/main" = {
        width = "100%";
        height = px 32;
        radius = px 10;
        inherit (cfg) dpi;
        # 悬浮样式：四周留出与 i3 间距一致的透明边框，由 picom 合成透明。
        border-top-size = px 6;
        border-left-size = px 12;
        border-right-size = px 12;
        border-color = "#00000000";
        background = c.base;
        foreground = c.text;
        line-size = px 3;
        padding-left = 1;
        padding-right = 2;
        module-margin = 1;
        separator = "·";
        separator-foreground = c.surface2;
        font-0 = "Inter:size=${size};3";
        font-1 = "Source Han Sans SC:size=${size};3";
        font-2 = "Symbols Nerd Font Mono:size=${toString (cfg.fontSize + 2)};3";
        modules-left = "i3";
        modules-center = "xwindow";
        modules-right = lib.concatStringsSep " " (
          [
            "cpu"
            "memory"
            "pulseaudio"
          ]
          ++ lib.optional (cfg.backlight != null) "backlight"
          ++ lib.optional (cfg.networkInterface != null) "network"
          ++ lib.optional (cfg.battery != null) "battery"
          ++ [
            "date"
            "tray"
            "power"
          ]
        );
        cursor-click = "pointer";
        enable-ipc = true;
        wm-restack = "i3";
      }
      // lib.optionalAttrs (cfg.monitor != null) { inherit (cfg) monitor; };

      "module/i3" = {
        type = "internal/i3";
        pin-workspaces = true;
        index-sort = true;
        enable-scroll = false;
        label-focused = "%index%";
        label-focused-foreground = c.lavender;
        label-focused-background = c.surface0;
        label-focused-underline = c.lavender;
        label-focused-padding = 2;
        label-unfocused = "%index%";
        label-unfocused-foreground = c.overlay1;
        label-unfocused-padding = 2;
        label-visible = "%index%";
        label-visible-foreground = c.subtext0;
        label-visible-padding = 2;
        label-urgent = "%index%";
        label-urgent-foreground = c.base;
        label-urgent-background = c.red;
        label-urgent-padding = 2;
        label-mode = "%mode%";
        label-mode-foreground = c.base;
        label-mode-background = c.peach;
        label-mode-padding = 2;
      };

      "module/xwindow" = {
        type = "internal/xwindow";
        label = "%title:0:60:…%";
        label-foreground = c.subtext0;
      };

      "module/cpu" = {
        type = "internal/cpu";
        interval = 2;
        format-prefix = "󰘚 ";
        format-prefix-foreground = c.sapphire;
        label = "%percentage:2%%";
      };

      "module/memory" = {
        type = "internal/memory";
        interval = 3;
        format-prefix = "󰍛 ";
        format-prefix-foreground = c.green;
        label = "%percentage_used:2%%";
      };

      "module/pulseaudio" = {
        type = "internal/pulseaudio";
        format-volume = "<ramp-volume> <label-volume>";
        ramp-volume-0 = "󰕿";
        ramp-volume-1 = "󰖀";
        ramp-volume-2 = "󰕾";
        ramp-volume-foreground = c.peach;
        label-muted = "󰝟 Muted";
        label-muted-foreground = c.overlay0;
        click-right = "pavucontrol";
      };

      "module/network" = lib.mkIf (cfg.networkInterface != null) {
        type = "internal/network";
        interface = cfg.networkInterface;
        interval = 3;
        label-connected = "󰈀 %downspeed:8%";
        label-connected-foreground = c.teal;
        label-disconnected = "󰈂 Offline";
        label-disconnected-foreground = c.red;
      };

      "module/backlight" = lib.mkIf (cfg.backlight != null) {
        type = "internal/backlight";
        card = cfg.backlight;
        enable-scroll = true;
        format = "<ramp> <label>";
        ramp-0 = "󰃞";
        ramp-1 = "󰃟";
        ramp-2 = "󰃠";
        ramp-foreground = c.yellow;
        label = "%percentage%%";
      };

      # internal/battery 只用 charge_now/charge_full 自己算百分比，完全不读内核的
      # capacity。这台 MacBook 的 bq20z451 电量计的 charge_full（1836mAh）与
      # 电量计自己报的 state-of-charge 对不上，于是 bar 显示 53%、系统其它地方
      # （upower、/sys/.../capacity）显示 18%。改成直接读 capacity，和系统一致。
      "module/battery" = lib.mkIf (cfg.battery != null) {
        type = "custom/script";
        interval = 5;
        format = "<label>";
        label = "%output%";
        exec = "${
          pkgs.writeShellApplication {
            name = "polybar-battery";
            runtimeInputs = [ pkgs.coreutils ];
            text = ''
              bat=/sys/class/power_supply/${cfg.battery}
              [ -r "$bat/capacity" ] || exit 0
              cap=$(cat "$bat/capacity") || exit 0
              status=$(cat "$bat/status" 2>/dev/null)

              case "$status" in
                Charging|Full)
                  if [ "$cap" -ge 99 ]; then
                    printf '%%{F${c.green}}󰁹 %s%%%%{F-}' "$cap"
                  else
                    printf '%%{F${c.green}}󰂄 %s%%%%{F-}' "$cap"
                  fi
                  ;;
                *)
                  if [ "$cap" -le 20 ]; then
                    icon=󰁺; color=${c.red}
                  elif [ "$cap" -le 40 ]; then
                    icon=󰁼; color=${c.peach}
                  elif [ "$cap" -le 60 ]; then
                    icon=󰁾; color=${c.green}
                  elif [ "$cap" -le 80 ]; then
                    icon=󰂀; color=${c.green}
                  else
                    icon=󰁹; color=${c.green}
                  fi
                  printf '%%{F%s}%s %s%%%%{F-}' "$color" "$icon" "$cap"
                  ;;
              esac
            '';
          }
        }/bin/polybar-battery";
      };

      "module/date" = {
        type = "internal/date";
        interval = 1;
        date = "%a %b %d";
        time = "%H:%M";
        format-prefix = "󰃭 ";
        format-prefix-foreground = c.lavender;
        label = "%date%  %time%";
      };

      "module/tray" = {
        type = "internal/tray";
        tray-spacing = 8;
        # 百分比 tray-size 在 DPI 缩放下有上游布局问题（polybar#3044，tray 图标变化后
        # 可能错位直到 polybar 重启）；用等价的物理像素值（70% × 32pt 高）。
        tray-size = "${toString (22 * cfg.scale)}px";
      };
    };
  };
}
