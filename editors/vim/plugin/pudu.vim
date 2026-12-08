" Registers `pudu lsp` with Vim's language server plugins when one is installed:
" yegappan/lsp announces itself with `LspSetup`, vim-lsp with `lsp_setup`.
" Neovim starts the server from lsp/pudu.lua instead.
if exists("g:loaded_pudu") || has("nvim")
  finish
endif
let g:loaded_pudu = 1

let g:pudu_command = get(g:, "pudu_command", "pudu")

function! s:RegisterYegappan() abort
  call LspAddServer([{
        \ "name": "pudu",
        \ "filetype": ["pudu"],
        \ "path": exepath(g:pudu_command),
        \ "args": ["lsp"],
        \ "rootSearch": ["pudu.toml", ".git"],
        \ }])
endfunction

function! s:RegisterVimLsp() abort
  call lsp#register_server({
        \ "name": "pudu",
        \ "cmd": {server_info -> [g:pudu_command, "lsp"]},
        \ "root_uri": {server_info -> lsp#utils#path_to_uri(
        \   lsp#utils#find_nearest_parent_file_directory(lsp#utils#get_buffer_path(), ["pudu.toml", ".git/"]))},
        \ "allowlist": ["pudu"],
        \ })
endfunction

augroup pudu_lsp
  autocmd!
  autocmd User LspSetup call s:RegisterYegappan()
  autocmd User lsp_setup call s:RegisterVimLsp()
augroup END
