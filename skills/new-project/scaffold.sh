#!/usr/bin/env bash
# Copies the project-kit template into a project folder.
# Never overwrites: files that already exist are skipped and listed, so it is
# safe to run on an existing repo (adopt) as well as an empty folder (new).
#
# Usage: bash scaffold.sh <target-dir> <project-name> [project-code]
#   project-code: the first part of task IDs, such as APP in APP-PAY-05. Without it, one is made
#   from the name. Either way, no other registered project may use it.
set -euo pipefail

src="$(cd "$(dirname "$0")/template" && pwd)"
target="${1:?usage: scaffold.sh <target-dir> <project-name>}"
name="${2:?usage: scaffold.sh <target-dir> <project-name>}"
today="$(date +%Y-%m-%d)"

mkdir -p "$target"
target="$(cd "$target" && pwd)"

codes="$(dirname "$0")/project-code.sh"
# A project that already has a code keeps it.
own="$(bash "$codes" of "$target")"
[ -z "$own" ] || [ -z "${3:-}" ] || [ "$3" = "$own" ] || { echo "scaffold: this project's code is already $own (docs/tracker.md)" >&2; exit 2; }
code="${3:-${own:-$(bash "$codes" suggest "$name" "$target")}}"
[[ "$code" =~ ^[A-Z][A-Z0-9]+$ ]] || { echo "scaffold: a project code is two or more capital letters, such as APP (got: $code)" >&2; exit 2; }
other="$(bash "$codes" used "$target" | awk -F'\t' -v c="$code" '$1 == c { print $2; exit }')"
[ -z "$other" ] || { echo "scaffold: the project code $code is already used by $other" >&2; exit 2; }

# A project that is already on the kit gets no version stamp here: this script only adds
# missing files. The update-project skill brings it up to date and stamps it.
on_kit=0; [ -e "$target/context/SESSION-HANDOFF.md" ] && on_kit=1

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
  # Fill the three placeholders the template uses; everything else is filled in at bootstrap.
  sed -e "s/{{PROJECT_NAME}}/$(printf '%s' "$name" | sed 's/[\/&]/\\&/g')/g" \
      -e "s/{{PROJECT_CODE}}/$code/g" \
      -e "s/{{DATE}}/$today/g" "$file" > "$dest"
  case "$dest" in *.sh) chmod +x "$dest" ;; esac
  created+=("$dest_rel")
done < <(find "$src" -type f -print0 | sort -z)

version="$(sed -n 's/^ *"version": *"\([^"]*\)".*/\1/p' "$src/../../../.claude-plugin/plugin.json" 2>/dev/null | head -n 1)"
if [ $on_kit -eq 0 ] && [ -n "$version" ] && [ ! -e "$target/.project-kit" ]; then
  printf '%s\nversion: %s\nname: %s\nupdated: %s\n' \
    "# Written by the project kit; its update command reads this file. Commit it, don't edit it." \
    "$version" "$name" "$today" > "$target/.project-kit"
  created+=(".project-kit")
fi

echo "project-kit scaffold → $target"
[ $on_kit -eq 1 ] || echo "project code: $code (task IDs look like $code-FND-01)"
echo "created (${#created[@]}):"
[ ${#created[@]} -eq 0 ] || printf '  %s\n' "${created[@]}"
if [ $on_kit -eq 1 ]; then
  echo "this project was already on the kit: use the update-project skill to update the files it has"
fi
if [ ${#skipped[@]} -gt 0 ]; then
  echo "skipped, already exist (${#skipped[@]}): merge by hand where it matters"
  printf '  %s\n' "${skipped[@]}"
fi
