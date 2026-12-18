{ pkgs, lib, ... }:
{
  # 塙麟（hanrin）：ThinkPad X1 Carbon Gen 12，14 英寸 2880x1800 OLED（约 243 PPI）。
  imports = [ ../home/linux/gui ];

  # 每台设备一把自己的签名密钥，不共用 YubiKey 上那把。hanrin 的私钥只在
  # ~/.gnupg 里（2026-12-18 生成，ed25519，仅签名）；UID 与 keiki 同邮箱，所以
  # signingKey 写完整 UID，gpg 才能唯一定位到这一把。
  dotfiles.git.signingKey = lib.mkForce "Chris Su (hanrin) <chris@lesscrowds.org>";
  dotfiles.git.publicKeys = [
    ../keys/chris.asc
    ../keys/hanrin.asc
  ];

  dotfiles.desktop = {
    # 按 2 倍缩放，逻辑分辨率相当于 1440x900。
    dpi = 192;
    fontSize = 11;
    # 像素密度高，不需要微调；OLED 子像素不是 RGB 条纹，用灰度抗锯齿。
    hinting = "none";
    subpixel = "none";
    monitor = "eDP-1";
    networkInterface = "wlp0s20f3";
    battery = "BAT0";
    backlight = "intel_backlight";
    keyboardBacklight = "tpacpi::kbd_backlight";
    # 系统层（homelab 的 laptop.nix）启用了 power-profiles-daemon。
    powerProfiles = true;
    wallpaper = "${pkgs.nixos-artwork.wallpapers.catppuccin-mocha.gnomeFilePath}";
  };

  dotfiles.packages = {
    cli.enable = true;
    dev.enable = true;
    cloud.enable = true;
    kubernetes.enable = true;
    ai.enable = true;
    gui.enable = true;
  };
}
