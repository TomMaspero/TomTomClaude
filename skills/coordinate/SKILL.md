---
name: coordinate
description: 'Coordina un tramo del backlog del flujo TomTom''s: lee los issues abiertos del GitHub Project, elige un subconjunto, marca bloqueos y prioridades y propone el orden de las sesiones, con el comando para cada una (/tomtom:refine o /tomtom:implement). Usar cuando se pida "coordiná el backlog", "qué sigue", "ordená los issues", "armá el plan de sesiones" o "/tomtom:coordinate". No usar para refinar (tomtom:refine), implementar (tomtom:implement) ni crear issues desde requisitos (tomtom:backlog).'
argument-hint: <opcional: números de issue o un tema>
allowed-tools: Bash(gh issue view *) Bash(gh issue list *) Bash(gh api graphql *) Bash(gh api rate_limit *) Bash(bash "${CLAUDE_PLUGIN_ROOT}/scripts/ready-issues.sh" *) Bash(bash "${CLAUDE_PLUGIN_ROOT}/scripts/item-move.sh" *)
---

# /tomtom:coordinate

Organiza qué se trabaja y en qué orden. No refina, no implementa y no toca archivos del repo: solo
escribe en GitHub (bloqueos y Priority), con OK.

Reglas: respetá el idioma y el `CLAUDE.md` del proyecto; si un comando sale con código distinto de 0,
mostrá el mensaje y no reintentes a ciegas.

## 1. Config

Igual que `tomtom:refine`: `$TOMTOM_CONFIG` o `<raíz del repo>/.claude/tomtom.json`, leída con el jq
de `gh`:

```bash
cfg="${TOMTOM_CONFIG:-$(git rev-parse --show-toplevel)/.claude/tomtom.json}"
gh api rate_limit --jq "$(cat "$cfg") | [.repo, .project.number, .fields.status.name, (.fields.priority.name // \"-\")] | @tsv"
```

Sin config, pará y decí que la crea `tomtom:setup`.

## 2. Leer el tablero

Los issues abiertos con su Status, Priority, Size, bloqueos y sub-issues:

```bash
gh api graphql -f query='query($o:String!,$r:String!){repository(owner:$o,name:$r){issues(states:OPEN,first:100){nodes{number title blockedBy(first:20){nodes{number state}} subIssuesSummary{total completed} projectItems(first:10){nodes{project{number} status:fieldValueByName(name:"Status"){... on ProjectV2ItemFieldSingleSelectValue{name}} priority:fieldValueByName(name:"Priority"){... on ProjectV2ItemFieldSingleSelectValue{name}} size:fieldValueByName(name:"Size"){... on ProjectV2ItemFieldSingleSelectValue{name}}}}}}}}' -f o=<owner> -f r=<repo>
```

Usá los nombres de campo de la config si no son `Status`, `Priority` y `Size`. Los que ya se pueden
arrancar: `bash "${CLAUDE_PLUGIN_ROOT}/scripts/ready-issues.sh"`.

## 3. Elegir

Si `$ARGUMENTS` trae números o un tema, ese es el subconjunto. Si no, proponé uno chico (3 a 6
issues) que tenga sentido junto. Leé el cuerpo de cada uno (`gh issue view <n> -R <repo>`) para ver de
qué depende.

## 4. Proponer

Mostrá una tabla en orden de ejecución: número, título, Status, siguiente paso y dependencias.

- Backlog → `/tomtom:refine <n>`. Ready → `/tomtom:implement <n>`. In review → `/tomtom:review <n>`.
- Lo que no depende entre sí puede ir en sesiones paralelas: marcalo.
- Bloqueos nuevos que surjan de leer los issues y Priority (P0 lo primero) como propuesta.

Pedí **un OK** con `AskUserQuestion` para escribir los bloqueos y las prioridades. Con el sí:

```bash
gh issue edit <n> -R <repo> --add-blocked-by <m>
bash "${CLAUDE_PLUGIN_ROOT}/scripts/item-move.sh" <n> --field priority <P0|P1|P2>
```

## 5. Cierre

Lista final de sesiones, cada una con el comando para pegar en una sesión nueva. No abras sesiones
desde esta skill: el usuario las abre (en Claude Desktop, una sesión por issue).
