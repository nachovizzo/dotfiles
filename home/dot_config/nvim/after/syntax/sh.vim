" Vim only knows the usual commands. This is any other one: the first word of a line, or after ; | & ( ! or a keyword
let s:keyword = '\%(\%(if\|then\|elif\|else\|fi\|for\|while\|until\|do\|done\|case\|esac\|in\|select\|function\|time\)\>\)'
let s:start = '\%(\\\n\s*\)\@<!\%(^\|[;|(!{]\|>\@<!&\|\<\%(if\|then\|elif\|else\|while\|until\|do\)\s\)\@<=\s*\zs'
execute 'syn match shCommand "' . s:start . s:keyword . '\@![[:alnum:]_./][[:alnum:]_./-]*\ze\%([[:space:];|&]\|$\)"'
for s:list in ['CommandSub', 'Case', 'Function', 'SubSh']
  execute 'syn cluster sh' . s:list . 'List add=shCommand'
endfor
