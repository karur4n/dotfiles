# Homebrew の vendor_conf.d も mise activate を実行するので、そちらを止める
set --global MISE_FISH_AUTO_ACTIVATE 0

# Claude Code など非インタラクティブシェルでも実行されるように if is-interactive を使わない
mise activate fish | source

set --export MISE_EXPERIMENTAL 1
