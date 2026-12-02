#!/usr/bin/env bash
# Funciones compartidas de los scripts de tomtom. No se ejecuta solo: se carga con
#   source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
#
# Config: TOMTOM_CONFIG si está definida; si no, <raíz del repo git>/.claude/tomtom.json.
# Esquema (ver templates/tomtom.json.tmpl y el issue #4):
#   mode              "code" | "docs" (ADR 0004)
#   repo              "<owner>/<repo>"
#   project           { owner, number, id, url }
#   fields.<clave>    { name, id, options: { "<nombre de opción>": "<option id>" } }
#                     claves: status (obligatoria), priority, size, type, flow
#   branchPattern     p. ej. "issue-{n}-{slug}"
#   deliverablesPath  carpeta de entregables en modo docs, o null
#
# El JSON se lee sin jq instalado: se pasa como literal al jq interno de gh, sobre el
# endpoint rate_limit, que no gasta cuota (ADR 0006).
#
# Códigos de salida comunes: 0 ok, 1 uso o config, 2 issue inexistente, 3 falla de gh o de la API.

set -euo pipefail

die() {
  local code=$1
  shift
  printf 'tomtom: %s\n' "$*" >&2
  exit "$code"
}

# Convierte un texto en un literal de string JSON (para incrustarlo en una expresión jq).
json_str() {
  local s=$1
  s=${s//\\/\\\\}
  s=${s//\"/\\\"}
  s=${s//$'\t'/\\t}
  s=${s//$'\r'/\\r}
  s=${s//$'\n'/\\n}
  printf '"%s"' "$s"
}

# Carga la config en TOMTOM_CFG (texto) y TOMTOM_CFG_FILE (ruta).
load_config() {
  local root
  if [[ -n ${TOMTOM_CONFIG:-} ]]; then
    TOMTOM_CFG_FILE=$TOMTOM_CONFIG
  else
    root=$(git rev-parse --show-toplevel 2>/dev/null) ||
      die 1 "no estoy dentro de un repo git y TOMTOM_CONFIG no está definida"
    TOMTOM_CFG_FILE=$root/.claude/tomtom.json
  fi
  [[ -f $TOMTOM_CFG_FILE ]] || die 1 "no encontré la config en $TOMTOM_CFG_FILE"
  TOMTOM_CFG=$(<"$TOMTOM_CFG_FILE")
  [[ -n ${TOMTOM_CFG//[[:space:]]/} ]] || die 1 "la config está vacía: $TOMTOM_CFG_FILE"
}

# Evalúa una expresión jq sobre la config y escribe el resultado en stdout.
cfg() {
  local out err msg
  err=$(mktemp)
  if out=$(gh api rate_limit --jq "($TOMTOM_CFG) | $1" 2>"$err"); then
    rm -f "$err"
    printf '%s\n' "$out"
    return 0
  fi
  msg=$(<"$err")
  rm -f "$err"
  # Si gh responde sin la expresión, el problema es el JSON; si no, es gh o la red.
  if gh api rate_limit --silent >/dev/null 2>&1; then
    die 1 "config inválida ($TOMTOM_CFG_FILE): $msg"
  fi
  die 3 "falló gh al leer la config: $msg"
}
