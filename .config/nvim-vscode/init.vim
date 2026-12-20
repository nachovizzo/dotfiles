" Neovim config for the VSCode Neovim extension (NVIM_APPNAME=nvim-vscode).
" It loads the basic config and keybindings from ~/.config/nvim, so edits there apply here too, then
" hands everything that needs coc, telescope, bufferline, etc. in the terminal to VS Code.
" jk/kj and the Ctrl keys forwarded to Neovim are set in VS Code's settings.json.

let s:nvim = expand('~/.config/nvim')

"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
" => Shared with the terminal config
"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
" silent!: the colorscheme is not installed here, and VS Code does the colors anyway
execute 'silent! source' s:nvim . '/plugin/basic/config.vim'
execute 'source' s:nvim . '/plugin/basic/keybindings.vim'
execute 'source' s:nvim . '/plugin/plugins/config.vim'
execute 'source' s:nvim . '/autoload/functions.vim'

" Text-editing plugins only, reusing the copies installed by vim-plug
for s:plugin in ['vim-surround', 'nerdcommenter']
  execute 'set runtimepath+=' . s:nvim . '/plugged/' . s:plugin
endfor

"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
" => Options that VS Code or the extension should own
"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
set cmdheight=2  " the extension's default, avoids "Press ENTER" prompts
set noundofile   " VS Code keeps the undo history
set noexrc

" Command line in the status bar instead of the extension's popup, see lua/bottom_cmdline.lua
lua require('bottom_cmdline')

" Current tab in bold, and close buttons on all tabs, see lua/tabs.lua
lua require('tabs')

" Visual selection up to the right edge. Remove this line to go back to VS Code's own look, or compare both
" with :FullSelection, see lua/full_selection.lua
lua require('full_selection')

" u and <C-r> share the undo history with Cmd+z, see lua/undo.lua
lua require('undo')

" Same iskeyword as the terminal config: fig:this-sucks and \my_command are single words
autocmd FileType tex,plaintex,latex,text setlocal iskeyword+=- iskeyword+=\\

"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
" => Helpers
"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
" Map a normal mode key to one or more VS Code commands
function! s:Map(lhs, ...) abort
  let l:calls = map(copy(a:000), {_, cmd -> printf("call VSCodeCall('%s')", cmd)})
  execute 'nnoremap <silent>' a:lhs '<Cmd>' . join(l:calls, ' <Bar> ') . '<CR>'
endfunction

" Drop default mappings that would make shorter ones (gr, gc, Z) wait for timeoutlen
for s:lhs in ['grn', 'grr', 'gri', 'gra', 'grt', 'grx', 'gcc', 'ZZ', 'ZQ']
  execute 'silent! nunmap' s:lhs
endfor
silent! xunmap gra

"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
" => Motions
"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
" Wrapped lines only exist in VS Code, so j/k must reach the extension's gj/gk (hence nmap).
" Counts and macros use the plain motion.
nmap <expr> j v:count \|\| !empty(reg_recording() . reg_executing()) ? 'j' : 'gj'
nmap <expr> k v:count \|\| !empty(reg_recording() . reg_executing()) ? 'k' : 'gk'
" In the terminal, dj is dgj: it deletes up to the same column on the next line, so a single line from
" column 0. gj is linewise here because the extension turns wrap off, so force the motion with v.
onoremap <expr> j v:count ? 'j' : 'vj'
onoremap <expr> k v:count ? 'k' : 'vk'
nmap <Down> j
nmap <Up> k

" Center search results with the extension's zz (hence nmap)
nmap n nzz
nmap N Nzz
nmap * *zz
nmap # #zz
nmap g* g*zz
nmap g# g#zz

