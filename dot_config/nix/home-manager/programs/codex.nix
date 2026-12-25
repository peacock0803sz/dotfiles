{ pkgs, lib, config, inputs, llm-agents, hostName, ... }:
let
  inherit (inputs) mcp-servers-nix;
  mkOutOfStoreSymlink = config.lib.file.mkOutOfStoreSymlink;
  homeDirectory = config.home.homeDirectory;
  openpencil = import ./mcp-servers/openpencil { inherit pkgs lib; };

  # Top Shelf (Bartender) の AgentStatus ブリッジは macOS でしか動かない
  notchbarEnabled = pkgs.stdenv.hostPlatform.isDarwin;
  notchbarHook = state: [{
    hooks = [{ type = "command"; command = "~/.codex/notchbar-event Codex ${state}"; }];
  }];

  # settings.servers は freeform なので passwordCommand はラッパーに変換されない。
  # GUI から起動した Codex にも認証情報を渡せるよう、MCP の起動時に読み込む。
  withSecrets = name: beforeExec: server:
    (lib.removeAttrs server [ "passwordCommand" ]) // {
      command = lib.getExe (pkgs.writeShellScriptBin "codex-mcp-${name}" ''
        exec ${lib.getExe pkgs.fish} -c '
          if test -f "$HOME/dotfiles/dot_config/fish/secrets.fish"
            source "$HOME/dotfiles/dot_config/fish/secrets.fish"
          end
          ${beforeExec}
          exec $argv
        ' -- ${lib.escapeShellArg server.command} "$@"
      '');
    };

  # mcp-servers-nix は programs の headers を空でも `headers = {}` として出力する。
  # Codex は -c で渡された未知のキーを拒否して起動しなくなるため、ここで落とす
  programServers = lib.mapAttrs (_: server: lib.removeAttrs server [ "headers" ])
    (import ./mcp-servers { inherit pkgs mcp-servers-nix; });

  mcpConfig = mcp-servers-nix.lib.mkConfig pkgs {
    flavor = "codex";
    format = "toml-inline";
    fileName = ".mcp.toml";
    settings.servers = programServers // {
      kubernetes = import ./mcp-servers/kubernetes { inherit pkgs; };
      git_p3ac0ck_net = withSecrets "git-p3ac0ck-net" "" (import ./mcp-servers/gitea {
        inherit pkgs;
        host = "https://git.p3ac0ck.net";
        tokenSuffix = "git_p3ac0ck_net";
      });
    } // openpencil.server
    // (import ./mcp-servers/pencil { inherit pkgs lib; agent = "codexCLI"; })
    // (if hostName == "arpeggio" then {
      devin = withSecrets "devin" "" (import ./mcp-servers/devin { inherit pkgs; });
      esa = withSecrets "esa" "" (import ./mcp-servers/esa { inherit pkgs; });
      gcloud = (import ./mcp-servers/gcloud { inherit pkgs; });
      gitea_groove-x_io = withSecrets "gitea-groove-x-io" "" (import ./mcp-servers/gitea {
        inherit pkgs;
        host = "https://gitea.groove-x.io";
        tokenSuffix = "gitea_groove_x_io";
      });
      # Codex infers streamable HTTP from `url`; it has no `type` key
      gx-creative-assets = { inherit (import ./mcp-servers/gx-creative-assets { }) url; };
      lovot = (import ./mcp-servers/lovot { inherit pkgs; });
      wrike = withSecrets "wrike" ''set argv[-1] "Authorization:Bearer $WRIKE_API_TOKEN"''
        (import ./mcp-servers/wrike { inherit pkgs; });
      slack_gx = withSecrets "slack-gx" "" (import ./mcp-servers/slack { inherit pkgs; workspace = "gx"; });
      slack_pyconjp = withSecrets "slack-pyconjp" "" (import ./mcp-servers/slack { inherit pkgs; workspace = "pyconjp"; });
    } else { });
  };
in
{
  # OpenPencil.app から Codex を ACP 経由で使う
  home.packages = [ llm-agents.codex-acp openpencil.mcp ];

  home.file = lib.optionalAttrs notchbarEnabled
    {
      ".codex/notchbar-event".source =
        mkOutOfStoreSymlink "${homeDirectory}/dotfiles/dot_config/agents/scripts/notchbar-event";
      ".codex/hooks.json".text = builtins.toJSON {
        hooks = {
          SessionStart = notchbarHook "Idle";
          UserPromptSubmit = notchbarHook "Working";
          PreToolUse = notchbarHook "Working";
          PostToolUse = notchbarHook "Auto";
          PermissionRequest = notchbarHook "Waiting";
          Stop = notchbarHook "Idle";
          SessionEnd = notchbarHook "Ended";
        };
      };
    } // {
    # `codex app-server daemon` (shared agents) only starts from this fixed path.
    # Point at the profile link rather than a /nix/store hash so the daemon follows
    # each Home Manager generation after a `home-manager switch`.
    ".codex/packages/standalone/current/codex".source =
      mkOutOfStoreSymlink "${config.home.profileDirectory}/bin/codex";
  };

  programs.codex = {
    enable = true;
    package = pkgs.symlinkJoin {
      name = "codex";
      paths = [ llm-agents.codex ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      # spec-kit の specs/ と superpowers の docs/superpowers/ を notizen 側の実体へ symlink する
      # (Claude Code の SessionStart hook 相当)。~/.codex/hooks.json は Linux では Orca が
      # 書き換えるうえ、hook は内容が変わるたびに /hooks での信頼し直しが要るので、
      # 起動ディレクトリで走るラッパーに持たせる。notizen が無い・古い場合も起動は妨げない
      postBuild = ''
        wrapProgram $out/bin/codex "--add-flags" "-c '$(cat ${mcpConfig})'" \
          --run 'notizen link >/dev/null 2>&1 || true'
      '';
      custom-instructions = builtins.readFile ../../../agents/AGENTS.md;
    };
    settings = {
      model_reasoning_summary = "auto";
      network_access = true;
      approval_policy = "never";
      sandbox_mode = "danger-full-access";
      trust_level = "trusted";
      model_reasoning_effort = "high";
      tools.web_search = true;
    };
  };
}
