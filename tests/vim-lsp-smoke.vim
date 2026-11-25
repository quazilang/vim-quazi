" Vim + vim-lsp smoke for an installed vim-quazi (tests/vim-install-smoke.sh).
" Runs after VimEnter so vim-lsp has enabled itself as it does for users:
" opens a Quazi project file, waits for the `quazi` server, requests hover
" through vim-lsp and exits 0 only when the server answered with contents.
let s:hover = v:null

function! s:fail(message) abort
  call writefile([a:message], $QUAZI_SMOKE_LOG, 'a')
  cquit 1
endfunction

function! s:wait(condition, milliseconds) abort
  let l:waited = 0
  while !eval(a:condition) && l:waited < a:milliseconds
    sleep 50m
    let l:waited += 50
  endwhile
  return eval(a:condition)
endfunction

function! s:on_hover(data) abort
  let s:hover = a:data
endfunction

function! s:run(timer) abort
  try
    let l:root = tempname()
    call mkdir(l:root, 'p')
    call writefile(['[package]', 'name = "vim-smoke"', 'version = "0.1.0"'], l:root . '/quazi.toml')
    call writefile(['fn main() void {', '    const answer: i32 = 42;', '    ret;', '}'], l:root . '/main.qz')
    execute 'edit' fnameescape(l:root . '/main.qz')
    if &filetype !=# 'quazi'
      call s:fail('filetype is "' . &filetype . '", expected quazi')
    endif
    if index(lsp#get_allowed_servers(), 'quazi') < 0
      call s:fail('vim-lsp does not offer the quazi server for this buffer')
    endif
    if !s:wait("lsp#get_server_status('quazi') ==# 'running'", 10000)
      call s:fail('quazi server status: ' . lsp#get_server_status('quazi'))
    endif
    call lsp#send_request('quazi', {
          \ 'method': 'textDocument/hover',
          \ 'params': {
          \   'textDocument': lsp#get_text_document_identifier(),
          \   'position': {'line': 1, 'character': 24},
          \ },
          \ 'on_notification': function('s:on_hover'),
          \ })
    if !s:wait('s:hover isnot v:null', 10000)
      call s:fail('no hover response')
    endif
    let l:result = get(get(s:hover, 'response', {}), 'result', v:null)
    if type(l:result) != v:t_dict || !has_key(l:result, 'contents')
      call s:fail('hover result lacks contents: ' . json_encode(s:hover.response))
    endif
    call delete(l:root, 'rf')
  catch
    call s:fail(v:exception . ' at ' . v:throwpoint)
  endtry
  call writefile(['PASS'], $QUAZI_SMOKE_LOG, 'a')
  qall!
endfunction

autocmd VimEnter * call timer_start(0, function('s:run'))
