{ inputs, ... }:
let
  inherit (inputs) nixpkgs;
  username = "peacock";
  system = "x86_64-linux";
  pkgs = import nixpkgs {
    inherit system;
    config = import ../../nixpkgs.nix;

    overlays = [
      inputs.neovim-overlay.overlays.default
      inputs.nur.overlays.default
    ];
  };
  tunnelId = "5ac81ddd-325b-4dab-8fc5-c5e4b381f8ab";
in
nixpkgs.lib.nixosSystem {
  system = system;
  specialArgs = inputs // { inherit system username tunnelId; };
  modules = [
    { nixpkgs.pkgs = pkgs; }
    inputs.disko.nixosModules.disko
    inputs.nix-index-database.nixosModules.nix-index
    inputs.nix-monitored.nixosModules.default
    inputs.nixos-hardware.nixosModules.gmktec-nucbox-g3-plus
    ../../nixos
    ../../nixos/docker.nix
    ../../nixos/grafana.nix
    ../../nixos/grafana-kiosk.nix
    ../../nixos/grafana-signage.nix
    # ../../nixos/lemonade.nix
    ../../nixos/notizen-server.nix
    ../../nixos/oksskolten.nix
    ../../nixos/samba.nix
    ./hardware.nix
    ./disk.nix
    ./gitea.nix

    inputs.home-manager.nixosModules.home-manager
    {
      home-manager.useGlobalPkgs = true;
      home-manager.useUserPackages = true;
      home-manager.extraSpecialArgs = { };
      home-manager.users."${username}" = {
        imports = [
          ../../home-manager
          ../../home-manager/platforms/nixos.nix
          ../../home-manager/presets/small.nix
        ];
      };
    }
  ];
}
