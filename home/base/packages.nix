{
  config,
  lib,
  nurPkgs,
  opencodePkg,
  pkgs,
  ...
}:
let
  cfg = config.dotfiles.packages;
  # 分组里按名字剔除个别包，用于某台机器上该软件已由别处提供的情况。
  keep = lib.filter (p: !(lib.elem (lib.getName p) cfg.exclude));

  # opencode 内置了 deepseek provider：只要 DEEPSEEK_API_KEY 在环境里，模型列表就有
  # deepseek/deepseek-flash 等，不用在 opencode.jsonc 里写 provider。声明了 sops
  # deepseek-api-key 的主机（enki）用这层 wrapper 启动时把 key 读进环境；没有 key 的
  # 主机（或 keiki 这种由 magpie 提供 provider 的）不受影响，照常 exec 原二进制。
  # key 与 claude-ds、omp、dsh 是同一把。
  apiKeySecret = config.sops.secrets."deepseek-api-key" or null;
  keyFiles = lib.optional (apiKeySecret != null) apiKeySecret.path ++ [
    "/run/secrets/deepseek-api-key"
  ];
  opencodeCli = pkgs.writeShellScriptBin "opencode" ''
    if [ -z "''${DEEPSEEK_API_KEY:-}" ]; then
      for f in ${lib.concatStringsSep " " (map lib.escapeShellArg keyFiles)}; do
        if [ -r "$f" ]; then
          DEEPSEEK_API_KEY="$(cat "$f")"
          export DEEPSEEK_API_KEY
          break
        fi
      done
    fi
    exec ${opencodePkg}/bin/opencode "$@"
  '';
in
{
  # 软件按用途分组，每台机器在 hosts/<主机>.nix 里按需开启。清单对照 Mac 上 Homebrew 安装的软件整理。
  options.dotfiles.packages = {
    cli.enable = lib.mkEnableOption "常用命令行工具";
    dev.enable = lib.mkEnableOption "开发工具";
    cloud.enable = lib.mkEnableOption "云平台与基础设施工具";
    kubernetes.enable = lib.mkEnableOption "Kubernetes 与容器工具";
    ai.enable = lib.mkEnableOption "AI 编程工具（Claude Code、opencode）";
    exclude = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "codeql" ];
      description = ''
        从上面各分组里剔除的包名（lib.getName 的结果）。
        用于这台机器上该软件已由别处提供，例如 Mac 上由 Homebrew 的 cask 安装。
      '';
    };
  };

  config = lib.mkMerge [
    (lib.mkIf cfg.cli.enable {
      home.packages = keep (
        with pkgs;
        [
          age
          aria2
          cloc
          cowsay
          exiftool
          imagemagick
          inetutils # telnet
          nmap
          ntfy-sh
          rclone
          restic
          smartmontools
          trzsz-ssh
          usage
          viddy
          watchman
          whois
          yq-go
          yubikey-manager
          yubikey-personalization
        ]
      );
      # 同步到 homelab 的 atuin 服务端，与 Mac 上的设置一致。新机器要登录一次，见 README。
      programs.atuin = {
        enable = true;
        # 官方预编译二进制（./atuin-bin.nix）：稳定版太旧会撞数据库迁移，而 unstable 的
        # atuin 在 darwin 上没有缓存、每次都要本地编 Rust。二进制两全，不编译。
        package = pkgs.callPackage ./atuin-bin.nix { };
        settings = {
          sync_address = "https://atuin.infra.plz.ac";
          auto_sync = true;
          sync_frequency = "5m";
          enter_accept = true;
          sync.records = true;
        };
      };
      programs.gh = {
        enable = true;
        settings = {
          # 与 Mac 一致走 HTTPS，由 gh 的 token 认证，不依赖插卡。
          git_protocol = "https";
          # Mac 上原来手写的别名，接管配置文件时补回来。
          aliases.co = "pr checkout";
        };
      };
    })

    (lib.mkIf cfg.dev.enable {
      home.packages = keep (
        with pkgs;
        [
          act
          bun
          cmake
          codeql
          dnsperf
          nurPkgs.everystate
          git-filter-repo
          git-lfs
          gitleaks
          golangci-lint
          gradle
          grpcurl
          hugo
          k6
          mise
          nasm
          ninja
          osv-scanner
          # 只装 pkg-config：它和 pkgconf 都提供 share/aclocal/pkg.m4，一起装会在 profile 里冲突。
          pkg-config
          pre-commit
          # promtool 在 prometheus 的 cli 输出里，主包只有服务端。
          prometheus.cli
          protobuf
          qemu
          semgrep
          shellcheck
          sqlc
          # nixos-unstable 的 stripe-cli 与 terragrunt 都额外打出了内部 bin/cmd，只链主程序与补全。
          (runCommand "stripe-cli" { pname = "stripe-cli"; } ''
            mkdir -p $out/bin
            ln -s ${stripe-cli}/bin/stripe $out/bin/stripe
            ln -s ${stripe-cli}/share $out/share
          '')
          uv
          wrk
          xorriso
        ]
      );
    })

    (lib.mkIf cfg.cloud.enable {
      home.packages = keep (
        with pkgs;
        [
          aliyun-cli
          ansible
          awscli2
          cloudflared
          consul
          google-cloud-sdk
          pulumi-bin
          s3cmd
          supabase-cli
          (runCommand "terragrunt" { pname = "terragrunt"; } ''
            mkdir -p $out/bin
            ln -s ${terragrunt}/bin/terragrunt $out/bin/terragrunt
          '')
          tfsec
        ]
      );
    })

    (lib.mkIf cfg.kubernetes.enable {
      home.packages = keep (
        with pkgs;
        [
          argo-workflows
          argocd
          cosign
          dive
          egctl
          fluxcd
          helmfile
          istioctl
          kompose
          kubecm
          kubectl
          # kubelogin 是 Azure 的，kubelogin-oidc 提供 kubectl-oidc_login，两个都装。
          kubelogin
          kubelogin-oidc
          kubernetes-helm
          kubeseal
          kustomize
          skaffold
          skopeo
          stern
          talosctl
          # 官方预编译二进制（./tkn-bin.nix）：稳定版 0.45.0 缺安全修复，顺带提供 kubectl-tkn 插件。
          (callPackage ./tkn-bin.nix { })
          trivy
          velero
        ]
      );
      programs.k9s.enable = true;
    })

    (lib.mkIf cfg.ai.enable {
      home.packages = keep ([
        pkgs.claude-code
        # opencode 从固定的提交取，见 flake.nix 里 nixpkgs-opencode 的说明。
        # 用 wrapper 启动时注入 DEEPSEEK_API_KEY，模型列表才会出现 deepseek/*。
        opencodeCli
        # Antigravity CLI（agy）：nixpkgs 的版本落后上游，取官方预编译二进制并关掉自更新，
        # 见 ./agy-bin.nix。
        (pkgs.callPackage ./agy-bin.nix { })
      ]);
    })
  ];
}
