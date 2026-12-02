#!/usr/bin/env bash
# Crea el GitHub Project del flujo (Status, Priority, Size, Tipo y Flujo con sus opciones), lo vincula
# al repo y escribe la config .claude/tomtom.json. Con --from, no crea nada: escribe la config de
# un Project que ya existe.
#
# Uso:
#   project-create.sh <owner/repo> [--mode code|docs] [--title <título>]
#   project-create.sh <owner/repo> --from <número> [--mode code|docs]
#
# Config: TOMTOM_CONFIG si está definida; si no, <raíz del repo git>/.claude/tomtom.json. No
# pisa una config existente. Prerrequisito: gh auth refresh -s project.
# El workflow "Auto-add to project" no se configura por API: se activa a mano en el Project.
# Códigos: 0 ok, 1 uso o config, 3 falla de gh o de la API.

set -euo pipefail

die() { local c=$1; shift; printf 'tomtom: %s\n' "$*" >&2; exit "$c"; }
usage() { sed -n '5,8p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,3\}//'; }

[[ ${1:-} == -h || ${1:-} == --help ]] && { usage; exit 0; }
[[ $# -ge 1 ]] || { usage >&2; exit 1; }

repo=$1
shift
[[ $repo =~ ^[^/]+/[^/]+$ ]] || die 1 "repo inválido (owner/repo): $repo"
owner=${repo%%/*}
mode=code title=${repo#*/} from=
while [[ $# -gt 0 ]]; do
  case $1 in
    --mode) mode=${2:-}; shift 2 ;;
    --title) title=${2:-}; shift 2 ;;
    --from) from=${2:-}; shift 2 ;;
    *) die 1 "argumento desconocido: $1" ;;
  esac
done
[[ $mode == code || $mode == docs ]] || die 1 "modo inválido: $mode (code o docs)"

if [[ -n ${TOMTOM_CONFIG:-} ]]; then
  out=$TOMTOM_CONFIG
else
  root=$(git rev-parse --show-toplevel 2>/dev/null) || die 1 "no estoy en un repo git y TOMTOM_CONFIG no está definida"
  out=$root/.claude/tomtom.json
fi
[[ -e $out ]] && die 1 "ya existe la config: $out (borrala o usá otra TOMTOM_CONFIG)"

if [[ -z $from ]]; then
  number=$(gh project create --owner "$owner" --title "$title" --format json --jq .number) || die 3 "no pude crear el Project"
  echo "Project creado: $number"

  status_id=$(gh project field-list "$number" --owner "$owner" --format json --jq '.fields[] | select(.name=="Status") | .id') ||
    die 3 "no pude leer los campos del Project $number"
  opts='[{name:"Backlog",color:GRAY,description:""},{name:"Ready",color:BLUE,description:""},{name:"In progress",color:YELLOW,description:""},{name:"In review",color:PURPLE,description:""},{name:"Done",color:GREEN,description:""}]'
  gh api graphql --silent -f query="mutation{updateProjectV2Field(input:{fieldId:\"$status_id\",singleSelectOptions:$opts}){clientMutationId}}" ||
    die 3 "no pude fijar las opciones de Status"

  for f in "Priority:P0,P1,P2" "Size:XS,S,M,L,XL" "Tipo:code,docs,research,infra" "Flujo:lite,full"; do
    gh project field-create "$number" --owner "$owner" --name "${f%%:*}" --data-type SINGLE_SELECT \
      --single-select-options "${f#*:}" >/dev/null || die 3 "no pude crear el campo ${f%%:*}"
  done

  gh project link "$number" --owner "$owner" --repo "$repo" || die 3 "no pude vincular el Project a $repo"
else
  [[ $from =~ ^[1-9][0-9]*$ ]] || die 1 "número de Project inválido: $from"
  number=$from
fi

proj=$(gh project view "$number" --owner "$owner" --format json --jq '{owner: .owner.login, number, id, url}') ||
  die 3 "no pude leer el Project $number"

mkdir -p "$(dirname "$out")"
gh project field-list "$number" --owner "$owner" --format json --jq "
  def f(\$n): (.fields[] | select(.name == \$n) | {name, id, options: (.options | map({(.name): .id}) | add)}) // null;
  {mode: \"$mode\", repo: \"$repo\", project: $proj,
   fields: ({status: f(\"Status\"), priority: f(\"Priority\"), size: f(\"Size\"), type: f(\"Tipo\"), flow: f(\"Flujo\")} | with_entries(select(.value != null))),
   branchPattern: \"issue-{n}-{slug}\", deliverablesPath: null}" >"$out" ||
  { rm -f "$out"; die 3 "no pude leer los campos del Project $number"; }

echo "Config escrita: $out"
[[ -z $from ]] && echo "Falta a mano: activar el workflow \"Auto-add to project\" para $repo en $(gh project view "$number" --owner "$owner" --format json --jq .url)/workflows"
exit 0
