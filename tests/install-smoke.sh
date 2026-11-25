#!/usr/bin/env bash
# Install this repository as a Neovim package in isolated XDG directories,
# start Neovim with its normal plugin loading (no init file) and `qz` only on
# PATH, and run the hover smoke against the installed plugin.
set -euo pipefail

: "${NVIM:=nvim}"
: "${QZ:=qz}"
repository_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
qz_path=$(type -P -- "$QZ")
work_dir=$(mktemp -d)
trap 'rm -rf -- "$work_dir"' EXIT

package_dir=$work_dir/data/nvim/site/pack/quazi/start/vim-quazi
mkdir -p "$package_dir" "$work_dir/bin"
git -C "$repository_dir" ls-files -z --cached --others --exclude-standard \
  | (cd "$repository_dir" && xargs -0 cp --parents -t "$package_dir")
ln -s "$qz_path" "$work_dir/bin/qz"

cd "$work_dir"
env -u QUAZI_LSP_COMMAND \
  HOME="$work_dir" XDG_CONFIG_HOME="$work_dir/config" XDG_DATA_HOME="$work_dir/data" \
  XDG_STATE_HOME="$work_dir/state" XDG_CACHE_HOME="$work_dir/cache" \
  NVIM_LOG_FILE="$work_dir/nvim.log" PATH="$work_dir/bin:$PATH" QUAZI_SMOKE_INSTALLED=1 \
  "$NVIM" --headless -u NORC -i NONE \
  -l "$package_dir/tests/lsp-smoke.lua"
printf 'PASS Neovim install smoke\n'
