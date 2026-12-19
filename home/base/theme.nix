{
  catppuccin = {
    # 所有支持 Catppuccin 的程序默认启用配色。
    enable = true;
    flavor = "mocha";
    accent = "lavender";

    # 以下模块在求值时读取主题源文件（import from derivation）。在 Mac 上求值时，这些读取会被派给
    # Linux 构建机，所以关闭，改为按 home/palette.nix 的色板手写配色。
    polybar.enable = false; # home/linux/gui/polybar.nix
    starship.enable = false; # home/linux/gui/terminal.nix
    fzf.enable = false; # home/linux/gui/terminal.nix

    # nixpkgs 已把 gemini-cli 改名为 antigravity-cli，catppuccin 的 v26.05 版本仍引用旧选项名，求值会报改名警告。
    gemini-cli.enable = false;
    # catppuccin 的 hyprland 模块只给 lua 配置格式（写一段 Lua inline 主题），
    # 我们的 Hyprland 用 hyprlang，配色直接写 #RRGGBB。
    hyprland.enable = false;
    # catppuccin 的 hyprlock 模块在 hyprlock.conf 顶部 source 一份它自带的
    # hyprlock.conf，其中 `{ … }` 匿名块与 checking_text 等写法在 hyprlock 0.9.5
    # 里全是非法配置（日志：config option <:monitor> does not exist）。锁屏配色
    # 已在 hyprland.nix 里手写。
    hyprlock.enable = false;
  };
}
