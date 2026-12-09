" Indentation by bracket depth: one level after a line that opens a bracket,
" one level back for a line that starts by closing one.
if exists("b:did_indent")
  finish
endif
let b:did_indent = 1

setlocal indentexpr=PuduIndent(v:lnum)
setlocal indentkeys=0{,0},0),0],!^F,o,O
let b:undo_indent = "setlocal indentexpr< indentkeys<"

if exists("*PuduIndent")
  finish
endif

function! PuduIndent(lnum) abort
  let previous = prevnonblank(a:lnum - 1)
  if previous == 0
    return 0
  endif
  let before = substitute(getline(previous), '\s*//.*$', '', '')
  let indent = indent(previous)
  if before =~# '[{(\[]\s*$'
    let indent += shiftwidth()
  endif
  if getline(a:lnum) =~# '^\s*[})\]]'
    let indent -= shiftwidth()
  endif
  return max([indent, 0])
endfunction
