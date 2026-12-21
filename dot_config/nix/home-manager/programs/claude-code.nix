{ pkgs, lib, config, hostName, inputs, llm-agents, ... }:
let
  inherit (inputs) mcp-servers-nix;
  mkOutOfStoreSymlink = config.lib.file.mkOutOfStoreSymlink;
  homeDirectory = config.home.homeDirectory;
  mcp-servers = import ./mcp-servers { inherit pkgs mcp-servers-nix; };
  openpencil = import ./mcp-servers/openpencil { inherit pkgs lib; };

  # Top Shelf (Bartender) の AgentStatus ブリッジは macOS でしか動かない
  notchbarEnabled = pkgs.stdenv.hostPlatform.isDarwin;
  notchbarHook = state: {
    hooks = [{ type = "command"; command = "~/.claude/notchbar-event Claude ${state}"; }];
  };

  # spec-kit の specs/ と superpowers の docs/superpowers/ の実体を notizen 側に置き、
  # リポジトリからは symlink で参照する。link を持たない古い notizen や未導入のホストでも
  # セッション開始を妨げないよう、失敗は無視する
  notizenAgentsDir = "${homeDirectory}/notizen/source/Agents";
  notizenLinkHook = {
    matcher = "startup|resume";
    hooks = [{ type = "command"; command = ''notizen link "$CLAUDE_PROJECT_DIR" 2>/dev/null || true''; }];
  };
  # セッション途中で別の worktree へ移っても SessionStart は再発火せず、CLAUDE_PROJECT_DIR も
  # 開始時のままなので、移動先は hook 入力の cwd から取る
  notizenLinkCwdHook = {
    hooks = [{
      type = "command";
      command = ''notizen link "$(${pkgs.jq}/bin/jq -r .cwd)" 2>/dev/null || true'';
    }];
  };
