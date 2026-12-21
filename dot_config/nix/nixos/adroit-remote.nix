# Adroit のリモート作業マシン用の NixOS 側の設定。
# サーバ本体 (adroit serve) は home-manager/programs/adroit-remote.nix の user service で動かすので、
# そちらも併せて import すること
{ username, ... }:
{
  # adroit のビルド済みバイナリ。上流のリリース CI が pin して残す
  nix.settings = {
    extra-substituters = [ "https://adroit.cachix.org" ];
    extra-trusted-public-keys = [ "adroit.cachix.org-1:fWcTwjPH//igrya2gumlBcKRSzhRr3p4JqHAsFL8N9Y=" ];
  };

  # adroit serve (user service) をログイン無しでも動かす
  users.users.${username}.linger = true;
}
