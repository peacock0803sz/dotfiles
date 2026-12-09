# vim:foldmethod=marker
fish_default_key_bindings
set --global --export fish_greeting
set --global --export LANG en_US.UTF-8
set --global --export XDG_CONFIG_HOME $HOME/.config

# Host/OS specific settings {{{
switch (uname -s)
    case Darwin
        source $HOME/dotfiles/dot_config/fish/darwin.fish
        if test $(hostname) = arpeggio
            source $HOME/dotfiles/dot_config/fish/work.fish
        end
    case Linux
        source $HOME/dotfiles/dot_config/fish/linux.fish
end
# }}}

fish_add_path $HOME/.local/bin
fish_add_path $HOME/dotfiles/bin

function mkcd
    mkdir -p $argv[1] && cd $argv[1]
end

function fzf-ghq
    set --function _dir $(ghq list -p | fzf --preview 'bat {}/README.md' --bind 'ctrl-d:preview-down,ctrl-u:preview-up')
    commandline "cd $_dir"
end
bind \cg fzf-ghq

function fzf-wt
    set --function _repo $(git rev-parse --show-toplevel 2>/dev/null)
    if test -z "$_repo"
        set _repo $(ghq list -p | fzf --preview 'bat {}/README.md' --bind 'ctrl-d:preview-down,ctrl-u:preview-up')
        test -n "$_repo"; or return
    end
    wt -C $_repo switch
    commandline -f repaint
end
bind \ct fzf-wt

# neovim {{{
if test (command -v nvim)
    # neovim
    set --global --export EDITOR nvim
    # man
    set --global --export MANPAGER 'nvim -c ASMANPAGER -'

    # aibo.nvim {{{
    function aibo
        if not set -q NVIM_APPNAME
            set --export NVIM_APPNAME 'nvim.aibo'
        end

        if not set -q argv[1]
            set argv claude
        end
        nvim "+:Aibo $argv"
        # }}}
    end
end
# }}}

# tide prompts
source $HOME/dotfiles/dot_config/fish/tide.fish

# ZenTerm + zmx
source $HOME/dotfiles/dot_config/fish/zen-term.fish

if test -f $HOME/dotfiles/dot_config/fish/secrets.fish
    source $HOME/dotfiles/dot_config/fish/secrets.fish
end

# devenv
if test $(command -v direnv)
    direnv hook fish | source
end

# notizen {{{
set --export NOTIZEN_ROOT "$HOME/notizen/"
# }}}

# https://github.com/yuki-yano/zeno.zsh {{{
# set --global --export ZENO_ROOT $HOME/.local/share/fish/plugins/zeno.zsh
# if test "$ZENO_LOADED" = 1
#     bind ' ' zeno-auto-snippet
#     bind \r zeno-auto-snippet-and-accept-line
#     bind \t zeno-completion
#     bind \cx\x20 zeno-insert-space
# end
# }}}

# Aliases / Abbreviations {{{
alias git-root "git rev-parse --show-toplevel"
abbr --add rm 'gomi'
# pbcopy の無い環境 (SSH 先の NixOS など) では、OSC 52 で手元のクリップボードへ送る fish_clipboard_copy を使う
if not type -q pbcopy
    abbr --add pbcopy fish_clipboard_copy
end
abbr --add yq gojq # yq to gojq
abbr --add tf terraform
abbr --add tfa terrarchive
# }}}
