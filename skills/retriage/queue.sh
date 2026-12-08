#!/usr/bin/env bash
# The priority queue for the current repo (or $REPO, owner/name), per CONVENTIONS.md: the active
# mission's progress and last exercise, what's next, what's blocked, and hygiene findings.
#
#   queue.sh            the report, over every active mission
#   queue.sh --json     the raw open issues with labels and links, for a retriage table
#
# MISSION=<number or mission_<slug> label> narrows "Next" and "Blocked" to that one mission, which
# is how a worktree dedicated to one mission asks for its own queue. Several missions may be active
# at once (one per worktree); the P1 cap of 5 applies per active mission.
#
# QUEUE_ISSUES=<file> reports on that --json output instead of fetching (for testing the report).
set -euo pipefail

repo=${REPO:-$(gh repo view --json nameWithOwner -q .nameWithOwner)}
owner=${repo%/*} name=${repo#*/}

query='query($owner:String!,$name:String!,$after:String){repository(owner:$owner,name:$name){
  issues(states:OPEN,first:100,after:$after,orderBy:{field:CREATED_AT,direction:ASC}){
    pageInfo{hasNextPage endCursor}
    nodes{number title body createdAt milestone{title}
      labels(first:30){nodes{name}}
      blockedBy(first:100){nodes{number state title repository{nameWithOwner}}}
      blocking(first:100){nodes{number state repository{nameWithOwner}}}
      parent{number}
      subIssues(first:1){totalCount}}}}}'

if [ -n "${QUEUE_ISSUES:-}" ]; then
  issues=$(cat "$QUEUE_ISSUES")
else
all='[]' after=null
while :; do
  if [ "$after" = null ]; then
    page=$(gh api graphql -f query="$query" -f owner="$owner" -f name="$name")
  else
    page=$(gh api graphql -f query="$query" -f owner="$owner" -f name="$name" -f after="$after")
  fi
  all=$(jq -c --argjson a "$all" '$a + .data.repository.issues.nodes' <<<"$page")
  [ "$(jq -r .data.repository.issues.pageInfo.hasNextPage <<<"$page")" = true ] || break
  after=$(jq -r .data.repository.issues.pageInfo.endCursor <<<"$page")
done

