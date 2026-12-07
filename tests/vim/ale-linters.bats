#!/usr/bin/env bats

# Every linter our settings name for ALE is one the checked-out ALE defines,
# and none of them is an LSP linter while ALE's LSP support is switched off,
# so no configured linter is silently skipped. Each ftplugin's buffer-local
# list is checked with its filetype set; the late ale.vim sets no global
# list, which ale-values.bats asserts.
#
# Vim runs headless through helpers/vim.bash.

bats_load_library bats-support
bats_load_library bats-assert
load helpers/vim

##############################################################################
#-----------------------------------------------------------------------------
setup() {
  vim_fixture

  [[ -f $repo/.vim/pack/300-intellisense/start/ale/plugin/ale.vim ]] \
    || fail "ALE submodule is not checked out"
}

#-----------------------------------------------------------------------------
# start_vim SCRIPT - run Vim, source SCRIPT after startup, and load what it
# wrote to $report as $output.
start_vim() {
  local tmp="$BATS_TEST_TMPDIR"

  # Check FILETYPE NAMES reports each name ALE does not define for the
  # filetype as bad=, and each LSP linter, which ALE skips while
  # g:ale_disable_lsp is set, as lsp=. ALE matches a configured name against
  # a linter's name and its aliases, over the filetypes it resolves to.
  cat > "$tmp/check.vim" <<EOF
redir! > $report

function! Check(ft, names) abort
  let l:linters = ale#linter#GetAll(ale#linter#ResolveFiletype(a:ft))

  for l:name in a:names
    let l:found = filter(copy(l:linters),
    \ {_, l -> index([l.name] + l.aliases, l:name) >= 0})

    if empty(l:found)
      echo 'bad=' . a:ft . ':' . l:name

    elseif get(l:found[0], 'lsp', '') isnot# '' && g:ale_disable_lsp
      echo 'lsp=' . a:ft . ':' . l:name
    endif
  endfor

  echo 'checked=' . a:ft
endfunction
EOF

  cat "$1" >> "$tmp/check.vim"
  printf 'redir END\nqa!\n' >> "$tmp/check.vim"

  headless_vim -S "$tmp/check.vim" || true

  run cat "$report"
}

#-----------------------------------------------------------------------------
# assert_buffer_linters FILETYPE - set FILETYPE on an empty buffer and check
# the b:ale_linters our ftplugin for it leaves there.
assert_buffer_linters() {
  cat > "$BATS_TEST_TMPDIR/body.vim" <<EOF
set filetype=$1
for s:name in get(b:, 'ale_linters', [])
  echo 'linter=' . s:name
endfor
call Check('$1', get(b:, 'ale_linters', []))
EOF

  start_vim "$BATS_TEST_TMPDIR/body.vim"

  assert_line "checked=$1"
  refute_line --partial 'bad='
  refute_line --partial 'lsp='
}

##############################################################################
#-----------------------------------------------------------------------------
@test "the awk ftplugin names no linter ALE lacks" {
  assert_buffer_linters awk
  assert_line 'linter=gawk'
}

#-----------------------------------------------------------------------------
@test "the dockerfile ftplugin names no linter ALE lacks" {
  assert_buffer_linters dockerfile
  assert_line 'linter=hadolint'
}

#-----------------------------------------------------------------------------
@test "the hcl ftplugin names no linter ALE lacks" {
  assert_buffer_linters hcl
}

#-----------------------------------------------------------------------------
@test "the vim ftplugin names no linter ALE would skip" {
  assert_buffer_linters vim
  assert_line 'linter=vint'
}

#-----------------------------------------------------------------------------
@test "the ps1 ftplugin names no linter ALE lacks" {
  assert_buffer_linters ps1
  assert_line 'linter=powershell'
}

#-----------------------------------------------------------------------------
@test "the sql ftplugin names no linter ALE lacks" {
  assert_buffer_linters sql
  assert_line 'linter=sqlint'
}

#-----------------------------------------------------------------------------
# ALE names this linter systemd_analyze and takes systemd-analyze as an
# alias of it.
@test "the systemd ftplugin names no linter ALE lacks" {
  assert_buffer_linters systemd
  assert_line 'linter=systemd-analyze'
}

#-----------------------------------------------------------------------------
@test "the terraform ftplugin names no linter ALE lacks" {
  assert_buffer_linters terraform
  assert_line 'linter=tflint'
}

#-----------------------------------------------------------------------------
@test "the yaml ftplugin names no linter ALE lacks" {
  assert_buffer_linters yaml
  assert_line 'linter=yamllint'
}
