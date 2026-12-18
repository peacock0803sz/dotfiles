{ pkgs, ... }: {
  imports = [
    ../profile.nix
    ../session.nix

    ../programs/bat.nix
    ../programs/fish.nix
    ../programs/zsh.nix
  ];

  profile.levels = [ "tiny" ];

  home.packages = with pkgs; [
    cachix
    comma
    nix-sweep

    eza
    delta
    dust
    fd
    fzf
    gh
    ghq
    git-credential-oauth
    gitea-cli
    gomi
    gojq
    jq
    # lemonade
    ripgrep
    tea
    trash-cli
    wget

    bun
    deno
    uv
  ];
}
