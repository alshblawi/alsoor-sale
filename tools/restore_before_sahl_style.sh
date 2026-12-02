#!/bin/sh
# Restores the design snapshotted before the Sahl Sale visual pass.
# A file changed again after that pass is left in place unless RESTORE_FORCE=1.
set -eu
root=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
backup="$root/tools/sahl_style_checkpoint"
manifest="$backup/MANIFEST"
force=${RESTORE_FORCE:-0}
if [ ! -f "$manifest" ]; then
  echo "Missing backup manifest: $manifest" >&2
  exit 1
fi
restored=0
skipped=0
while read -r path original current_hash; do
  [ -n "$path" ] || continue
  dest="$root/$path"
  src="$backup/$path"
  if [ ! -f "$src" ]; then
    echo "Missing backup copy: $path" >&2
    exit 1
  fi
  if [ -f "$dest" ]; then
    now=$(shasum -a 256 "$dest" | awk '{print $1}')
    if [ "$now" = "$original" ]; then
      echo "unchanged $path"
      continue
    fi
    if [ -n "$current_hash" ] && [ "$now" != "$current_hash" ] && [ "$force" != "1" ]; then
      echo "WARNING: $path differs from the Sahl-style version. Left in place. Set RESTORE_FORCE=1 to overwrite it."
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
