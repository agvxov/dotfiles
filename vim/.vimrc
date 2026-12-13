" -------------
" ### LOOKS ###
" -------------
    set title
    set iconstring=Vim

    set listchars=tab:<·>,eol:¬,space:·,nbsp:⎵

    filetype on

    syntax on

    set nowrap          "do not wrap lines not fitting the screen
    set sidescroll=1    "do not jump half a screens whenever manuvering a line not fitting the screen

    set display=uhex    "display hex chats as <[hex]> instead of ^C and ~C

    set laststatus=2    "display status bar
    set ruler
    "set statusline+=%l,%c%V%=%P

    set visualbell      "flash instead of beeping

    "autocmd InsertEnter * silent !echo -ne "\e[1 q"
    "autocmd InsertLeave * silent !echo -ne "\e[0 q"
    let &t_VS = "\e[0 q"
    let &t_SI = "\e[1 q"
    let &t_EI = "\e[0 q"

    set showmatch       "highlight pair of paranthesies
    set hlsearch        "highlight search
    set wildmenu        "visual command auto complete
    set pumheight=10

    set nostartofline   "Do not jump to first char of line when scolling

    set colorcolumn=100 " visual pseudo-margin on the right

    "colorscheme knight
    colorscheme slate
    " i have this problem where open and closed parens are
    " hard to distinguish when hovered
    " context:
    "   set showmatch
    "   hi MatchParen ctermfg=black ctermbg=yellow cterm=NONE
    " the on im hovering is blue for some reason

    set signcolumn=no

    set shortmess-=S    "show match count on search

    " Force standalone TODO markers into group 'Todo' across all active syntaxes
    augroup UniversalTodoSyntax
        autocmd!
        autocmd Syntax * syntax keyword Todo XXX TODO FIXME containedin=ALL
    augroup END

" --------------------
" ### EASSE_OF_USE ###
" --------------------
    set backspace=2

    set undofile
    if isdirectory("/home/anon/")
        set undodir=/home/anon/stow/.cache/
        set directory=/home/anon/stow/.cache/
        set backupdir=/home/anon/stow/.cache/
    else
        set undodir=/tmp/
        set directory=/tmp/
        set backupdir=/tmp/
    endif

    set autoindent

    set ignorecase      "ignore case in searches
    set smartcase       "override ignorecase when upper case letters are used in the search
    set wildignorecase  "ignore case when auto completing file and directory names (does not to shells)

    set autoread        "chech for external changes in the file

    set autochdir

    set confirm         "when quiting an unsaved filed, do not fail, instead ask back whether the buffer shall be saved, not saved, or cancel the operation

    set mouse=a
    nnoremap <LeftMouse> <nop>

    set keywordprg=:call\ ContextualMan()\ \"   " better 'K' help

    set suffixes+=.info,.aux,.log,.dvi,.bbl,.out,.o,.lo,.obj    " ignore on completion

    set foldopen-=hor " do not unfold on horizontal movement

    " always respect # pragma region
    set foldmarker=#pragma\ region,#pragma\ endregion
    set foldmethod=marker

    " tabs/spaces
    set tabstop=4
    set shiftwidth=4
    set expandtab
    set softtabstop=4

" -----------------
" ### Functions ###
" -----------------
    function ContextualMan()
        let word = expand('<cword>')

        if &filetype == "vim"
            :help word
            return
        endif

        execute ":silent !" . "doc.pl " . &filetype . " " . word
        redraw!
    endfunction

    function! ToUnicodeMathNotation(range)
        let superscript_table = {'\^0': '⁰', '\^1': '¹', '\^2': '²', '\^3': '³', '\^4': '⁴', '\^5': '⁵', '\^6': '⁶', '\^7': '⁷', '\^8': '⁸', '\^9': '⁹'}
        let subscript_table = {'ˇ0': '₀', 'ˇ1': '₁', 'ˇ2': '₂', 'ˇ3': '₃', 'ˇ4': '₄', 'ˇ5': '₅', 'ˇ6': '₆', 'ˇ7': '₇', 'ˇ8': '₈', 'ˇ9': '₉'}
        let replace_table = extend(superscript_table, subscript_table)
        for [key, value] in items(replace_table)
            execute ":" . a:range . "s/" . key . "/" . value . "/g"
        endfor
    endfunction

    function! Signcolumn_toggle()
        if &signcolumn == 'no'
            set signcolumn=yes
        elseif &signcolumn == 'yes'
            set signcolumn=no
        endif
    endfunction

    function! Drawit_toggle()
        if !exists("s:drawit_boolean")
            let s:drawit_boolean = 0
        endif
        if s:drawit_boolean
            DIstop
            let s:drawit_boolean = 0
        else
            DIstart
            let s:drawit_boolean = 1
        endif
    endfunction

    function! Spell_toggle()
        if !exists("s:spell_boolean")
            let s:spell_boolean = 0
        endif
        if s:spell_boolean
            set nospell
            let s:spell_boolean = 0
        else
            set spell spelllang=en_us
            let s:spell_boolean = 1
        endif
    endfunction

    function! Decancer() abort
        " Preserve viewport, cursor position, and search history
        let l:view = winsaveview()
        let l:search_reg = @/

        :retab
    
        :%s/\n{\s*\(.*\)/ {\r    \1/e
        :%s/\n\W*{/ {/e
    
        :%s/override /override\r/e
        :%s/static inline\s*/static inline\r/e
        :%s/static\s\+\ze\%(.*[)}]\)\@=/static\r/e
        :%s/\(for|while|if\)(/\1 (/e

        :%s/char \*\(\w\)/char * \1/e

        :%s/^\(\s*\)\(if\|for\|while\) (\(.*\)) return \(.*\);/\1\2 (\3) {\r\1    return \4;\r\1}/e
    
        if &filetype =~# '^\%(cpp\|hpp\|cxx\)$'
            :%s/^\s*\(public\|protected\|private\):/  \1:/e
            :%s/^\s*\(public\|protected\|private\)\%(\s\+slots\)\?:/  \1\2:/e
            :%s/^\s*signals:/  signals:/e
            :%s/\>&/ &/ge
        endif
    
        if &filetype =~# '^\%(cs\|java\)$'
            :%s/\<\(public\|protected\|private\)\s\+/\1\r/e
        endif
    
        let @/ = l:search_reg
        call winrestview(l:view)
    endfunction

    function! GitBlame()
      let l:filename    = expand('%')
      let l:line_number = line('.')
      execute 'silent !git blame -L ' . l:line_number . ',' . l:line_number . ' ' . l:filename
      redraw!
    endfunction

    function! AlignEquals() range
        execute a:firstline . ',' . a:lastline . '!align-equals.pl'
    endfunction
    
" --------------
" ### REMAPS ###
" --------------
"   Wrapped_line_navigation:
        nnoremap j gj
        nnoremap k gk
        vnoremap j gj
        vnoremap k gk

"   Diff_mode:
        if &diff
            map <C-p>   :diffput<CR>
            map <C-n>   :diffget<CR>
        endif

"   Complete_on_tab:
        inoremap <expr> <TAB> pumvisible() ? "<C-y>" : "<TAB>"
        inoremap <expr> <CR>  pumvisible() ? "\<C-g>u\<CR>" : "\<C-g>u\<CR>"
        inoremap <expr> <C-j> pumvisible() ? "\<C-N>" : "<C-j>"
        inoremap <expr> <C-k> pumvisible() ? "\<C-P>" : "<C-k>"
        inoremap <S-Tab> <C-N>

"   Function_keys:
        " ### Visibility island
          " F1: toggle whitespace visibility
          map <F1>  :set invlist<CR>
          " F2: toggle visible line numbers
          map <F2>  :set nu!<CR>
          " F3: toggle sign column
          map <F3>  :call Signcolumn_toggle()<CR>
          " F4: unhighligh highlighted text
          map <F4>  :noh<CR>

        " ### Feature island
          " F5: Display Turbo Menu
          map <F5>  :call quickui#menu#open()<CR>
          " F6: compile with bake
          map <f6>  :!bake %:p<CR>
          " F7:
          map <f7>  :!dos2unix --follow-symlink %:p<CR><CR>
          " F8
            noremap <F11> <Nop>

        " ### Call once in a while island
          " F9: copy file contents to clipboard
          map <F9>  miggVG"+y'izz
          " F10:
          map <F10> :let @+ = substitute(system('wslpath -w ' . shellescape(resolve(expand('%:p')))), '\n$', '', '')<CR><CR>
          " F11:
            noremap <F11> <Nop>
          " F12: reload file
          map <F12> :e!<CR>

"   Tagbar_plugin:
        nmap <C-W>m :TagbarToggle<CR>

"   Misc:
        nnoremap gb :call GitBlame()<CR>
        xnoremap <silent> ge :call AlignEquals()<CR>

"------------------
" ### VARIABLES ###
"------------------
    let g:hitags_events        = ["BufWrite"]
    let g:sigs_events          = ["BufWrite"]
    let g:hitags_cpreprocessor = "fcpp"

    let g:errtags_events = ["BufEnter", "BufWrite"]

" -------------
" ### NETRW ###
" -------------
    let g:netrw_keepdir = 0
    let g:netrw_banner = 0
    "let g:netrw_browse_split = 2
    let g:netrw_liststyle = 3

" ---------------
" ### QUICKUI ###
" ---------------
call popup_dictionary#register('escape',
    \ ['red',      'green',    'yellow',   'blue',     'magenta',  'cyan',     'black',    'white',    'bold',    'italics',  'normal',  'reverse'],
    \ ['\033[31m', '\033[32m', '\033[33m', '\033[34m', '\033[35m', '\033[36m', '\033[30m', '\033[37m', '\033[1m', '\033[3m',  '\033[0m', '\033[7m']
\ )

call popup_dictionary#register('make',
    \ ['target', 'star', 'first pre.', 'all new pre.', 'all pre.', 'uniq all pre.', 'basename target'],
    \ ['$@',     '$%',   '$<',         '$?',           '$+',       '$^',            '$*']
\ )

call quickui#menu#install('&Edit', [
            \ [ '&Drawit', ':call Drawit_toggle()'],
            \ [ '&Expandtab', ':set expandtab!'],
            \ [ '&Brace unf*', ':%s/\n\s*{/ {/g'],
            \ ])
call quickui#menu#install('&View', [
            \ [ '&Spell', ':call Spell_toggle()'],
            \ [ '&Netrw', ':Lex'],
            \ [ '&Diff',  ':diffthis'],
            \ ])
