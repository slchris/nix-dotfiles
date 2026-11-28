{ pkgs }:
let
  base = {
    "$schema" = "https://opencode.ai/config.json";
    permission.bash."*" = "allow";
    mcp.browser = {
      type = "local";
      command = [ "browser-default" ];
      enabled = true;
    };
  };
  existing = {
    model = "local/current-model";
    provider.local.options.baseURL = "http://localhost:1234/v1";
    permission.bash."*" = "ask";
    mcp = {
      codex-cu = {
        type = "local";
        command = [ "obsolete-proxy" ];
        enabled = true;
      };
      browser.command = [ "user-browser" ];
      extra = {
        type = "remote";
        url = "https://example.com/mcp";
      };
    };
  };
  expected = {
    inherit (base) "$schema";
    inherit (existing) model provider permission;
    mcp = {
      browser = {
        type = "local";
        command = [ "user-browser" ];
        enabled = true;
      };
      inherit (existing.mcp) extra;
    };
  };
  json = name: value: pkgs.writeText name (builtins.toJSON value);
in
pkgs.runCommand "opencode-config-merge-test" { nativeBuildInputs = [ pkgs.jq ]; } ''
  merge=${./opencode-config-merge.jq}
  base=${json "opencode-base.json" base}
  jq -S -s -f "$merge" "$base" ${json "opencode-existing.json" existing} > actual.json
  jq -S . ${json "opencode-expected.json" expected} > expected.json
  cmp actual.json expected.json

  jq -S -s -f "$merge" "$base" actual.json > repeated.json
  cmp actual.json repeated.json

  jq -S -s -f "$merge" "$base" ${json "opencode-empty.json" { }} > fresh.json
  jq -S . "$base" > base.json
  cmp fresh.json base.json

  if jq -s -f "$merge" "$base" ${json "opencode-invalid.json" [ ]} > /dev/null 2>&1; then
    echo "non-object configuration was accepted" >&2
    exit 1
  fi
  touch "$out"
''
