#!/usr/bin/env bash
# The people you share new projects with: one GitHub username per line, kept on
# this machine and never in a repo. new-project invites them when it creates a
# GitHub repo, unless the owner says no for that project.
#
# Usage:
#   bash collaborators.sh path                   print the list's file path
#   bash collaborators.sh list                   print the usernames
#   bash collaborators.sh add <username>         invite this person to new projects
#   bash collaborators.sh remove <username>      stop inviting them (existing access stays)
#   bash collaborators.sh invite <owner/repo>    invite everyone on the list, with write access
#   bash collaborators.sh accept                 accept pending invitations sent by people on the list
#
# Override the location with PROJECT_KIT_COLLABORATORS.
set -uo pipefail

file="${PROJECT_KIT_COLLABORATORS:-$HOME/.claude/project-kit/collaborators}"

names() { [ -f "$file" ] && grep -vE '^[[:space:]]*(#|$)' "$file" | tr -d ' \t\r'; return 0; }

# GitHub usernames: letters, digits and single hyphens, at most 39 characters.
check_name() {
  printf '%s' "$1" | grep -qE '^[A-Za-z0-9]([A-Za-z0-9-]{0,37}[A-Za-z0-9])?$' && return
  echo "not a GitHub username: $1" >&2; exit 1
}

case "${1:-}" in
  path) echo "$file" ;;
  list) names ;;
  add)
    name="${2:?username}"; check_name "$name"
    if names | grep -qixF -- "$name"; then echo "already on the list: $name"; exit 0; fi
    mkdir -p "$(dirname "$file")"
    [ -f "$file" ] || echo "# GitHub usernames invited to every new project (project-kit collaborators.sh)" > "$file"
    printf '%s\n' "$name" >> "$file"
    echo "added: $name"
    ;;
  remove)
    name="${2:?username}"; check_name "$name"
    if ! names | grep -qixF -- "$name"; then echo "not on the list: $name"; exit 0; fi
    tmp="$(mktemp)"
    grep -vixE -- "[[:space:]]*${name}[[:space:]]*" "$file" > "$tmp"
    cat "$tmp" > "$file"; rm -f "$tmp"
    echo "removed: $name (access to existing repos is unchanged)"
    ;;
  invite)
    repo="${2:?owner/repo}"
    printf '%s' "$repo" | grep -qE '^[A-Za-z0-9-]+/[A-Za-z0-9._-]+$' || { echo "expected owner/repo: $repo" >&2; exit 1; }
    people="$(names)"
    [ -n "$people" ] || { echo "no collaborators on the list"; exit 0; }
    failed=0
    while IFS= read -r name; do
      if out="$(gh api -X PUT "repos/$repo/collaborators/$name" -f permission=push 2>&1 </dev/null)"; then
        # GitHub answers with the invitation, or with nothing when they already have access.
        if [ -n "$out" ]; then echo "invited: $name to $repo"; else echo "already has access: $name to $repo"; fi
      else
        echo "FAILED: $name to $repo: $out" >&2; failed=1
      fi
    done <<<"$people"
    exit $failed
    ;;
  accept)
    people="$(names)"
    [ -n "$people" ] || { echo "no collaborators on the list"; exit 0; }
    pending="$(gh api --paginate user/repository_invitations --jq '.[] | select(.expired | not) | "\(.id) \(.inviter.login) \(.repository.full_name)"')" || exit 1
    failed=0; count=0
    while read -r id from repo; do
      [ -n "$id" ] || continue
      if ! grep -qixF -- "$from" <<<"$people"; then echo "left alone: $repo (from $from, not on the list)"; continue; fi
      if out="$(gh api -X PATCH "user/repository_invitations/$id" 2>&1 </dev/null)"; then
        echo "accepted: $repo (from $from)"; count=$((count + 1))
      else
        echo "FAILED: $repo (from $from): $out" >&2; failed=1
      fi
    done <<<"$pending"
    echo "$count accepted"
    exit $failed
    ;;
  *) sed -n '2,14p' "$0"; exit 1 ;;
esac
