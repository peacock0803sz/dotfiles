# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).
{ pkgs, ... }@inputs:
{
  services = {
    nginx = {
      enable = true;
      virtualHosts."notizen.p3ac0ck.net" = {
        acmeRoot = null;
        forceSSL = true;
        useACMEHost = "notizen.p3ac0ck.net";
        # enableACME = true;
        listenAddresses = [ "0.0.0.0" "[::1]" ];
        locations."/" = {
          root = "/var/www/notizen/";
          index = "index.html";
        };
      };
    };
  };

  security.acme = {
    acceptTerms = true;
    defaults.email = "me@p3ac0ck.net";

    certs."notizen.p3ac0ck.net" = {
      dnsProvider = "cloudflare";
      group = inputs.config.services.nginx.group;
      environmentFile = "/var/lib/acme/cloudflare.env";
    };
  };
  systemd.services.nginx.serviceConfig.ProtectHome = "read-only";

  # mac 側は notizen commit で Gitea へ push するようになったため rsync は廃止した。
  # ここで定期的に pull して source/ を更新する。source/ が変われば
  # notizen-watch が拾って notizen-build を起こす
  systemd.services.notizen-pull = {
    description = "Pull notizen source from Gitea";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    environment = {
      HOME = "/home/${inputs.username}";
      GIT_SSH_COMMAND =
        "${inputs.pkgs.openssh}/bin/ssh -i /home/${inputs.username}/.ssh/id_ed25519 -o IdentitiesOnly=yes";
    };
    serviceConfig = {
      Type = "oneshot";
      User = inputs.username;
      WorkingDirectory = "/home/${inputs.username}/notizen";
      # 旧 rsync --delete と同じ意味にする。reset --hard が戻すのは追跡ファイルだけで、
      # .venv や build/ のような未追跡ディレクトリは消えない
      ExecStart = [
        "${inputs.pkgs.git}/bin/git fetch --prune origin main"
        "${inputs.pkgs.git}/bin/git reset --hard origin/main"
      ];
    };
    path = [ inputs.pkgs.git inputs.pkgs.openssh ];
  };

  systemd.timers.notizen-pull = {
    description = "Timer for notizen pull";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      # mac 側 launchd の StartInterval = 300 に合わせる
      OnCalendar = "*:0/5";
      Persistent = true;
    };
  };

  # Periodic build and deploy for notizen documentation
  systemd.services.notizen-build = {
    description = "Build notizen documentation";
    wants = [ "notizen-deploy.service" ];
    before = [ "notizen-deploy.service" ];
    serviceConfig = {
      Type = "oneshot";
      User = inputs.username;
      WorkingDirectory = "/home/${inputs.username}/notizen";
      # flock で重複実行を防止（タイマーとwatchexecの同時トリガー対策）
      # flock -c は $SHELL (User= のユニットではログインシェル) で動くので、これまでと同じ fish を明示する
      ExecStart = "${inputs.pkgs.flock}/bin/flock -n /tmp/notizen-build.lock ${inputs.pkgs.fish}/bin/fish -c 'source .venv/bin/activate.fish && ${inputs.pkgs.gnumake}/bin/make html'";
    };
    path = [ inputs.pkgs.bash inputs.pkgs.gnumake ];
  };

  systemd.services.notizen-deploy = {
    description = "Deploy notizen to web server";
    after = [ "notizen-build.service" ];
    requires = [ "notizen-build.service" ];
    serviceConfig = {
      Type = "oneshot";
      User = inputs.username;
      WorkingDirectory = "/home/${inputs.username}/notizen";
      ExecStartPre = "+${inputs.pkgs.coreutils}/bin/chown -R ${inputs.username}:nginx /var/www/notizen";
      ExecStart = "${inputs.pkgs.rsync}/bin/rsync -av --delete build/html/ /var/www/notizen/";
    };
    path = [ inputs.pkgs.rsync ];
  };

  systemd.timers.notizen-build = {
    description = "Timer for notizen build";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "hourly";
      Persistent = true;
    };
  };

  systemd.services.notizen-watch = {
    description = "Watch notizen source for changes and trigger build";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];
    serviceConfig = {
      Type = "simple";
      User = inputs.username;
      Restart = "always";
      RestartSec = 5;
      ExecStart = inputs.pkgs.writeShellScript "notizen-watch" ''
        ${inputs.pkgs.watchexec}/bin/watchexec -w /home/${inputs.username}/notizen/source --no-vcs-ignore -- \
            sudo systemctl start --no-block notizen-build.service
      '';
    };
  };

  systemd.tmpfiles.rules = [
    "d /var/www/notizen 0755 ${inputs.username} nginx -"
  ];
}
