# bin/gh-done を毎日 06:00 JST に回し、merged/closed になった issue/PR の通知を Done にする。
# トークンは gh auth token で取るので、~/.config/gh/hosts.yml にログイン済みのユーザーで動かす。
# bin/gh-done は uv の shebang だが、systemd では uv を使わず python314 で直接実行する
{ pkgs, username, ... }:
let
  gh-done = pkgs.writeShellApplication {
    name = "gh-done";
    runtimeInputs = [ pkgs.gh ];
    text = ''exec ${pkgs.python314}/bin/python3 ${../../../bin/gh-done} "$@"'';
  };
in
{
  systemd.services.gh-done = {
    description = "Mark GitHub notifications of merged/closed issues and PRs as done";
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    environment.HOME = "/home/${username}";
    serviceConfig = {
      Type = "oneshot";
      User = username;
      # -v で Done にした件を journal に残す
      ExecStart = "${gh-done}/bin/gh-done -v";
    };
  };

  systemd.timers.gh-done = {
    description = "Timer for gh-done";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "*-*-* 06:00:00 Asia/Tokyo";
      Persistent = true;
    };
  };
}
