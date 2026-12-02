---
name: review
description: 'Revisa un issue del flujo TomTom''s que está en In review: hace la QA contra sus criterios de aceptación y la Definition of Done leyendo el diff del PR (o los archivos en modo docs), arregla lo que falle si la sesión está en la rama del PR y, con un OK, mergea con squash (code) o commitea y pushea (docs) y comprueba que el issue quedó cerrado y en Done. Usar cuando se pida "revisá el #7", "revisar el issue 7", "mergeá el #7", "/tomtom:review 7" o se pegue la URL de un issue para revisarlo. No usar para refinar (tomtom:refine) ni para implementar (tomtom:implement).'
argument-hint: <número o URL del issue>
allowed-tools: Bash(gh issue view *) Bash(gh pr view *) Bash(gh pr diff *) Bash(gh api graphql *) Bash(gh api rate_limit *) Bash(git status *) Bash(git diff *) Bash(git show *) Bash(bash "${CLAUDE_PLUGIN_ROOT}/scripts/item-move.sh" *) Bash(bash "${CLAUDE_PLUGIN_ROOT}/scripts/ready-issues.sh" *)
---

# /tomtom:review

Lleva un issue de In review a Done: QA, arreglos, merge (o commit) y chequeo de Done.

Reglas de toda la skill:

- Respetá el idioma y las reglas del `CLAUDE.md` del proyecto.
- Si un comando o script sale con código distinto de 0, mostrá el mensaje y no reintentes a ciegas.
- Nunca `--force`, `--delete-branch` ni `--auto`. Nunca `--body` ni `--body-file` sin `Closes #<n>`.
- La QA **solo lee**: no cambia de rama, no hace `gh pr checkout`, no crea worktrees ni corre comandos
  del PR.
- Ninguna escritura (commit, push, comentario, merge, cierre) sin el OK del paso 8, salvo crear issues
  de hallazgos con su propio OK.

## 1. Issue

Sacá el número de `$ARGUMENTS` (`7`, `#7` o la URL). Si no hay, pedilo y pará.

## 2. Config

```bash
cfg="${TOMTOM_CONFIG:-$(git rev-parse --show-toplevel)/.claude/tomtom.json}"
gh api rate_limit --jq "$(cat "$cfg") | [.mode, .repo, (.fields.status.id // \"-\")] | @tsv"
```

Sin config o sin `fields.status`, pará: decí dónde la buscaste y que la crea `tomtom:setup` o se copia
de `${CLAUDE_PLUGIN_ROOT}/templates/tomtom.json.tmpl`.

## 3. Estado

```bash
gh issue view <n> -R <repo> --json number,title,body,state,comments,blocking,projectItems,closedByPullRequestsReferences
```

- **In review:** seguí.
- **In progress:** pará y sugerí terminarlo con `/tomtom:implement <n>`.
- **Ready, Backlog o sin Status:** pará.
- **Done o cerrado:** pará sin tocar nada.

## 4. Entregable

**`code`:** el PR sale de `closedByPullRequestsReferences` (no busques por texto). Leé cada uno con
`gh pr view <pr> -R <repo> --json number,url,state,isDraft,headRefName,baseRefName,headRefOid,mergeable,mergeStateStatus,body,commits,files,statusCheckRollup`.
Ninguno abierto: pará. Más de uno abierto: preguntá cuál con `AskUserQuestion`. En borrador: pará.

**`docs`:** el último comentario de implement en el issue (lista de archivos). Los archivos tienen que
estar en la carpeta actual y salir sin commitear en `git status --porcelain` (salvo que vivan fuera
del repo). Si no están, pará: review en `docs` corre en la carpeta donde se implementó.

## 5. Leer

`CLAUDE.md`, el cuerpo y los comentarios del issue, los ADRs que enlaza, el cuerpo del PR (o el
comentario de implement) y el diff: `git fetch origin pull/<pr>/head`, `gh pr diff <pr> -R <repo>` y
`git show <headRefOid>:<ruta>` para los archivos enteros. En `docs`, los archivos en disco (los
binarios, según lo que describe el comentario de implement).

## 6. QA

Una línea por criterio de aceptación: **ok**, **falla** (y por qué), **según implement** o **lo
verifica el usuario**.

- Lo que necesita correr comandos con los archivos en disco: tomá el resultado de la tabla de
  criterios del PR y marcalo "según implement".
