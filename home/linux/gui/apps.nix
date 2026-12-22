{
  config,
  lib,
  pkgs,
  nurPkgs,
  ...
}:
let
  cfg = config.dotfiles.packages;
  # 与 home/base/packages.nix 使用同一份 exclude：按 lib.getName 剔除个别包，
  # 这样轻量机器（sairin）可以在不开 gui 组之外，也能从重应用清单里单独去掉某个。
  keep = lib.filter (p: !(lib.elem (lib.getName p) cfg.exclude));
  # 音频播放器：开了 gui 组用 Strawberry，否则交给轻量块里的 mpv。
  audioPlayer =
    if cfg.gui.enable then "org.strawberrymusicplayer.strawberry.desktop" else "mpv.desktop";
in
{
  options.dotfiles.packages.gui.enable = lib.mkEnableOption "图形界面的应用程序（办公、数据库、API 调试、本地大模型等）";

  config = lib.mkMerge [
    (lib.mkIf cfg.gui.enable {
      home.packages = keep (
        with pkgs;
        [
          android-tools
          calibre
          evince
          keepassxc
          libreoffice
          telegram-desktop
          nurPkgs.claude-desktop
          dbeaver-bin
          freerdp
          lmstudio
          obsidian
          postman
          strawberry
        ]
      );
      programs.obs-studio.enable = true;
      programs.thunderbird = {
        enable = true;
        profiles.default.isDefault = true;
      };
    })
    {
      home.packages = with pkgs; [
        feh
        libnotify
        maim
        mpv
        p7zip
        pavucontrol
        playerctl
        xclip
      ];

      programs.bat.enable = true;
      programs.btop.enable = true;
      # btop 退出时会把界面设置写回配置文件，Chrome 设为默认浏览器时会改写 mimeapps.list。
      # 这些文件由 home-manager 管理，每次部署都覆盖回配置里的版本。
      xdg.configFile."btop/btop.conf".force = true;
      xdg.configFile."mimeapps.list".force = true;
      xdg.dataFile."applications/mimeapps.list".force = true;
      programs.fzf = {
        enable = true;
        # Ctrl-R 归 atuin（见 home/base/packages.nix）。
        historyWidget.command = "";
      };
      programs.zathura.enable = true;

      # 剪贴板历史：i3 下用 copyq，Hyprland 下用 cliphist（在 hyprland.nix 里启用）。
      # Mod+Shift+v 打开；源程序关闭后复制的内容和截图仍然可以粘贴。
      services.copyq.enable = lib.mkIf (config.dotfiles.desktop.compositor == "i3") true;
      xsession.windowManager.i3.config.keybindings =
        lib.mkIf (config.dotfiles.desktop.compositor == "i3")
          (
            lib.mkOptionDefault {
              "Mod4+Shift+v" = "exec --no-startup-id ${config.services.copyq.package}/bin/copyq toggle";
            }
          );
      xsession.windowManager.i3.config.floating.criteria =
        lib.mkIf (config.dotfiles.desktop.compositor == "i3")
          [
            { class = "copyq"; }
          ];

      # 身份验证弹窗（挂载磁盘、NetworkManager 修改连接等）：i3 用 polkit-gnome，Hyprland 用 hyprpolkitagent。
      services.polkit-gnome.enable = lib.mkIf (config.dotfiles.desktop.compositor == "i3") true;
      # U 盘插入后自动挂载，并在托盘显示。
      services.udiskie = {
        enable = true;
        tray = "auto";
      };

      xdg.userDirs = {
        enable = true;
        createDirectories = true;
      };
      xdg.mimeApps = {
        enable = true;
        defaultApplications = {
          "text/html" = "google-chrome.desktop";
          "x-scheme-handler/http" = "google-chrome.desktop";
          "x-scheme-handler/https" = "google-chrome.desktop";
          # PDF 用 zathura（轻量块里一定装了）；只有开了 gui 组时才用 Evince。
          "application/pdf" =
            if cfg.gui.enable then "org.gnome.Evince.desktop" else "org.pwmt.zathura.desktop";
          # 音频默认 Strawberry（gui 组）；没开就交给 mpv。
          "audio/flac" = audioPlayer;
          "audio/mpeg" = audioPlayer;
          "audio/ogg" = audioPlayer;
          "image/png" = "feh.desktop";
          "image/jpeg" = "feh.desktop";
          "video/mp4" = "mpv.desktop";
          "inode/directory" = "thunar.desktop";
        };
      };
    }
  ];
}
