#!/usr/bin/env bash
# Install vim-lsp and this repository as Vim packages in an isolated home,
# start Vim in a pseudo-terminal with normal plugin loading (no vimrc) and `qz` only on PATH, and
# require a hover answer through vim-lsp (tests/vim-lsp-smoke.vim).
set -euo pipefail

: "${VIM_COMMAND:=vim}"
: "${QZ:=qz}"
: "${VIM_LSP_DIR:?set VIM_LSP_DIR to a vim-lsp checkout}"
repository_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
qz_path=$(type -P -- "$QZ")
work_dir=$(mktemp -d)
trap 'rm -rf -- "$work_dir"' EXIT

start_dir=$work_dir/.vim/pack/plugins/start
mkdir -p "$start_dir/vim-quazi" "$work_dir/bin"
cp -r --no-preserve=mode "$VIM_LSP_DIR" "$start_dir/vim-lsp"
git -C "$repository_dir" ls-files -z --cached --others --exclude-standard \
  | (cd "$repository_dir" && xargs -0 cp --parents -t "$start_dir/vim-quazi")
ln -s "$qz_path" "$work_dir/bin/qz"

log=$work_dir/result.log
status=0
# Vim needs a terminal to reach VimEnter; util-linux `script` provides one.
vim_command=$(printf '%q ' "$VIM_COMMAND" -N -u NORC -i NONE -X -S "$start_dir/vim-quazi/tests/vim-lsp-smoke.vim")
env -u QUAZI_LSP_COMMAND HOME="$work_dir" PATH="$work_dir/bin:$PATH" QUAZI_SMOKE_LOG="$log" TERM=xterm \
  timeout 60 script -qec "$vim_command" /dev/null </dev/null >/dev/null 2>&1 || status=$?
if [[ $status -ne 0 ]] || ! grep -qx PASS "$log" 2>/dev/null; then
  cat "$log" >&2 2>/dev/null || true
  printf 'Vim install smoke failed (status %s)\n' "$status" >&2
  exit 1
fi
printf 'PASS Vim + vim-lsp install smoke\n'