call quickui#menu#install('&Modify', [
            \ [ '&Remove trailing', ':%s/\s\+$//g'],
            \ [ '&Retab', ':retab!'],
            \ [ 'De&cancer', ':call Decancer()'],
            \ [ 'Align&Equals', ':call AlignEquals()'],
            \ ])
call quickui#menu#install('&Development', [
            \ [ '&Ascii Escape', ':ShowDictionary escape'],
            \ [ '&Make special', ':ShowDictionary make'],
            \ ])
"\ [ '&Symbol map',   ':TagbarToggle', '<C-W>m'],

" ------------
" ### TMUX ###
" ------------
function! Fname()
    if expand("%:t") != ""
        return expand("%:t")
    else
        return "vim"
    endif
endfunction

if exists('$TMUX')
    autocmd BufEnter * call system('tmux rename-window ' . Fname())
    autocmd VimLeave * call system('sh -c "sleep 1 && tmux setw automatic-rename" & disown')
    autocmd BufEnter * let &titlestring = expand("%:t")
    "set title          " already called
endif

" ---------------------
" ### Small plugins ###
" ---------------------
" colorize color codes
set termguicolors
"let g:Hexokinase_highlighters = [ 'backgroundfull' ]
"let g:Hexokinase_ftEnabled    = ['txt', 'cdd', 'md', 'css', 'html', 'javascript']

" Open interactive oldfiles buffer
nnoremap go :BrowseOldfiles<CR>

" Register the source
call asyncomplete#register_source(asyncomplete#sources#anon#get_source_options({
    \ 'name': 'anon',
    \ 'allowlist': ['*'],
    \ 'completor': function('asyncomplete#sources#anon#completor'),
    \ }))

" ------------------


set formatoptions-=cro

:command Pufka e /home/anon/Master/pufka/pufka.cdd
:command Gateway e /home/anon/Master/gateway/gateway.cdd

" XXX this guard is fucked, because the wrapper will always be present
if executable('shellcheck')
    autocmd FileType sh autocmd BufWritePost <buffer> call job_start(['shellcheck', expand('%:p')])
endif

command! -range FormatTable <line1>,<line2>!align-md-table.pl

" TEMP:
highlight DiffChange ctermbg=3

" AI notes:
"  <C-W>v<C-W>l
"  :new
"  :windo diffthis
