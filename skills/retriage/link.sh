#!/usr/bin/env bash
# Links issues in the current repo (or $REPO, owner/name), per CONVENTIONS.md.
#
#   link.sh block   <issue> <blocker>...   <issue> is blocked by each <blocker>
#   link.sh unblock <issue> <blocker>...   removes those links
#   link.sh sub     <epic>  <child>...     each <child> becomes a sub-issue of <epic>
#
# A mission's tickets are linked with block: `link.sh block <mission> <ticket>...`.
set -euo pipefail

repo=${REPO:-$(gh repo view --json nameWithOwner -q .nameWithOwner)}
id() { gh issue view "$1" -R "$repo" --json id -q .id; }

[ $# -ge 3 ] || { sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
op=$1 target=$2
shift 2
tid=$(id "$target")
for other in "$@"; do
  oid=$(id "$other")
  case $op in
    block)   m='addBlockedBy(input:{issueId:$a,blockingIssueId:$b})' ;;
    unblock) m='removeBlockedBy(input:{issueId:$a,blockingIssueId:$b})' ;;
    sub)     m='addSubIssue(input:{issueId:$a,subIssueId:$b})' ;;
    *) echo "unknown op: $op" >&2; exit 2 ;;
  esac
  gh api graphql -f query="mutation(\$a:ID!,\$b:ID!){$m{clientMutationId}}" -f a="$tid" -f b="$oid" >/dev/null
  echo "#$target $op #$other"
done
