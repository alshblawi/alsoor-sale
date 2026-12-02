#!/bin/sh
# Restores the blue theme snapshotted before the white theme.
# A file changed again after the white theme is left in place
# unless RESTORE_FORCE=1 is set, so later unrelated edits are kept.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
backup="$root/tools/blue_theme_checkpoint"
manifest="$backup/MANIFEST"
force=${RESTORE_FORCE:-0}
if [ ! -f "$manifest" ]; then
  echo "Missing backup manifest: $manifest" >&2
  exit 1
fi
restored=0
skipped=0
while read -r path original white; do
  [ -n "$path" ] || continue
  dest="$root/$path"
  src="$backup/$path"
  if [ ! -f "$src" ]; then
    echo "Missing backup copy: $path" >&2
    exit 1
  fi
  if [ -f "$dest" ]; then
    current=$(shasum -a 256 "$dest" | awk '{print $1}')
    if [ "$current" = "$original" ]; then
      echo "unchanged $path"
      continue
    fi
    if [ "$current" != "$white" ] && [ "$force" != "1" ]; then
      echo "WARNING: $path differs from the white theme. Left in place. Set RESTORE_FORCE=1 to overwrite it."
      skipped=$((skipped + 1))
      continue
    fi
  elif [ "$force" != "1" ]; then
    echo "WARNING: $path is missing. Not recreated. Set RESTORE_FORCE=1 to restore it."
    skipped=$((skipped + 1))
    continue
  fi
  mkdir -p "$(dirname "$dest")"
  cp "$src" "$dest"
  check=$(shasum -a 256 "$dest" | awk '{print $1}')
  if [ "$check" != "$original" ]; then
    echo "Restore check failed: $path" >&2
    exit 1
  fi
  echo "restored $path"
  restored=$((restored + 1))
done < "$manifest"
echo "restored $restored, left in place $skipped"
