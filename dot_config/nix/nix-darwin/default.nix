{ pkgs, system, username, hostName, inputs, ... }: {
  # launchd agent のバイナリを config.lib.appIdentity.mkAppBundle で包み、TCC の許可を再ビルド後も保つため
  imports = [ inputs.nix-mac-app-identity.darwinModules.default ];

  nix = {
    enable = true;
    gc = {
      automatic = true;
      options = "--delete-older-than 1d";
    };
    optimise.automatic = true;
    package = inputs.nix-monitored.packages.${system}.default.override { withNotify = false; };
    settings = {
      experimental-features = "nix-command flakes";
      extra-experimental-features = [ "configurable-impure-env" ];
      trusted-users = [ "root" "${username}" ];
      extra-substituters = [
        "https://cache.numtide.com"
        "https://cache.nixos.org"
        "https://cache.nixos.org/"
        "https://nix-community.cachix.org"
        "https://peacock0803sz.cachix.org"
        "https://lanterna.cachix.org"
        "https://nix-cache.natsukium.com"
      ];
      extra-trusted-public-keys = [
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "peacock0803sz.cachix.org-1:dfSrzcK5CS+mrpCCM4md1zP9YxLv+ddWGewTI0pdfsE="
        "lanterna.cachix.org-1:ER2QRwMkbWgIZJ4yBsY6M6xawkxBYCBI9JMwx6iSgxc="
        "niks3-1:SoIFTPtiPoCW3/OzUkIBKlLG5znMZfbihlr11XAOles="
      ];
    };
  };

  # felis の daemon は launchd の環境を継承するので、ghostty の term = "xterm-256color" 相当をここで渡す
  launchd.user.envVariables.FELIS_TERM = "xterm-256color";

  nixpkgs = {
    hostPlatform = system;
    config.allowUnfree = true;
  };
  # shell は knownUsers に入れたユーザーにしか適用されないので書かない。ログインシェルは extraActivation の chsh で決める
  users.users.${username}.home = "/Users/${username}";
  environment = {
    shells = [ pkgs.fish ];
  };
  programs.fish.enable = true;
  # 対話の zsh は ~/.zshrc で fish に exec するだけなので、/etc/zshrc の補完とプロンプトの初期化を省く
  programs.zsh = {
    enableGlobalCompInit = false;
    enableBashCompletion = false;
    promptInit = "";
  };

  # cask は隔離用の adlib にも入るので、ここには置かずホスト側で選ぶ (手元機は workstation.nix)
  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = true;
      upgrade = true;
      cleanup = "uninstall";
      extraFlags = [ "--force-cleanup" ];
    };
  };
  launchd.labelPrefix = "net.p3ac0ck.nix";

  networking.hostName = hostName;
  system = {
    stateVersion = 5;

    primaryUser = username;
    # ログインシェルは /etc/shells に最初からあり、nix store が壊れても使える /bin/zsh にする
    activationScripts.extraActivation.text = ''
      chsh -s /bin/zsh ${username}
    '';
    # + nixpkgs.lib.optionalString (
    #  nixpkgs.stdenv.isAarch64 ''softwareupdate --install-rosetta --agree-to-license''
    # );

    defaults = {
      SoftwareUpdate.AutomaticallyInstallMacOSUpdates = true;
      LaunchServices.LSQuarantine = false;
      NSGlobalDomain.AppleShowAllExtensions = true;
      finder = {
        AppleShowAllFiles = true;
        AppleShowAllExtensions = true;
        FXPreferredViewStyle = "Nlsv";
        _FXShowPosixPathInTitle = true;
      };
      dock = {
        autohide = true;
        show-recents = false;
        launchanim = false;
        orientation = "right";
      };
      trackpad = {
        Clicking = true;
        Dragging = true;
      };
    };
  };

  security = {
    sudo.extraConfig = ''
      ${username} ALL=(ALL) NOPASSWD: ALL
    '';
    pam.services.sudo_local.touchIdAuth = true;
    # eMudhra 中間CAの秘密鍵漏洩 (2026-10) への暫定対処。nixpkgs の cacert が対応したら外す
    # https://emudhra.we-have-a-problem.com
    pki.caCertificateBlacklist = [
      "Comodo AAA Services root"
    ];
  };
}
