{ pkgs, lib, ... }:
{
  # 采麟（sairin）：12 英寸 MacBook（2015，MacBook8,1），2304x1440 IPS（约 226 PPI）。
  imports = [ ../home/linux/gui ];

  # 这台机器还没有 nix-secrets / GitHub 凭据，pass 库克隆会失败并让 HM 激活超时；
  # 配好凭据后删掉这一行，并删除 /home/chris/.password-store 让它重新克隆。
  dotfiles.pass.enable = lib.mkForce false;

  # 每台设备一把自己的签名密钥，不共用 YubiKey 上那把。sairin 的私钥只在
  # ~/.gnupg 里（2026-12-18 生成，ed25519，仅签名）；UID 与 keiki 同邮箱，所以
  # signingKey 写完整 UID，gpg 才能唯一定位到这一把。
  dotfiles.git.signingKey = lib.mkForce "Chris Su (sairin) <chris@lesscrowds.org>";
  dotfiles.git.publicKeys = [
    ../keys/chris.asc
    ../keys/sairin.asc
  ];

  dotfiles.desktop = {
    # Hyprland（Wayland）桌面。系统层的 workstation.desktop.compositor 也要设成同一个值。
    compositor = "hyprland";
    # macOS 习惯：Ctrl 与 Caps Lock 交换（Hyprland 的 input:kb_options）。
    xkbOptions = "ctrl:swapcaps";
    # 2304x1440 按 2 倍缩放，逻辑分辨率 1152x720；偏小的话可以改成 144（1.5 倍，1536x960）。
    dpi = 192;
    fontSize = 11;
    # 像素密度高，不做微调；IPS 是 RGB 条纹，开次像素渲染。
    hinting = "none";
    subpixel = "rgb";
    monitor = "eDP-1";
    networkInterface = "wlp1s0";
    battery = "BAT0";
    # 这台机器没有 intel_backlight（背光由 ACPI video 接管），acpi_video0 可用；
    # 想换更细的 intel_backlight 可以加内核参数 acpi_backlight=native。
    backlight = "acpi_video0";
    # applespi 的键盘背光 LED；F5/F6 只上报事件，需要下面 software 调节。
    keyboardBacklight = "spi::kbd_backlight";
    keyboardBacklightAdjust = true;
    # 系统层（homelab 的 nixos/macbook.nix）启用了 power-profiles-daemon。
    powerProfiles = true;
    wallpaper = "${pkgs.nixos-artwork.wallpapers.catppuccin-mocha.gnomeFilePath}";
  };

  dotfiles.packages = {
    # 2015 款 Core M + 8GB、无风扇、蓝牙无固件、内放无声的 12 寸本子，只当 SSH
    # 终端与编辑器用。开命令行工具、AI agent（opencode + DeepSeek key 由 wrapper 注入）、
    # Kubernetes 与云工具（kubectl/k9s/helm/argocd… 以及 kubeconfig 里 exec 用的 aws/gcloud）。
    # dev/gui 仍关着（codeql、qemu、gradle、libreoffice 等太重），桌面只留 apps.nix
    # 里无条件那部分（feh/mpv/pavucontrol/copyq/zathura 等轻量件）。
    cli.enable = true;
    ai.enable = true;
    cloud.enable = true;
    kubernetes.enable = true;
  };
}
