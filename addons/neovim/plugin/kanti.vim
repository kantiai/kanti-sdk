" Vim 8/9 fallback for Kanti Tiny offline text to speech
if has('nvim') || exists('g:loaded_kanti_tts_vim')
  finish
endif
let g:loaded_kanti_tts_vim = 1

let s:plugin_root = expand('<sfile>:p:h:h')
let g:kanti_cli = get(g:, 'kanti_cli', 'kanti-tts')
let g:kanti_seed = get(g:, 'kanti_seed', '0x5EED1234')
let s:kanti_job = v:null
let s:kanti_wav = ''

function! s:ResolveCli() abort
  if executable(g:kanti_cli)
    return g:kanti_cli
  endif
  let l:ext = (has('win32') || has('win64')) ? '.exe' : ''
  let l:cand = s:plugin_root . '/../core/native/build/kanti-tts' . l:ext
  if executable(l:cand)
    return l:cand
  endif
  return g:kanti_cli
endfunction

function! s:KantiStop() abort
  if exists('*job_stop') && type(s:kanti_job) == v:t_job
    silent! call job_stop(s:kanti_job)
  endif
  let s:kanti_job = v:null
  if !empty(s:kanti_wav) && filereadable(s:kanti_wav)
    silent! call delete(s:kanti_wav)
  endif
  let s:kanti_wav = ''
endfunction

function! s:KantiSpeak(text) abort
  let l:trimmed = trim(a:text)
  if empty(l:trimmed)
    echoerr 'KantiEmptyTextError: text to speak must not be empty'
    return
  endif
  call s:KantiStop()
  let l:wav = tempname() . '.wav'
  let s:kanti_wav = l:wav
  let l:cli = s:ResolveCli()
  let l:cmd = shellescape(l:cli) . ' --stdin -o ' . shellescape(l:wav) . ' --seed ' . g:kanti_seed
  call system(l:cmd, l:trimmed)
  if v:shell_error != 0
    silent! call delete(l:wav)
    echoerr 'KantiSynthesisError: ' . l:cli . ' exited with ' . v:shell_error
    return
  endif
  if has('win32') || has('win64')
    let l:esc = substitute(l:wav, "'", "''", 'g')
    let l:ps = "(New-Object System.Media.SoundPlayer '" . l:esc . "').PlaySync(); Remove-Item -Force -ErrorAction SilentlyContinue '" . l:esc . "'"
    if exists('*job_start')
      let s:kanti_job = job_start(['powershell', '-NoProfile', '-Command', l:ps])
    else
      call system('powershell -NoProfile -Command ' . shellescape(l:ps))
    endif
  else
    let l:player = has('mac') ? 'afplay' : (executable('paplay') ? 'paplay' : (executable('aplay') ? 'aplay -q' : (executable('pw-play') ? 'pw-play' : 'ffplay -nodisp -autoexit -loglevel quiet')))
    if exists('*job_start')
      let s:kanti_job = job_start(['/bin/sh', '-c', l:player . ' ' . shellescape(l:wav) . '; rm -f ' . shellescape(l:wav)])
    else
      call system(l:player . ' ' . shellescape(l:wav) . ' && rm -f ' . shellescape(l:wav))
    endif
  endif
endfunction

function! s:KantiReadError() abort
  let l:qf = getqflist()
  for l:item in l:qf
    if get(l:item, 'valid', 0)
      call s:KantiSpeak('Line ' . get(l:item, 'lnum', 0) . ': ' . get(l:item, 'text', ''))
      return
    endif
  endfor
  call s:KantiSpeak(getline('.'))
endfunction

command! -nargs=? -range KantiRead call s:KantiSpeak(<q-args> !=# '' ? <q-args> : join(getline(<line1>, <line2>), ' '))
command! KantiReadError call s:KantiReadError()
command! KantiStop call s:KantiStop()
