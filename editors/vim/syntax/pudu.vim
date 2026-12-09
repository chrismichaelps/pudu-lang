" Pudu syntax for Vim and Neovim: keywords, literals, comments, and attributes.
" The language server's semantic tokens refine this once it attaches.
if exists("b:current_syntax")
  finish
endif

syn keyword puduKeyword module import export as let var const mut fn async return
syn keyword puduKeyword if else match case for in while loop break continue
syn keyword puduKeyword type enum struct trait impl where await task spawn
syn keyword puduKeyword comptime macro unsafe with scope dynamic attribute derive derives
syn keyword puduKeyword template extends infer only without keyof typeof
syn keyword puduBoolean true false null

syn match puduType "\<[A-Z][A-Za-z0-9_]*\>"
syn match puduConstant "\<[A-Z][A-Z0-9_]\+\>"
syn match puduFunction "\%(\<fn\s\+\)\@<=[a-z_][A-Za-z0-9_]*"
syn match puduAttribute "@[a-z_][A-Za-z0-9_]*"

syn match puduNumber "\<\d[0-9_]*\%(\.\d[0-9_]*\)\=\%([eE][+-]\=\d\+\)\=\%(d\|f32\|f64\|[iu]\%(8\|16\|32\|64\|128\)\=\)\=\>"
syn match puduNumber "\<0[box][0-9a-fA-F_]\+\>"

" Braces nest as transparent regions so an interpolation ends at its own brace.
syn region puduBlock start="{" end="}" transparent fold
syn region puduString start=+"+ skip=+\\.+ end=+"+ contains=puduEscape,puduInterpolation,@Spell
syn region puduChar start=+'+ skip=+\\.+ end=+'+ contains=puduEscape
syn match puduEscape "\\." contained
syn region puduInterpolation matchgroup=puduInterpolationDelimiter start="{" end="}" contained contains=TOP

syn keyword puduTodo TODO FIXME XXX NOTE contained
syn match puduDocTag "@[A-Za-z][A-Za-z.]*" contained
syn region puduComment start="//" end="$" contains=puduTodo,@Spell
syn region puduDocComment start="///" end="$" contains=puduTodo,puduDocTag,@Spell
syn region puduComment start="/\*" end="\*/" contains=puduTodo,@Spell

hi def link puduKeyword Keyword
hi def link puduBoolean Boolean
hi def link puduType Type
hi def link puduConstant Constant
hi def link puduFunction Function
hi def link puduAttribute PreProc
hi def link puduNumber Number
hi def link puduString String
hi def link puduChar Character
hi def link puduEscape SpecialChar
hi def link puduInterpolationDelimiter Delimiter
hi def link puduTodo Todo
hi def link puduDocTag SpecialComment
hi def link puduComment Comment
hi def link puduDocComment SpecialComment

let b:current_syntax = "pudu"
