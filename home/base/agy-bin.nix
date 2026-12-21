# Antigravity CLI（agy）的官方预编译二进制。
#
# 为什么不直接用 nixpkgs 的 antigravity-cli：稳定版和 unstable 都还是 1.5.29，上游已经 1.6.2；
# 官方安装脚本也是直接下这份 tar.gz（每个平台一个 300MB 左右的 Go 二进制），所以这里只重新打包。
# 二进制会自动更新自己（运行期间后台拉新版本替换自己），在只读的 Nix store 里既更不了、也不该更，
# 用 makeWrapper 设 AGY_CLI_DISABLE_AUTO_UPDATE=1 关掉；要升级就改这里的 version 与 hash。
#
# 版本与哈希来源：
#   curl -sS https://storage.googleapis.com/antigravity-public/antigravity-cli/latest
#   curl -sS https://storage.googleapis.com/antigravity-public/antigravity-cli/<version>/manifest.json
# manifest 里是十六进制 sha512，转 SRI：
#   nix hash convert --hash-algo sha512 --to sri <hex>
{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
}:
let
  version = "1.6.2";
  sources = {
    aarch64-darwin = {
      url = "https://storage.googleapis.com/antigravity-public/antigravity-cli/1.6.2-5778170989903872/darwin-arm/cli_mac_arm64.tar.gz";
      hash = "sha512-3tjehf9VRHfjjR2HhsRjed/oFMXq6XgaVM77Su5YleN+NfLLuHv5heYq/WyI9bYmGeUf9MkYBTFo74LWmQzy/w==";
    };
    x86_64-darwin = {
      url = "https://storage.googleapis.com/antigravity-public/antigravity-cli/1.6.2-5778170989903872/darwin-x64/cli_mac_x64.tar.gz";
      hash = "sha512-UE68V1U/RCXEKUv/4IcB/vRuhBxV6BBCEO1Pr5h/46yme/6/wzReK+X8pMevRJMoTB5PTmLBVd8Q0Mv2ziDBNg==";
    };
    x86_64-linux = {
      url = "https://storage.googleapis.com/antigravity-public/antigravity-cli/1.6.2-5778170989903872/linux-x64/cli_linux_x64.tar.gz";
      hash = "sha512-Yzxo1ZkePdD/1buTilJTl5nIXHCKsW9jq3TY2mWY8ZBAJL79SSpW6Ixe/0LfNt8b22otgLSI5qKgfW6htpkGYw==";
    };
    aarch64-linux = {
      url = "https://storage.googleapis.com/antigravity-public/antigravity-cli/1.6.2-5778170989903872/linux-arm/cli_linux_arm64.tar.gz";
      hash = "sha512-ZZ8ozIGIcxOgfbgv3jftWK31iXY1dUptSDtkbNpBxGVx6mw4fB0zTf2f+VTn4pFWDOAzdVPis5eGlyw6tGoc5A==";
    };
  };
  source =
    sources.${stdenvNoCC.hostPlatform.system}
      or (throw "antigravity-cli-bin: 没有 ${stdenvNoCC.hostPlatform.system} 的预编译包");
in
stdenvNoCC.mkDerivation {
  # 与 nixpkgs 同名，dotfiles.packages.exclude 里写 "antigravity-cli" 照样生效。
  pname = "antigravity-cli";
  inherit version;

  src = fetchurl { inherit (source) url hash; };

  # 压缩包顶层就是 antigravity 这一个文件。
  sourceRoot = ".";

  nativeBuildInputs = [
    makeWrapper
  ]
  ++ lib.optionals stdenvNoCC.hostPlatform.isElf [ autoPatchelfHook ];

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/libexec $out/bin
    install -m755 antigravity $out/libexec/agy
    makeWrapper $out/libexec/agy $out/bin/agy \
      --set AGY_CLI_DISABLE_AUTO_UPDATE 1
    runHook postInstall
  '';

  meta = {
    description = "Antigravity CLI (agy), as the official prebuilt binary";
    homepage = "https://antigravity.google";
    changelog = "https://antigravity.google/changelog";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = builtins.attrNames sources;
    mainProgram = "agy";
  };
}
