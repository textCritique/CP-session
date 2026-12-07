#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  printf 'Usage: %s [commit-message] [remote]\n' "${0##*/}" >&2
}

if (( $# > 2 )); then
  usage
  exit 2
fi

commit_message=${1:-"Update repository"}
requested_remote=${2:-}
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

if ! repo_root=$(git -C "$script_dir" rev-parse --show-toplevel 2>/dev/null); then
  printf 'Error: %s is not inside a Git repository.\n' "$script_dir" >&2
  exit 1
fi
cd "$repo_root"

if ! branch=$(git symbolic-ref --quiet --short HEAD); then
  printf 'Error: cannot push from a detached HEAD; check out a branch first.\n' >&2
  exit 1
fi

configured_remote=$(git config --get "branch.${branch}.remote" || :)
configured_merge=$(git config --get "branch.${branch}.merge" || :)

if [[ -n "$requested_remote" ]]; then
  remote=$requested_remote
  destination_branch=$branch
elif [[ -n "$configured_remote" && "$configured_remote" != "." ]] \
  && git remote get-url "$configured_remote" >/dev/null 2>&1; then
  remote=$configured_remote
  if [[ "$configured_merge" == refs/heads/* ]]; then
    destination_branch=${configured_merge#refs/heads/}
  else
    destination_branch=$branch
  fi
else
  remote=origin
  destination_branch=$branch
fi

if ! git remote get-url "$remote" >/dev/null 2>&1; then
  printf 'Error: Git remote "%s" is not configured.\n' "$remote" >&2
  exit 1
fi

git add --all

if git diff --cached --quiet; then
  printf 'No changes to commit.\n'
else
  git commit -m "$commit_message"
fi

printf 'Pushing %s to %s/%s...\n' "$branch" "$remote" "$destination_branch"
git push --set-upstream "$remote" "HEAD:refs/heads/$destination_branch"
