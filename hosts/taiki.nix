{ pkgs, lib, ... }:
{
  # 泰麒（taiki）：家里的工作站，24 英寸 1080p 显示器（约 92 DPI），GTX 1080。
  # 这里只放与机器有关的设置，个人身份在 users/ 下，使用方把两者一起引用。
  imports = [ ../home/linux/gui ];

  # 每台设备一把自己的签名密钥，不共用 YubiKey 上那把。taiki 的私钥只在
  # ~/.gnupg 里（2026-12-18 生成，ed25519，仅签名）；UID 与 keiki 同邮箱，所以
  # signingKey 写完整 UID，gpg 才能唯一定位到这一把。
  dotfiles.git.signingKey = lib.mkForce "Chris Su (taiki) <chris@lesscrowds.org>";
  dotfiles.git.publicKeys = [
    ../keys/chris.asc
    ../keys/taiki.asc
  ];

  dotfiles.desktop = {
    dpi = 96;
    fontSize = 11;
    # 1080p 像素密度低，轻度微调让字形边缘更清晰。
    hinting = "slight";
    monitor = "DP-0";
    networkInterface = "enp4s0";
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
