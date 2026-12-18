{ lib, ... }:
{
  # 延麒（enki）：MacBook，aarch64-darwin。没有 Linux 桌面那一层。
  imports = [ ../home/darwin ];

  # 与 keiki 相同：bash、atuin、git、tmux 都已交给 home-manager。
  # gpg 仍用机器上现有的 ~/.gnupg：插卡签名一直正常，暂不接管配置文件。
  programs.gpg.enable = lib.mkForce false;

  # 连 keiki（家里的工作 Mac）：herdr 的 --remote / machine add 都走 SSH。
  # 用 Bonjour 名 keiki.local 而不是固定 IP，DHCP 换租约后仍能解析；keiki 的 sshd
  # 同时提供 ed25519 主机密钥，客户端默认就能协商，不需要放宽 HostKeyAlgorithms。
  # 认证用 enki 自己的 ~/.ssh/id_ed25519；公钥在 keiki 的 nix-darwin 配置里声明。
  programs.ssh.matchBlocks."keiki" = {
    hostname = "keiki.local";
    user = "chris";
    identityFile = "~/.ssh/id_ed25519";
  };

  # 每台设备一把自己的签名密钥，不共用 YubiKey 上那把。enki 的私钥只在
  # ~/.gnupg 里（2026-12-18 生成，ed25519，仅签名）；UID 与 keiki 同邮箱，所以
  # signingKey 写完整 UID，gpg 才能唯一定位到这一把。
  dotfiles.git.signingKey = lib.mkForce "Chris Su (enki) <chris@lesscrowds.org>";
  dotfiles.git.publicKeys = [
    ../keys/chris.asc
    ../keys/enki.asc
  ];

  dotfiles.packages = {
    cli.enable = true;
    dev.enable = true;
    cloud.enable = true;
    kubernetes.enable = true;
    ai.enable = true;
    # codeql、consul 这台轻量机不装：前者要从 GitHub 下约 1GB（实测卡住），后者是非自由软件要本机编译。
    # keiki 上这两个由 Homebrew 的 cask 提供，enki 的 cask 列表里没有，也不从 Nix 装。
    exclude = [
      "codeql"
      "consul"
    ];
  };
}
