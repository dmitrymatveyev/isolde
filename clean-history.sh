#!/usr/bin/env bash
# Remove every line that mentions RDP_PASSWORD from the bash and zsh history
# files. Each changed file is backed up first, next to the original.
set -euo pipefail

pattern=RDP_PASSWORD
home=${HOME:?}
files=("$home/.bash_history" "$home/.zsh_history")
if [ -n "${ZDOTDIR:-}" ] && [ "$ZDOTDIR" != "$home" ]; then
  files+=("$ZDOTDIR/.zsh_history")
fi

for f in "${files[@]}"; do
  [ -f "$f" ] || continue
  count=$(LC_ALL=C grep -c -- "$pattern" "$f" || true)
  if [ "$count" = 0 ]; then
    echo "$f: nothing to remove"
    continue
  fi

  backup="$f.before-cleanup"
  cp -p "$f" "$backup"
  chmod 600 "$backup"

  # With HISTTIMEFORMAT set, bash writes a "#<timestamp>" line before each
  # command, so drop the timestamp along with the command it belongs to.
  tmp=$(mktemp "$f.XXXXXX")
  LC_ALL=C awk -v p="$pattern" '
    /^#[0-9]+$/ { if (ts != "") print ts; ts = $0; next }
    index($0, p) { ts = ""; next }
    { if (ts != "") { print ts; ts = "" } print }
    END { if (ts != "") print ts }
  ' "$f" > "$tmp"
  # Write back into the same file, so its owner and permissions stay the same.
  cat "$tmp" > "$f"
  rm -f "$tmp"

  echo "$f: removed $count line(s); backup at $backup"
done
