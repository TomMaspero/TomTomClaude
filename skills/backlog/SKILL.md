---
name: backlog
description: 'Genera los issues iniciales del flujo TomTom''s a partir de los requisitos del proyecto (docs/requirements/ o lo que indique el usuario): propone una lista de issues crudos con la plantilla backlog.md y, con OK, los crea y los pone en Backlog en el GitHub Project. Usar cuando se pida "armá el backlog", "generá los issues desde los requisitos", "cargá el backlog" o "/tomtom:backlog". No usar para refinar un issue (tomtom:refine) ni para ordenar el backlog existente (tomtom:coordinate).'
argument-hint: <opcional: ruta de los requisitos>
allowed-tools: Bash(gh issue list *) Bash(gh api rate_limit *) Bash(bash "${CLAUDE_PLUGIN_ROOT}/scripts/item-move.sh" *)
---

# /tomtom:backlog

De requisitos a issues crudos en Backlog. Los issues no se refinan acá: cada uno se refina después en
su sesión con `tomtom:refine`.

Reglas: respetá el idioma y el `CLAUDE.md` del proyecto; no toques archivos del repo; si un comando
sale con código distinto de 0, mostrá el mensaje y no reintentes a ciegas.

## 1. Config

`$TOMTOM_CONFIG` o `<raíz del repo>/.claude/tomtom.json`, leída con el jq de `gh`:

```bash
cfg="${TOMTOM_CONFIG:-$(git rev-parse --show-toplevel)/.claude/tomtom.json}"
gh api rate_limit --jq "$(cat "$cfg") | [.mode, .repo] | @tsv"
```

Sin config, pará y decí que la crea `tomtom:setup`.

## 2. Requisitos

Leé `$ARGUMENTS` si trae una ruta; si no, `docs/requirements/`. Si no hay nada, pedí al usuario la
fuente (archivo, link o texto pegado) y pará hasta tenerla. Leé también el `CLAUDE.md` y los ADRs de
`docs/decisions/` si existen.

Para no duplicar, mirá lo que ya hay: `gh issue list -R <repo> --state all --limit 200`.

## 3. Proponer

Partí los requisitos en issues chicos, cada uno con un objetivo entregable propio (apuntá a tamaño
≤ M; lo grande se parte al refinar). Mostrá una tabla: título, objetivo en una línea, requisito de
origen, dependencias evidentes y Flujo propuesto (`lite` si es atómico, chico, sin decisiones
abiertas y sin riesgo; si no, `full`). Ordenalos para que cada uno ayude a los siguientes.

Pedí **un OK** con `AskUserQuestion` (crear todos, o ajustar la lista primero).

## 4. Crear

Plantilla: `.github/ISSUE_TEMPLATE/backlog.md` del proyecto si existe; si no,
`${CLAUDE_PLUGIN_ROOT}/templates/ISSUE_TEMPLATE/backlog.md`. Borrá el front matter y los comentarios
HTML, completá Contexto, Objetivo, Notas y Fuente (la ruta del requisito). Por cada issue, el cuerpo
en un archivo del scratchpad:

```bash
gh issue create -R <repo> --title "<título>" --body-file <archivo>
bash "${CLAUDE_PLUGIN_ROOT}/scripts/item-move.sh" <m> Backlog
bash "${CLAUDE_PLUGIN_ROOT}/scripts/item-move.sh" <m> --field flow <lite|full>   # si la config tiene fields.flow
```

Las dependencias evidentes, como bloqueo nativo: `gh issue edit <m> -R <repo> --add-blocked-by <k>`.

## 5. Cierre

Lista de issues creados con su número y link. Sugerí seguir con `/tomtom:lite` para los `lite`,
`/tomtom:coordinate` para ordenar el resto o `/tomtom:refine <n>` para el primero.