in
{
  home.packages = [
    llm-agents.ccusage
    # OpenPencil.app から Claude Code を ACP 経由で使う
    llm-agents.claude-agent-acp
    openpencil.mcp
  ];

  home.file = {
    ".claude/rules".source = mkOutOfStoreSymlink "${homeDirectory}/dotfiles/dot_config/agents/rules";
    ".claude/statusline".source = mkOutOfStoreSymlink "${homeDirectory}/dotfiles/dot_config/agents/scripts/cc-statusline";
    ".claude/notify".source = mkOutOfStoreSymlink "${homeDirectory}/dotfiles/dot_config/agents/scripts/notify";
  } // lib.optionalAttrs notchbarEnabled {
    ".claude/notchbar-event".source =
      mkOutOfStoreSymlink "${homeDirectory}/dotfiles/dot_config/agents/scripts/notchbar-event";
  };

  home.activation.syncClaudePlugins = lib.hm.dag.entryAfter [ "writeBoundary" "claudeCodeSettings" ] ''
    PATH="${pkgs.jq}/bin:${pkgs.coreutils}/bin:$PATH" \
      ${pkgs.bash}/bin/bash ${../../../agents/scripts/sync-claude-plugins}
  '';

  programs.claude-code = {
    enable = true;
    # /effort などが ~/.claude/settings.json に書き込むため、store への symlink ではなく
    # activation 時にマージされる書き込み可能ファイルにする
    mutableSettings = true;
    package = llm-agents.claude-code;
    context = ../../../agents/AGENTS.md;

    settings = {
      theme = "light";
      tui = "default";
      autoUpdates = false;
      includeCoAuthoredBy = false;
      autoCompactEnabled = false;
      enableAllProjectMcpServers = true;
      teammateMode = "in-process";
      statusLine = {
        type = "command";
        command = "~/.claude/statusline";
      };

      hooks = {
        Notification = [
          {
            matcher = "permission_prompt";
            hooks = [{ type = "command"; command = "~/.claude/notify 'Claude Code' 'Permission requested'"; }];
          }
          {
            matcher = "idle_prompt";
            hooks = [{ type = "command"; command = "~/.claude/notify 'Claude Code' 'Waiting for input'"; }];
          }
          {
            matcher = "elicitation_dialog";
            hooks = [{ type = "command"; command = "~/.claude/notify 'Claude Code' 'MCP needs input'"; }];
          }
        ] ++ lib.optional notchbarEnabled (notchbarHook "Waiting");
        # `//` は属性ごと上書きするので、notchbar 用の SessionStart もここで連結する
        SessionStart = [ notizenLinkHook ] ++ lib.optional notchbarEnabled (notchbarHook "Idle");
        CwdChanged = [ notizenLinkCwdHook ];
      } // lib.optionalAttrs notchbarEnabled {
        UserPromptSubmit = [ (notchbarHook "Working") ];
        PreToolUse = [ (notchbarHook "Working") ];
        PostToolUse = [ (notchbarHook "Auto") ];
        PostToolUseFailure = [ (notchbarHook "ToolFail") ];
        Stop = [ (notchbarHook "Idle") ];
        SessionEnd = [ (notchbarHook "Ended") ];
      };

      permissions = {
        # symlink 越しの書き込みは解決先で判定されるため、作業ディレクトリ外の notizen 側を許可対象に含める
        additionalDirectories = [ notizenAgentsDir ];
        deny = [
          "Bash(rm -rf /*)"
          "Bash(rm -rf /)"
          "Bash(sudo *)"
          "Bash(chmod *)"
          "Bash(dd if=:*)"
          "Bash(mkfs.:*)"
          "Bash(fdisk *)"
          "Bash(format *)"
          "Bash(shutdown *)"
          "Bash(reboot *)"
          "Bash(halt *)"
          "Bash(poweroff *)"
          "Bash(killall *)"
          "Bash(pkill *)"
          "Bash(nc -l -:*)"
          "Bash(ncat -l -:*)"
          "Bash(netcat -l -:*)"
          "Bash(docker *)"
          "Bash(gcloud *)"
          "Bash(kubectl *)"
          "Bash(git -C *)"
          "Bash(git add .)"
          "Bash(git push *)"
          "Bash(git status --untracked-files=no -:*)"
          "Bash(.venv/bin/python -c *)"
          "Bash(.venv/bin/python3 -c *)"
          "Bash(.venv/bin/python - *)"
          "Bash(.venv/bin/python3 - *)"
          "Bash(python*)"
          "Bash(uv run *)"
        ];
        allow = [
          "Bash(git log *)"
          "Bash(git diff *)"
          "Bash(git show *)"
          "Bash(git status --short --untracked-files)"
          "Bash(git add .*)"
          "Bash(git commit -m *)"
          "Bash(container *)"
          "Bash(gh pr view *)"
          "Bash(gh run view *)"
          "Bash(jq -r)"
          "Bash(.venv/bin/ruff)"
          "Bash(.venv/bin/ty)"
          "Bash(.venv/bin/pytest)"
          "Bash(.venv/bin/python -m doctest *)"
          "Bash(.venv/bin/python3 -m doctest *)"
          "Bash(~/.claude/skills/archviz/scripts/spec2drawio.py *)"
        ];
      };

      extraKnownMarketplaces = {
        openai-codex = {
          source = {
            source = "github";
            repo = "openai/codex-plugin-cc";
          };
        };
      };
      enabledPlugins = {
        "pr-review-toolkit@claude-plugins-official" = true;
        "feature-dev@claude-plugins-official" = true;
        "codex@openai-codex" = true;
      };
    } // lib.optionalAttrs (hostName == "arpeggio") {
      # Claude in Chrome 拡張へ毎セッション接続する (/chrome の "Enabled by default" 相当)。
      # ネイティブホストの manifest とラッパーは Claude Code が起動時に自分で書くので nix では置かない
      env.CLAUDE_CODE_ENABLE_CFC = "1";
    };

    lspServers = {
      go = {
        command = "gopls";
        args = [ "serve" ];
        extensionToLanguage = {
          ".go" = "go";
        };
      };
      python = {
        command = "pyright-langserver";
        args = [ "--stdio" ];
        extensionToLanguage = {
          ".py" = "python";
        };
      };
      typescript = {
        command = "typescript-language-server";
        args = [ "--stdio" ];
        extensionToLanguage = {
          ".ts" = "typescript";
          ".tsx" = "typescriptreact";
          ".js" = "javascript";
          ".jsx" = "javascriptreact";
        };
      };
    };

    mcpServers = mcp-servers // {
      kubernetes = (import ./mcp-servers/kubernetes { inherit pkgs; });
      git_p3ac0ck_net = (import ./mcp-servers/gitea {
        inherit pkgs;
        host = "https://git.p3ac0ck.net";
        tokenSuffix = "git_p3ac0ck_net";
      });
    } // openpencil.server
      // (import ./mcp-servers/pencil { inherit pkgs lib; agent = "claudeCodeCLI"; })
      // (if hostName == "arpeggio" then {
      devin = (import ./mcp-servers/devin { inherit pkgs; });
      gcloud = (import ./mcp-servers/gcloud { inherit pkgs; });
      gitea_groove-x_io = (import ./mcp-servers/gitea {
        inherit pkgs;
        host = "https://gitea.groove-x.io";
        tokenSuffix = "gitea_groove_x_io";
      });
      gx-creative-assets = (import ./mcp-servers/gx-creative-assets { });
      lovot = (import ./mcp-servers/lovot { inherit pkgs; });
      slack_gx = (import ./mcp-servers/slack { inherit pkgs; workspace = "gx"; });
      slack_pyconjp = (import ./mcp-servers/slack { inherit pkgs; workspace = "pyconjp"; });
    } else { });
  };
}
