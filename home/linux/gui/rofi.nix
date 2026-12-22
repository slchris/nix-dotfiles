{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.desktop;
  # nixpkgs 已移除无人维护的 rofi-pass，用 rofi -dmenu + pass -c 替代。
  passDir = config.programs.password-store.settings.PASSWORD_STORE_DIR;
  passMenu = pkgs.writeShellScript "rofi-pass-menu" ''
    shopt -s nullglob globstar
    cd ${lib.escapeShellArg passDir} || exit 1
    files=( **/*.gpg )
    [ "''${#files[@]}" -gt 0 ] || exit 0
    entry="$(printf '%s\n' "''${files[@]%.gpg}" | ${config.programs.rofi.finalPackage}/bin/rofi -dmenu -i -p pass)"
    [ -n "$entry" ] && exec ${config.programs.password-store.package}/bin/pass show -c "$entry"
  '';
in
{
  # i3 下 Mod+p 搜索 pass 条目并复制口令到剪贴板。
  xsession.windowManager.i3.config.keybindings = lib.mkIf (
    config.dotfiles.pass.enable && cfg.compositor == "i3"
  ) (lib.mkOptionDefault { "Mod4+p" = "exec --no-startup-id ${passMenu}"; });

  programs.rofi = {
    enable = true;
    plugins = [ pkgs.rofi-calc ];
    settings = {
      font = "Inter ${toString (cfg.fontSize + 1)}";
      terminal = "alacritty";
      modi = "drun,run,window,calc";
      dpi = cfg.dpi;
      show-icons = true;
      icon-theme = "Papirus-Dark";
      drun-display-format = "{name}";
      display-drun = "Apps";
      display-run = "Run";
      display-window = "Windows";
      display-calc = "Calc";
    };
  };
}