- Lo que implement dejó como "lo verifica el usuario": preguntalo con `AskUserQuestion`, un criterio
  por pregunta (hasta 4 por llamada).
- **Lista cerrada:** cada archivo del PR (`files`) tiene que estar en "Plan y archivos" del issue o en
  "Desvíos" del PR. Uno que no está es una falla.
- **DoD:** entregable enlazado (PR vinculado o comentario de implement); cada número de "Hallazgos"
  existe como issue (`gh issue view <m>`); cada ADR planeado ("va al ADR NNNN") está en el diff;
  `CLAUDE.md` cambia si el plan lo pide; en `code`, `mergeable` distinto de `CONFLICTING` y ningún
  check falla.

## 7. Arreglar

Si hubo fallas, se arreglan acá, sin devolver el issue a implement (ADR 0008), **solo si** la sesión
está en la rama del PR (`git branch --show-current` igual a `headRefName`) en `code`, o en la carpeta
de los archivos en `docs`. El arreglo respeta la lista cerrada: lo que quede afuera va como issue
nuevo, con OK. Después, volvé al paso 6.

Si no está en la rama: pará, listá las fallas y decí desde qué rama volver a correr
`/tomtom:review <n>`. El issue queda en In review, sin comentar ni mergear.

**Hallazgos fuera de alcance:** issue nuevo con `backlog.md` (`.github/ISSUE_TEMPLATE/` del proyecto
o `${CLAUDE_PLUGIN_ROOT}/templates/ISSUE_TEMPLATE/`), con OK:
`gh issue create -R <repo> --title ... --body-file ...` y `item-move.sh <m> Backlog`. Van al
comentario de QA con su número.

## 8. OK

Mostrá en un solo mensaje: la tabla de QA, la DoD, el diff de los arreglos (si hubo), el texto del
comentario de QA y el comando de merge (o el mensaje del commit en `docs`). Pedí **un solo OK** con
`AskUserQuestion`. Sin el sí: no comentes ni mergees, el issue queda en In review y los arreglos sin
commitear quedan en disco; decilo y terminá.

## 9. Entregar

### `code`

1. Arreglos (si hubo): un commit en la rama del PR, `Corrige <qué> (#n)`, cuerpo corto y las líneas
   de atribución que pida el entorno; `git push`. Sin amend ni push forzado.
2. Comentario de QA en el PR (tabla, DoD, arreglos, hallazgos): `gh pr comment <pr> -R <repo> --body-file <archivo>`.
   No apruebes el PR (GitHub no deja aprobar el propio).
3. Merge. Leé `gh api repos/<repo> --jq .squash_merge_commit_message`:
   - `COMMIT_MESSAGES` y algún commit del PR tiene `Closes #<n>`: sin `--subject` ni `--body`.
   - Si no: `--body-file` con los mensajes de los commits y `Closes #<n>` en una línea propia.

   ```bash
   gh pr merge <pr> -R <repo> --squash --match-head-commit <sha del head después de los arreglos>
   ```

### `docs`

1. Comentario de QA en el issue: `gh issue comment <n> -R <repo> --body-file <archivo>`.
2. `git add` de los archivos del comentario de implement (y los arreglados) y un commit `<qué> (#n)`
   con cuerpo corto, `Closes #<n>` en una línea propia y la atribución.
3. `git push` (`-u origin <rama>` si no tiene upstream). Si la rama no es la default, avisá que el
   issue queda en In review hasta que llegue a la default.
4. Entregables fuera del repo: sin commit, `gh issue close <n> -R <repo> --comment "<resumen>"`.

## 10. Done

Después del merge o del push a la default:

```bash
for i in 1 2 3 4 5 6; do
  sleep 10
  gh issue view <n> -R <repo> --json state,projectItems --jq '.state + " " + ([.projectItems[].status.name] | join(","))'
done
```

Cortá cuando salga `CLOSED` y `Done`. Cerrado pero no en Done: `item-move.sh <n> Done` y avisá que
"Item closed" no lo movió. No cerrado: `gh issue close <n> -R <repo>`, `item-move.sh <n> Done` y
avisá que `Closes` no funcionó.

## 11. Cierre

Resumen corto: link al PR mergeado (o al commit), criterios, arreglos, issues creados y estado final.
Después, los issues que este bloqueaba (`blocking`) y la salida de
`bash "${CLAUDE_PLUGIN_ROOT}/scripts/ready-issues.sh"`. No abras sesiones.
