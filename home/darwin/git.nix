# Mac 上 git 的机器相关设置，取自机器上原来的 ~/.gitconfig。
#
# GitHub 与 gist 的凭据助手不在这里写：home-manager 的 gh 模块已经配好，指向 Nix 里 gh 的绝对路径。
#
# socks5 代理（127.0.0.1:6153）是 Surge 提供的，只有 keiki 常开，所以写在 hosts/keiki.nix，
# 不放这一层：enki 上没有监听 6153 的进程，git/gh 一旦走它就全连不上。
{
  programs.git.settings = {
    core.editor = "vim";

    # 其余远端（例如自建的 Gitea）用 ~/.git-credentials，明文存放。
    credential.helper = "store";
  };
}
