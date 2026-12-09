{ inputs }:
let
  inherit (inputs) nixpkgs nixpkgs-staging;

  system = "aarch64-darwin";
  username = "peacock";
  hostName = "arpeggio";

  pkgs = import nixpkgs {
    inherit system;
    config = import ../../nixpkgs.nix;
    overlays = [
      inputs.brew-nix.overlays.default
      inputs.nur.overlays.default
      inputs.vim-overlay.overlays.default
      inputs.neovim-overlay.overlays.default
      # inputs.emacs-overlay.overlays.default
    ];
  };
  pkgs-staging = import nixpkgs-staging {
    inherit system;
    config.allowUnfree = true;
  };
in
inputs.nix-darwin.lib.darwinSystem {
  specialArgs = { inherit system username hostName pkgs inputs; };
  modules = [
    inputs.home-manager.darwinModules.home-manager
    inputs.nix-index-database.darwinModules.nix-index
    ../../nix-darwin
    ../../nix-darwin/workstation.nix
    ../../nix-darwin/agents-usage.nix
    ../../nix-darwin/bookmark-syncer.nix
    # ../../nix-darwin/lemonade.nix
    ../../nix-darwin/neovim.nix
    ../../nix-darwin/notizen-syncer.nix
    # ../../nix-darwin/vz.nix
    ./darwin.nix
    {
      home-manager.backupFileExtension = "bk.nix";
      home-manager.useGlobalPkgs = true;
      home-manager.extraSpecialArgs = { inherit hostName system inputs pkgs-staging; };
      home-manager.users.${username} = {
        imports = [
          ./home.nix
          ../../home-manager
          ../../home-manager/platforms/darwin.nix
          ../../home-manager/presets/huge.nix
          ../../home-manager/presets/work.nix
          ../../home-manager/programs/agent-skills.nix
        ];
      };
    }
  ];
}
