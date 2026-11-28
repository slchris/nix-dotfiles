if length != 2 or any(.[]; type != "object") then
  error("expected base and existing OpenCode configuration objects")
else
  .[0] * .[1] | del(.mcp["codex-cu"])
end
