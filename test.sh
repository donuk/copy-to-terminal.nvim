#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/nvim"

# Keep the user's config out of the test runtime so packer/plugin scripts don't
# install keymaps behind the test's back.
isolated=(
  nvim -u NORC
  --cmd "set rtp-=$config_dir"
  --cmd "set rtp-=$config_dir/after"
  --cmd "set rtp+=$PWD"
)

case "${1:-}" in
  --quit)
    "${isolated[@]}" -c "doautocmd VimEnter" -c "lua vim.defer_fn(function() vim.cmd('qa') end, 1000)"
    ;;
  --test)
    "${isolated[@]}" --headless \
      -c "lua local ok, err = pcall(dofile, 'tests/run.lua'); if not ok then vim.api.nvim_err_writeln(err); vim.cmd('cquit 1') end" \
      -c "qa!"
    ;;
  *)
    "${isolated[@]}" "$@"
    ;;
esac
