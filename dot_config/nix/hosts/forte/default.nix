{ inputs, ... }:
let
  inherit (inputs) nixpkgs nixpkgs-staging;
  username = "peacock";
  system = "x86_64-linux";
  hostName = "forte";
  pkgs = import nixpkgs {
    inherit system;
    config = (import ../../nixpkgs.nix);
    overlays = [
      inputs.neovim-overlay.overlays.default
      inputs.nur.overlays.default
    ];
  };
  pkgs-staging = import nixpkgs-staging {
    inherit system;
    config.allowUnfree = true;
  };
in
nixpkgs.lib.nixosSystem {
  system = system;
  specialArgs = inputs // { inherit system username hostName; };
  modules = [
    { nixpkgs.pkgs = pkgs; }

    { networking.hosts."100.98.92.79" = [ "grafana.p3ac0ck.net" ]; }

    # Keep the user daemon available without an active SSH login.
    { users.users.${username}.linger = true; }

    # gx-nur のビルドが非公開リポジトリを読むための PAT を nix-daemon に渡す。ファイルは gx-nur の README の手順で手で作る。
    # nix.settings に書くと、後ろに出力される nixos/default.nix の experimental-features に上書きされて効かない
    {
      nix.extraOptions = nixpkgs.lib.mkAfter ''
        extra-experimental-features = configurable-impure-env
        !include /etc/nix/gx-secrets.conf
      '';
    }

    inputs.disko.nixosModules.disko
    inputs.nix-index-database.nixosModules.nix-index
    inputs.nix-monitored.nixosModules.default
    ../../nixos/default.nix
    ../../nixos/adroit-remote.nix
    ../../nixos/docker.nix
    ../../nixos/neovim.nix
    ../../nixos/notizen-syncer.nix
    # ../../nixos/lemonade.nix
    ../../nixos/prometheus-exporters.nix
    # ../../nixos/prometheus-agents-usage.nix

    ./hardware.nix
    ./disk.nix

    inputs.home-manager.nixosModules.home-manager
    {
      home-manager.useGlobalPkgs = true;
      home-manager.useUserPackages = true;
      home-manager.extraSpecialArgs = { inherit hostName inputs pkgs-staging; };
      home-manager.users."${username}" = {
        imports = [
          ./home.nix

          ../../home-manager
          ../../home-manager/platforms/nixos.nix
          ../../home-manager/presets/huge.nix
          # ../../home-manager/presets/work.nix
          ../../home-manager/programs/agent-skills.nix
          # work.nix は nix-daemon に PAT を渡す設定が要るので、skill だけ直接読み込む
          ../../home-manager/programs/gx-agent-recipes.nix
          ../../home-manager/programs/adroit-remote.nix
        ];
      };
    }
  ];
}
