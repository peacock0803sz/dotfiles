# Adroit のリモート作業マシン (Linux) 用。`adroit pair` で Mac の Adroit.app と pair して使う。
# 上流の `adroit service enable` は書いた時点のパスでユニットをホームに直接書き込み、
# home-manager の管理外になるため、同じ内容のユニット (crates/adroit/src/service.rs の systemd()) を宣言する。
# ユニット名も上流と揃えてあるので、`adroit service enable` / `disable` は使わないこと。
# ログイン無しで動かすための linger と Cachix は NixOS 側の nixos/adroit-remote.nix で設定する
{ pkgs, lib, config, inputs, ... }:
let
  adroit = inputs.adroit.packages.${pkgs.stdenv.hostPlatform.system}.default;
  home = config.home.homeDirectory;
in
{
  # `adroit pair` などを手で叩くので PATH にも入れる
  home.packages = [ adroit ];

  systemd.user.services.adroit = {
    Unit.Description = "Adroit: this machine's sessions";
    Service = {
      # 上流は --state に解決済みのパスを渡すが、渡すと 0.11 以前の状態フォルダを
      # adroit-cui へ退避する移行処理が serve 側で走らないので既定に任せる。
      # 上流が state 内の serve.log に追記する stderr は journal に流す
      ExecStart = "${lib.getExe' adroit "adroit"} serve --service";
      # 上流は enable したシェルの PATH を写す。セッションで使う agent / git / jj を見つけられるよう fish と揃える
      Environment = "PATH=${lib.concatStringsSep ":" [
        "${home}/.local/bin"
        "${home}/dotfiles/bin"
        "/run/wrappers/bin"
        "${config.home.profileDirectory}/bin"
        "/nix/var/nix/profiles/default/bin"
        "/run/current-system/sw/bin"
      ]}";
      Restart = "always";
      RestartSec = 2;
      # 既定の control-group だと停止時に serve が起動した session host まで止まり、セッションが消える
      KillMode = "process";
    };
    Install.WantedBy = [ "default.target" ];
  };
}
