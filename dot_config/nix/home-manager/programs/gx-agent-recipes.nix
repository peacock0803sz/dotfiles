# 社内の非公開リポジトリ gx-agent-recipes の skill を agent-skills の source に足す。
# 公開の flake.lock と CI に載せないよう、gx-nur (presets/work.nix) と同じく flake input にせず評価時に取得する。
# flake.nix の無いリポジトリなので getFlake ではなく fetchTree を使う
{ ... }: {
  imports = [ ./agent-skills.nix ];

  programs.agent-skills.sources.gx-agent-recipes = {
    path = (builtins.fetchTree "git+ssh://git@github.com/groove-x/gx-agent-recipes").outPath;
    subdir = "skills";
  };
}
