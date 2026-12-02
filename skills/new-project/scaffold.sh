#!/usr/bin/env bash
# Copies the project-kit template into a project folder.
# Never overwrites: files that already exist are skipped and listed, so it is
# safe to run on an existing repo (adopt) as well as an empty folder (new).
#
# Usage: bash scaffold.sh <target-dir> <project-name>
set -euo pipefail

src="$(cd "$(dirname "$0")/template" && pwd)"
target="${1:?usage: scaffold.sh <target-dir> <project-name>}"
name="${2:?usage: scaffold.sh <target-dir> <project-name>}"
today="$(date +%Y-%m-%d)"

mkdir -p "$target"
target="$(cd "$target" && pwd)"

created=() skipped=()
while IFS= read -r -d '' file; do
  rel="${file#"$src"/}"
  dest_rel="$rel"
  [ "$rel" = "gitignore" ] && dest_rel=".gitignore"
  dest="$target/$dest_rel"
  if [ -e "$dest" ]; then
    skipped+=("$dest_rel")
    continue
  fi
  mkdir -p "$(dirname "$dest")"
  # Fill the two placeholders the template uses; everything else is filled in at bootstrap.
  sed -e "s/{{PROJECT_NAME}}/$(printf '%s' "$name" | sed 's/[\/&]/\\&/g')/g" \
      -e "s/{{DATE}}/$today/g" "$file" > "$dest"
  case "$dest" in *.sh) chmod +x "$dest" ;; esac
  created+=("$dest_rel")
done < <(find "$src" -type f -print0 | sort -z)

echo "project-kit scaffold → $target"
echo "created (${#created[@]}):"
printf '  %s\n' "${created[@]}"
if [ ${#skipped[@]} -gt 0 ]; then
  echo "skipped, already exist (${#skipped[@]}): merge by hand where it matters"
  printf '  %s\n' "${skipped[@]}"
fi