"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
" => Files and editors
"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
call s:Map('<C-s>',     'workbench.action.files.save')
call s:Map('<leader>w', 'workbench.action.files.save')
call s:Map('<leader>s', 'workbench.action.files.save')
call s:Map('<leader>x', 'workbench.action.files.save', 'workbench.action.closeActiveEditor')
" Unlike :q! in the terminal, VS Code asks before discarding unsaved changes
call s:Map('<leader>q', 'workbench.action.closeActiveEditor')
call s:Map('Q',         'workbench.action.closeActiveEditor')
call s:Map('H',         'workbench.action.previousEditor')
call s:Map('L',         'workbench.action.nextEditor')
call s:Map('<leader>6', 'workbench.action.quickOpenPreviousRecentlyUsedEditorInGroup',
      \                 'workbench.action.acceptSelectedQuickOpenItem')
call s:Map('<leader>o', 'workbench.action.navigateBack')
" Reload the window, which also restarts Neovim and the other extensions. Notify: there is no reply to wait for
nnoremap <silent><leader>r <Cmd>call VSCodeNotify('workbench.action.reloadWindow')<CR>
nnoremap <silent><leader>e <Cmd>call VSCodeExtensionNotify('open-file', $MYVIMRC, 0)<CR>
" VS Code's settings.json, like Cmd+,
call s:Map('<leader>,', 'workbench.action.openSettingsJson')

" Explorer (coc-explorer) and Zen mode
" The floating explorer is the local extension in float-explorer/ next to this file
call s:Map('<leader><space>', 'floatExplorer.toggle')
call s:Map('<leader>m', 'floatExplorer.toggleSide')
" Hide or show the activity bar and the sidebar, see lua/left_side.lua. keybindings.json has the same for
" when the focus is in the sidebar
nnoremap <silent><leader>b <Cmd>lua require('left_side').toggle()<CR>
call s:Map('<leader>B', 'workbench.action.showAllEditors')
call s:Map('Z',         'workbench.action.toggleZenMode')
call s:Map('<leader>z', 'workbench.action.toggleZenMode')

" Focus splits. <C-h/j/k/l> from the terminal config work too, and keybindings.json covers them
" outside the editor. There is no <leader>l here, it selects the light theme
call s:Map('<leader>h', 'workbench.action.focusLeftGroup')
call s:Map('<leader>j', 'workbench.action.focusBelowGroup')
call s:Map('<leader>k', 'workbench.action.focusAboveGroup')

" Dark and light theme, as chosen in VS Code's workbench.preferred{Dark,Light}ColorTheme settings
function! s:Theme(kind) abort
  call luaeval('require("vscode").update_config("workbench.colorTheme", require("vscode").get_config(_A), "global")',
        \ 'workbench.preferred' . a:kind . 'ColorTheme')
endfunction
nnoremap <silent><leader>d <Cmd>call <SID>Theme('Dark')<CR>
nnoremap <silent><leader>l <Cmd>call <SID>Theme('Light')<CR>

"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
" => Search (telescope)
"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
call s:Map('<C-p>', 'workbench.action.quickOpen')
nnoremap <silent><leader>ag <Cmd>call VSCodeNotify('workbench.action.findInFiles', {'query': expand('<cword>')})<CR>
nnoremap <silent><leader>Ag <Cmd>call VSCodeNotify('workbench.action.findInFiles', {'query': ''})<CR>

"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
" => Code (coc, neoformat, nerdcommenter)
"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
" gd, gD, gO and K come from the extension
call s:Map('gh',         'clangd.switchheadersource')
call s:Map('gy',         'editor.action.goToTypeDefinition')
call s:Map('gi',         'editor.action.goToImplementation')
call s:Map('gr',         'editor.action.goToReferences')
call s:Map('g[',         'editor.action.marker.prev')
call s:Map('g]',         'editor.action.marker.next')
call s:Map('<leader>g]', 'editor.action.marker.next')
call s:Map('<leader>R',  'editor.action.rename')
call s:Map('<leader>cf', 'editor.action.quickFix')
call s:Map('<leader>f',  'editor.action.formatDocument')
xnoremap <silent><leader>f <Cmd>call VSCodeNotify('editor.action.formatSelection')<CR>

nmap <silent>gc <Plug>NERDCommenterToggle<cr>
xmap <silent>gc <Plug>NERDCommenterToggle<cr>
