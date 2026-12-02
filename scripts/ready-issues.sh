#!/usr/bin/env bash
# Lista los issues abiertos que se pueden arrancar: en el Project de .claude/tomtom.json,
# con Status Ready, sin bloqueos abiertos y sin sub-issues abiertos.
#
# Uso: ready-issues.sh
#
# Salida: TSV "número<TAB>prioridad<TAB>tamaño<TAB>título", ordenada por prioridad (sin
# prioridad al final) y número. Vacíos como "-". Sin issues listos no imprime nada.
# Códigos: 0 ok, 1 uso o config, 3 falla de gh o de la API.

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

[[ $# -eq 0 ]] || die 1 "uso: ready-issues.sh (sin argumentos)"

load_config

line=$(cfg '
  if ((.repo // "") | test("^[^/]+/[^/]+$") | not) or ((.project.number // 0) <= 0) then
    "ERR\u001fla config no tiene repo (owner/repo) o project.number"
  elif (.fields.status.name // "") == "" then
    "ERR\u001fla config no tiene fields.status.name"
  else
    ["OK", .repo, (.project.number | tostring), .fields.status.name,
     (.fields.priority.name // ""), (.fields.size.name // "")] | join("\u001f")
  end')

IFS=$'\x1f' read -r status repo number status_name priority_name size_name <<<"$line"
[[ $status == OK ]] || die 1 "$repo"

err=$(mktemp)
trap 'rm -f "$err"' EXIT
rows=$(gh api graphql --paginate \
  -f query='query($owner:String!,$name:String!,$status:String!,$priority:String!,$size:String!,$endCursor:String){repository(owner:$owner,name:$name){issues(states:OPEN,first:100,after:$endCursor){pageInfo{hasNextPage endCursor} nodes{number title issueDependenciesSummary{blockedBy} subIssuesSummary{total completed} projectItems(first:50){nodes{project{number} status:fieldValueByName(name:$status){... on ProjectV2ItemFieldSingleSelectValue{name}} priority:fieldValueByName(name:$priority){... on ProjectV2ItemFieldSingleSelectValue{name}} size:fieldValueByName(name:$size){... on ProjectV2ItemFieldSingleSelectValue{name}}}}}}}}' \
  -f owner="${repo%%/*}" -f name="${repo#*/}" \
  -f status="$status_name" -f priority="$priority_name" -f size="$size_name" \
  --jq ".data.repository.issues.nodes[]
    | select(.issueDependenciesSummary.blockedBy == 0)
    | select(.subIssuesSummary.completed == .subIssuesSummary.total)
    | . as \$i
    | (.projectItems.nodes[] | select(.project.number == $number)) as \$p
    | select(\$p.status.name == \"Ready\")
    | [(\$p.priority.name // \"~\"), (\$i.number | tostring), (\$p.priority.name // \"-\"),
       (\$p.size.name // \"-\"), (\$i.title | gsub(\"[\\t\\r\\n]\"; \" \"))]
    | join(\"\t\")" 2>"$err") ||
  die 3 "falló gh al listar los issues de $repo: $(<"$err")"

[[ -n $rows ]] || exit 0
printf '%s\n' "$rows" | LC_ALL=C sort -t $'\t' -k1,1 -k2,2n | cut -f2-
