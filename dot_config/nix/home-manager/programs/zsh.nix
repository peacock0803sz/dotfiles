# ログインシェルは zsh にして、ツールから叩かれる `$SHELL -c` を POSIX 系で動かす。
# 人が使う対話シェルだけ、~/.zshrc の先頭で fish に exec する
{ config, lib, ... }:
let
  fish = lib.getExe config.programs.fish.package;
in
{
  programs.zsh = {
    enable = true;
    # HM の compinit (mkOrder 570) より前に置き、素通りするだけの zsh に補完の初期化をさせない。
    # - `-o interactive`: 非対話で ~/.zshrc を source するツールがあるので明示する
    # - ZSH_EXECUTION_STRING: `zsh -ilc env` で環境を吸い出すアプリや zen-term の `-l -i -c` 起動を壊さない
    # - 親が fish なら exec しない: fish から `zsh` と打てば zsh に入れる (macOS の ps はフルパスを返す)
    # - fish が無ければ zsh のまま残る
    initContent = lib.mkBefore ''
      if [[ -o interactive && -z "$ZSH_EXECUTION_STRING" && -x ${fish} ]] \
        && [[ "$(ps -o comm= -p $PPID)" != (*/|-|)fish ]]; then
        if [[ -o login ]]; then exec ${fish} --login; else exec ${fish}; fi
      fi
    '';
  };
}
