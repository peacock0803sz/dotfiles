# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ modulesPath, system, pkgs, lib, nix-monitored, ... }:

{
  nix = {
    extraOptions = ''
      experimental-features = nix-command flakes
    '';
    package = nix-monitored.packages.${system}.default.override { withNotify = true; };
    settings = {
      extra-substituters = [
        "https://cache.numtide.com"
        "https://cache.nixos.org"
        "https://cache.nixos.org/"
        "https://nix-community.cachix.org"
        "https://peacock0803sz.cachix.org"
      ];
      trusted-public-keys = [
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "peacock0803sz.cachix.org-1:dfSrzcK5CS+mrpCCM4md1zP9YxLv+ddWGewTI0pdfsE="
      ];
    };
  };

  # Limit the number of boot configurations to prevent /boot from filling up
  boot.loader.grub.configurationLimit = 5;

  # Use the systemd-boot EFI boot loader.
  # boot.loader.systemd-boot.enable = true;
  # boot.loader.efi.canTouchEfiVariables = true;
  # boot.loader = {
  #   timeout = 1;
  #   grub = {
  #     # no need to set devices, disko will add all devices that have a EF02 partition to the list already
  #     # devices = [ ];
  #     efiSupport = true;
  #     efiInstallAsRemovable = true;
  #   };
  # };

  # networking.hostName = "nixos"; # Define your hostname.
  # Pick only one of the below networking options.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.
  networking.networkmanager.enable = true; # Easiest to use and most distros use this by default.

  # Set your time zone.
  time.timeZone = "Asia/Tokyo";

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";
  console = {
    enable = true;
    useXkbConfig = true; # use xkb.options in tty.
  };

  security.sudo = {
    enable = true;
    extraRules = [{
      users = [ "wheel" "peacock" ]; # peacock ALL=(ALL) NOPASSWD: ALL
      commands = [{ command = "ALL"; options = [ "NOPASSWD" ]; }];
    }];
  };
  # eMudhra 中間CAの秘密鍵漏洩 (2026-10) への暫定対処。nixpkgs の cacert が対応したら外す
  # https://emudhra.we-have-a-problem.com
  security.pki.caCertificateBlacklist = [
    "Comodo AAA Services root"
  ];

  # Enable the X11 windowing system.
  # services.xserver.enable = true;

  # Configure keymap in X11
  # services.xserver.xkb.layout = "us";
  # services.xserver.xkb.options = "eurosign:e,caps:escape";

  # Enable CUPS to print documents.
  # services.printing.enable = true;

  # Enable sound.
  # hardware.pulseaudio.enable = true;
  # OR
  # services.pipewire = {
  #   enable = true;
  #   pulse.enable = true;
  # };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.peacock = {
    isNormalUser = true;
    extraGroups = [ "wheel" "workgroup" "docker" ]; # Enable ‘sudo’ for the user.
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGZoZMoFitD0cy5UUiqRdvZqH/1yiE9+8yKo2YC2heiH"
    ];
    packages = [ ];
    # 対話シェルは home-manager の ~/.zshrc で fish に exec する
    shell = pkgs.zsh;
  };
  users.groups.workgroup = { };
  users.users.root = {
    extraGroups = [ "wheel" ];
    packages = [ ];
    shell = pkgs.bashInteractive;
  };

  programs = {
    fish.enable = true;
    zsh = {
      enable = true;
      # /etc/zshrc では compinit が interactiveShellInit より前に走る。fish に exec するだけの zsh には要らない
      enableGlobalCompInit = false;
    };
    nix-ld.enable = true;
    # nixos-rebuild の評価が非公開リポジトリ (gx-agent-recipes など) を git+ssh で取得する時、非対話でホスト鍵を承認できず失敗するため宣言する
    ssh.knownHosts."github.com".publicKey =
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";
    vim = {
      enable = true;
      defaultEditor = true;
    };
  };

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    clang
    cmake
    gnumake
    git
    htop
    nix-ld
    openssl
    udev-gothic-nf
    vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    wget
  ];
  environment.etc."ssl/cert.pem".source = "/etc/ssl/certs/ca-certificates.crt";

  fonts.packages = with pkgs; [
    jetbrains-mono
    udev-gothic-nf
  ];

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  services = {
    openssh = {
      enable = true;
      ports = [ 22 ];
      settings = {
        PermitRootLogin = "no";
        PasswordAuthentication = false;
      };
    };
    tailscale = {
      enable = true;
      # 手で叩いた `tailscale up` が残した状態を、起動のたびに宣言へ引き戻す。
      #
      # 2026-09-19 に enigma で --accept-routes が入り、LAN ルータ (GL-MT6000) が
      # 広告する 192.168.8.0/24 を掴んでしまった。同じ LAN の bassoon への戻りが
      # tailscale0 経由になって非対称ルーティングとなり、bassoon からの
      # exporter 収集 (192.168.8.6) が全部タイムアウトした。
      # 同じ LAN にいるホスト同士は LAN 直で話させる。
      #
      # 意図的にサブネットルータにするホストは anyconnect.nix のように
      # extraSetFlags を定義すればよい (こちらは mkDefault なので丸ごと負ける)
      extraSetFlags = lib.mkDefault [
        "--accept-routes=false"
        "--advertise-routes="
      ];
    };
  };

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.05"; # Did you read the comment?
}
