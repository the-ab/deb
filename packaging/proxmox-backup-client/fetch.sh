#!/bin/bash
set -euo pipefail
mkdir -p src
while read -r name commit; do
  test -n "$name" || continue
  work=$(mktemp -d)
  git clone --quiet --bare "https://git.proxmox.com/git/$name.git" "$work/upstream"
  test "$(git -C "$work/upstream" rev-parse "$commit^{commit}")" = "$commit"
  git -C "$work/upstream" log -1 --format="%H %cs %s" "$commit"
  mkdir "src/$name"
  git -C "$work/upstream" archive "$commit" | tar -xf - -C "src/$name"
  rm -rf -- "$work"
done <<'REVISIONS'
proxmox-backup bce28e9fd61111e422ce8c78da06405db5b387b1
proxmox cd1bb77a4bd944ee6af3877b954992e0ae0ff0b7
pxar 091a8a382d0d6fc71025351fb35c51b1f3b0074d
proxmox-fuse ac99ac97f7c2eb7ab9ee6ec3b41034e68b1eca7d
pathpatterns 5323cbe49ae5d592eb8a3fa2e215550e83dd7fba
REVISIONS
