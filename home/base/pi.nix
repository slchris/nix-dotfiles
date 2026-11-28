# pi（earendil-works/pi）的配置。它只有 flake package、没有 home-manager 模块，
# 所以这里直接装包并在外面包一层读 sops key 的 wrapper。
#
# DeepSeek 的 key 与 claude-ds、claude-code 共用 sops 里的 deepseek-api-key：声明了该 secret
# 的主机启动时读文件、以 DEEPSEEK_API_KEY 注入（pi 的 provider 凭据链认这个变量，见上游
# docs/providers.md），key 不落盘也不进 store。没声明 secret 的主机装原始包，自己在 pi 里 /login。
{
  config,
  lib,
  piPkg,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.packages;
  # 与 claude-code.nix、pi.nix 是同一把 key。
  apiKeySecret = config.sops.secrets."deepseek-api-key" or null;
  keyFiles = lib.optional (apiKeySecret != null) apiKeySecret.path ++ [
    "/run/secrets/deepseek-api-key"
  ];
  piCli = pkgs.writeShellScriptBin "pi" ''
    if [ -z "''${DEEPSEEK_API_KEY:-}" ]; then
      for f in ${lib.concatStringsSep " " (map lib.escapeShellArg keyFiles)}; do
        if [ -r "$f" ]; then
          DEEPSEEK_API_KEY="$(cat "$f")"
          export DEEPSEEK_API_KEY
          break
        fi
      done
    fi
    exec ${piPkg}/bin/pi "$@"
  '';
in
{
  config = lib.mkIf cfg.ai.enable {
    home.packages = [ piCli ];
  };
}
