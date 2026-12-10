# Homebrew の環境変数と PATH は home-manager/session.nix で設定する
alias tailscale "/Applications/Tailscale.app/Contents/MacOS/Tailscale"
# alias rosetta "arch -x86_64 $(which fish)"

if test -f $HOME/.config/op/plugins.sh
  source "$HOME/.config/op/plugins.sh"
end

# vim
alias vim@bsd /usr/bin/vim
alias vim@head "$HOME/.nix-profile/bin/vim"

alias octorus $HOME/.nix-profile/bin/or
abbr vz "nix run github:takeokunn/darwin-vz-nix#darwin-vz-nix --"

# Language specific settings {{{
# Go
fish_add_path $GOPATH/bin
# }}}
