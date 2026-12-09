" SSH 先では OSC 52 で手元のターミナルのクリップボードを読み書きする (tmux / zmx を挟んでも届く)
" OSC 52 の読み取りに c (通常のクリップボード) でしか応じないターミナルがある (ZenTerm) ので、
" p で送られる * ではなく、c で送られる + レジスタを使う

if exists('$SSH_CLIENT')
  let g:clipboard = 'osc52'

  " プロバイダーが既にロードされていたらリロード
  if exists('g:loaded_clipboard_provider')
    unlet g:loaded_clipboard_provider
    runtime autoload/provider/clipboard.vim
  endif

  set clipboard=unnamedplus
elseif has('clipboard')
  " ローカル環境ではシステムクリップボードを使用
  set clipboard=unnamed
endif
