#!/usr/bin/env bash
# Cambia el Status (u otro campo single-select) de un issue en el Project de .claude/tomtom.json.
#
# Uso:
#   item-move.sh <n> <opción de Status>
#   item-move.sh <n> --field <clave> <opción>      clave: status | priority | size | type | flow
#
# Si el issue no está en el Project, lo agrega. Salida: "#4 Status: Backlog -> Ready".
# Códigos: 0 ok, 1 uso o config, 2 issue inexistente, 3 falla de gh o de la API.

source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

usage() { die 1 "uso: item-move.sh <n> <opción de Status> | item-move.sh <n> --field <clave> <opción>"; }

[[ $# -ge 2 ]] || usage
n=$1
shift
[[ $n =~ ^[1-9][0-9]*$ ]] || die 1 "número de issue inválido: $n"
key=status
if [[ $1 == --field ]]; then
  [[ $# -eq 3 ]] || usage
  key=$2
  option=$3
else
  [[ $# -eq 1 ]] || usage
  option=$1
fi

load_config

# Valida clave y opción y trae los IDs en una sola llamada.
line=$(cfg "
  $(json_str "$key") as \$k | $(json_str "$option") as \$o | (.fields // {})[\$k] as \$f |
  if ((.repo // \"\") | test(\"^[^/]+/[^/]+\$\") | not) or ((.project.id // \"\") == \"\") then
    \"ERR\u001fla config no tiene repo (owner/repo) o project.id\"
  elif \$f == null then
    \"ERR\u001fla clave '\" + \$k + \"' no está en fields; claves válidas: \" + ((.fields // {}) | keys | join(\", \"))
  elif ((\$f.options // {})[\$o] // \"\") == \"\" then
    \"ERR\u001fla opción '\" + \$o + \"' no existe en \" + (\$f.name // \$k) + \"; opciones válidas: \" + ((\$f.options // {}) | keys | join(\", \"))
  else
    [\"OK\", .repo, .project.id, \$f.id, (\$f.name // \$k), \$f.options[\$o]] | join(\"\u001f\")
  end")

IFS=$'\x1f' read -r status repo project_id field_id field_name option_id <<<"$line"
[[ $status == OK ]] || die 1 "$repo"
owner=${repo%%/*}
name=${repo#*/}

# Busca el item del issue en el Project y su valor actual.
err=$(mktemp)
trap 'rm -f "$err"' EXIT
if ! info=$(gh api graphql \
  -f query='query($owner:String!,$name:String!,$n:Int!,$field:String!){repository(owner:$owner,name:$name){issue(number:$n){id projectItems(first:50){nodes{id project{id} fieldValueByName(name:$field){... on ProjectV2ItemFieldSingleSelectValue{name}}}}}}}' \
  -f owner="$owner" -f name="$name" -F n="$n" -f field="$field_name" \
  --jq ".data.repository.issue as \$i | (\$i.projectItems.nodes | map(select(.project.id == $(json_str "$project_id"))) | first) as \$p | [\$i.id, (\$p.id // \"\"), (\$p.fieldValueByName.name // \"\")] | join(\"\u001f\")" \
  2>"$err"); then
  if grep -q 'Could not resolve to an Issue' "$err"; then
    die 2 "el issue #$n no existe en $repo"
  fi
  die 3 "falló gh al leer el issue #$n: $(<"$err")"
fi
IFS=$'\x1f' read -r issue_id item_id current <<<"$info"

if [[ -z $item_id ]]; then
  item_id=$(gh api graphql \
    -f query='mutation($p:ID!,$c:ID!){addProjectV2ItemById(input:{projectId:$p,contentId:$c}){item{id}}}' \
    -f p="$project_id" -f c="$issue_id" \
    --jq '.data.addProjectV2ItemById.item.id' 2>"$err") ||
    die 3 "falló gh al agregar el issue #$n al Project: $(<"$err")"
  current=""
fi

if [[ $current == "$option" ]]; then
  printf '#%s %s: %s (sin cambios)\n' "$n" "$field_name" "$option"
  exit 0
fi

gh project item-edit --id "$item_id" --project-id "$project_id" --field-id "$field_id" \
  --single-select-option-id "$option_id" >/dev/null 2>"$err" ||
  die 3 "falló gh al editar el issue #$n (si cambiaron los campos del Project, regenerá la config $TOMTOM_CFG_FILE): $(<"$err")"

printf '#%s %s: %s -> %s\n' "$n" "$field_name" "${current:-(vacío)}" "$option"
