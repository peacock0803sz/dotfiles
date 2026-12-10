{ pkgs, config, ... }:
let
  # presetレベル -> dot_config/nvim/ 配下の実ディレクトリ
  configDir = {
    tiny = "tiny";
    small = "small";
    large = "large";
    huge = "huge";
  }.${config.profile.level};
in
{
  home.packages = with pkgs; [
    neovim
    tree-sitter
  ];

  # 入れていないホストでは NixOS の programs.vim.defaultEditor などシステム側の既定に任せる
  home.sessionVariables = {
    EDITOR = "nvim";
    MANPAGER = "nvim -c ASMANPAGER -";
  };

  home.file.".config/nvim".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/dotfiles/dot_config/nvim/${configDir}";
}