issues=$(jq -c --arg repo "$repo" '[.[] | {
    n: .number, title, created: .createdAt, milestone: (.milestone.title // null),
    labels: [.labels.nodes[].name],
    blockedBy: [.blockedBy.nodes[] | {n: (if .repository.nameWithOwner == $repo then .number else "\(.repository.nameWithOwner)#\(.number)" end), state, title}],
    blocking: [.blocking.nodes[] | select(.state == "OPEN" and .repository.nameWithOwner == $repo) | .number],
    parent: (.parent.number // null), children: .subIssues.totalCount,
    later: ((.body // "") | (split("\n## Later")[1] // "") | (split("\n## ")[0] // "") | [scan("(?m)^- #[0-9]+")] | length)
  } | . + {
    prio: ([.labels[] | select(test("^P[0-3]$"))] | first // null),
    mission: (.labels | index("mission") != null),
    active: (.labels | index("mission:active") != null),
    waiting: (.labels | index("waiting") != null),
    inprogress: (.labels | index("in-progress") != null),
    epic: (.labels | index("epic") != null),
    openBlockers: [.blockedBy[] | select(.state == "OPEN") | .n]
  }]' <<<"$all")
fi

if [ "${1:-}" = --json ]; then
  jq . <<<"$issues"
  exit 0
fi

jq -r '
  def rank: {"P0":0,"P1":1,"P2":2,"P3":3}[.prio // "x"] // 4;
  def line: "  #\(.n) [\(.prio // "no P")] \(.title)" + (if (.blocking | length) > 0 then "  (unblocks \(.blocking | length))" else "" end);
  def work: map(select((.mission or .epic or .waiting or .inprogress) | not));
  def ready: work | map(select(.openBlockers | length == 0));
  def order: sort_by([rank, -(.blocking | length), .n]);
  . as $all
  | ($all | map(select(.mission))) as $missions
  | ($missions | map(select(.active))) as $active
  | ($missions | map(.n)) as $mids
  | (if $focus == "" then $active
     elif ($focus | test("^[0-9]+$")) then $active | map(select(.n == ($focus | tonumber)))
     else $active | map(select(.labels | index($focus) != null)) end) as $focused
  | ($focused | map(.n)) as $aids
  | "Missions: \($missions | length) open, \($active | length) active",
    (if $focus != "" and ($focused | length) == 0 then "  MISSION=\($focus) matches no active mission" else empty end),
    ( $focused[] | . as $m
      | ($m.blockedBy | length) as $total
      | ($m.blockedBy | map(select(.state == "CLOSED")) | length) as $closed
      | "", "ACTIVE  #\($m.n) \($m.title)  [\($closed)/\($total) tickets closed" + (if ($m.later // 0) > 0 then ", \($m.later) later" else "" end) + "]",
        ( $m.blockedBy | map(select(.state == "OPEN" and (.n | type) == "string"))
          | if length > 0 then "  in other repos: " + (map("\(.n) \(.title)") | join("; ")) else empty end ) ),
    "",
    "Next (P0 anywhere, then the active mission(s) above, by priority, unblocks, age):",
    ( [ ($all | ready | map(select(.prio == "P0"))),
        ($all | ready | map(select([.blocking[] | IN($aids[])] | any))) ]
      | add | unique_by(.n) | order | if length == 0 then "  (nothing ready)" else (.[] | line) end ),
    "",
    "In progress elsewhere (left out of every list here):",
    ( $all | map(select(.inprogress)) | order
      | if length == 0 then "  (none)" else (.[] | line) end ),
    "",
    "Blocked on the active mission (waiting on):",
    ( $all | work | map(select(([.blocking[] | IN($aids[])] | any) and (.openBlockers | length > 0))) | order
      | if length == 0 then "  (none)" else (.[] | line + "  <- " + (.openBlockers | map("#\(.)") | join(", "))) end ),
    "",
    "Other missions:",
    ( $missions | map(select(.n | IN($aids[]) | not))
      | if length == 0 then "  (none)" else (.[] | . as $m
          | ($all | ready | map(select([.blocking[] | . == $m.n] | any)) | order | first) as $next
          | "  #\($m.n) \($m.title)  [\($m.blockedBy | map(select(.state == "CLOSED")) | length)/\($m.blockedBy | length)]" + (if ($m.later // 0) > 0 then "  later: \($m.later)" else "" end)
            + (if $next then "  next ready: #\($next.n)" else "" end)) end ),
    "",
    "Ready, off-mission (only if the user picks it):",
    ( $all | ready | map(select(.prio != "P0" and (([.blocking[] | IN($mids[])] | any) | not))) | order | .[:10]
      | if length == 0 then "  (none)" else (.[] | line) end ),
    "",
    "Hygiene:",
    ( if ($active | length) == 0 then "  0 active missions (want at least 1)" else empty end ),
    ( $active[] | . as $m | ($all | map(select(.prio == "P1" and ([.blocking[] | . == $m.n] | any))) | length) as $p1
      | if $p1 > 5 then "  P1 over the cap on #\($m.n): \($p1) open (cap 5 per mission)" else empty end ),
    ( $all | work | map(select(.prio == "P1" and (([.blocking[] | IN($mids[])] | any) | not)))
      | if length > 0 then "  P1 serving no mission: " + (map("#\(.n)") | join(" ")) else empty end ),
    ( $all | work | map(select(.prio == null)) | if length > 0 then "  No priority: " + (map("#\(.n)") | join(" ")) else empty end ),
    ( $all | work | map(select(.prio != "P3" and (([.blocking[] | IN($mids[])] | any) | not))) | if length > 0 then "  Orphans (ranked above P3, serve no mission): " + (map("#\(.n)") | join(" ")) else empty end ),
    ( $all | map(select(.waiting and (.prio != null))) | if length > 0 then "  waiting and prioritised: " + (map("#\(.n)") | join(" ")) else empty end )
' --arg focus "${MISSION:-}" <<<"$issues"

# Each active mission's log: its last exercise and the PRs merged since.
[ -z "${QUEUE_ISSUES:-}" ] || exit 0
for active in $(jq -r --arg f "${MISSION:-}" 'map(select(.active))
    | map(select($f == "" or (.n | tostring) == $f or (.labels | index($f) != null))) | .[].n' <<<"$issues"); do
  last=$(gh issue view "$active" -R "$repo" --json comments \
    -q '[.comments[] | select(.body | test("Exercise @"))] | last | (.createdAt // "") + "\t" + ((.body // "") | capture("Exercise @ (?<r>[^\n]*)").r // "")')
  when=${last%%$'\t'*} result=${last#*$'\t'}
  echo
  if [ -z "$when" ]; then
    echo "Exercise: never logged on #$active. Run it (see the mission's Exercise section) and log the result."
  else
    since=$(gh pr list -R "$repo" --state merged --search "merged:>$when" --json number -q length)
    echo "Exercise: last logged $when: $result"
    echo "          $since PR(s) merged since"
  fi
done
