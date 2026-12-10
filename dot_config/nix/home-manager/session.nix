# ログインシェルの zsh と fish の両方に流す PATH と環境変数。
# HM が ~/.zshenv と fish の config.fish から読ませるので、`ssh host cmd` やログインシェルから環境を取るアプリでも効く。
# secrets.fish の秘密情報は対話 fish 専用のままにするので、ここには置かない
{ config, lib, pkgs, ... }:
let
  # darwin の構成は aarch64 だけなので Apple Silicon の場所に固定する
  brew = "/opt/homebrew";
in
{
  config = lib.mkMerge [
    {
      home.sessionPath = [
        "$HOME/.local/bin"
        "$HOME/dotfiles/bin"
        "$HOME/.cargo/bin"
        "$HOME/ghq/bin"
      ];
      home.sessionVariables = {
        LANG = "en_US.UTF-8";
        XDG_CONFIG_HOME = config.xdg.configHome;
        NOTIZEN_ROOT = "${config.home.homeDirectory}/notizen/";
      };
    }

    # `brew shellenv` の代わり。sessionPath は PATH の前に足されるので、今と同じく nix より brew が優先される
    (lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
      home.sessionPath = [
        "${brew}/bin"
        "${brew}/sbin"
        # adroit CLI はアプリのバンドルに入っている
        "/Applications/Adroit.app/Contents/MacOS"
      ];
      home.sessionSearchVariables.INFOPATH = [ "${brew}/share/info" ];
      home.sessionVariables = {
        HOMEBREW_PREFIX = brew;
        HOMEBREW_CELLAR = "${brew}/Cellar";
        HOMEBREW_REPOSITORY = brew;
        HOMEBREW_NO_AUTO_UPDATE = "1";
        PIP_REQUIRE_VIRTUALENV = "1";
      };
    })
  ];
}
