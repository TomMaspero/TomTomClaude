---
name: implement
description: 'Implementa un issue refinado del flujo TomTom''s: lo pasa de Ready a In progress, lo ejecuta siguiendo su cuerpo al pie de la letra (la lista cerrada de "Plan y archivos"), verifica cada criterio de aceptación, deja el entregable según el modo del proyecto (rama + PR con Closes #n en modo code; archivos sin commitear y un comentario en el issue en modo docs) y lo pasa a In review, sin mergear. Usar cuando se pida "implementá el #7", "implementar el issue 7", "/tomtom:implement 7" o se pegue la URL de un issue para implementarlo. No usar para refinar un issue (tomtom:refine) ni para revisar o mergear (tomtom:review).'
argument-hint: <número o URL del issue>
allowed-tools: Bash(gh issue view *) Bash(gh api graphql *) Bash(gh api rate_limit *) Bash(git status *) Bash(git diff *) Bash(bash "${CLAUDE_PLUGIN_ROOT}/scripts/item-move.sh" *)
---

# /tomtom:implement

Lleva un issue de Ready a In review en esta sesión. El issue refinado **se sostiene solo**: es la
especificación. Si hace falta preguntar algo que ya está decidido o que el issue no cubre, el
refinamiento quedó corto, y eso se anota como desvío en el PR (o en el comentario, en `docs`).

Reglas de toda la skill:

- Respetá el idioma y las reglas del `CLAUDE.md` del proyecto.
- Si un comando o script sale con código distinto de 0, mostrá su mensaje y no reintentes a ciegas.
- **Nunca** merge, ni push a la rama default, ni `--force`. El merge (o el commit final en `docs`) es
  de `tomtom:review`.
- Commit, push, `gh pr create`, `gh issue create` y `gh issue comment` solo con OK del usuario (ver
  pasos 8 y 10).

## 1. Issue

Sacá el número de `$ARGUMENTS`: acepta `7`, `#7` o la URL del issue (`.../issues/7`). Si viene vacío o
no tiene un número, pedí el número y pará, sin hacer nada más.

## 2. Config

La config es `$TOMTOM_CONFIG` si está definida; si no, `<raíz del repo>/.claude/tomtom.json`
(`git rev-parse --show-toplevel`). Leela con el jq de `gh` (no hay `jq` instalado):

```bash
cfg="${TOMTOM_CONFIG:-$(git rev-parse --show-toplevel)/.claude/tomtom.json}"
gh api rate_limit --jq "$(cat "$cfg") | [.mode, .repo, (.branchPattern // \"-\"), (.deliverablesPath // \"-\"), (.fields.status.id // \"-\")] | @tsv"
```

Si el archivo no existe, está vacío o no tiene `fields.status`, **pará antes de empezar** y decí
dónde la buscaste (la ruta exacta) y que la crea `tomtom:setup` o se copia de
`${CLAUDE_PLUGIN_ROOT}/templates/tomtom.json.tmpl` y se completa con los IDs del Project.

Guardá `mode` (`code` o `docs`), `repo`, `branchPattern` (sin valor: `issue-{n}-{slug}`) y
`deliverablesPath`. El campo Tipo del Project no cambia nada: manda el `mode` de la config.

## 3. Estado

```bash
gh issue view <n> -R <repo> --json number,title,body,state,comments,blockedBy,projectItems
```

Según el Status (`projectItems[].status.name`, en el Project de la config) y `state`:

- **Ready:** seguí.
- **In progress:** avisá que ya se empezó y preguntá con `AskUserQuestion` si lo retomás (por
  ejemplo, una sesión cortada). Si no, pará.
- **Backlog o sin Status:** pará y sugerí refinarlo primero con `/tomtom:refine <n>`.
- **In review, Done o cerrado (`state` CLOSED):** pará sin tocar nada.

**Bloqueos:** si algún nodo de `blockedBy.nodes` tiene `state` OPEN, pará y listalos (número y
título). No preguntes si seguís igual: un issue bloqueado no se arranca.

## 4. Árbol limpio

```bash
git status --porcelain
```

Tiene que salir vacío. Si no, pará y listá los archivos: no se mezclan cambios ajenos con el issue.

## 5. In progress

Con los chequeos anteriores en orden, y antes de crear la rama o tocar archivos:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/scripts/item-move.sh" <n> "In progress"
```

Mostrá la salida (al retomar dice "sin cambios").

## 6. Rama (solo `code`)

En `docs` no se crea rama: saltá al paso 7.

Rama actual: `git branch --show-current`. Rama default: `gh repo view <repo> --json defaultBranchRef --jq .defaultBranchRef.name`.

- **Si la rama actual no es la default** (por ejemplo, el worktree del app, `claude/...`, o la rama del
  issue al retomar): trabajá ahí.
- **Si es la default:** `git fetch origin` y creá la rama desde `origin/<default>` con
  `branchPattern`: `{n}` es el número y `{slug}` son 2 a 5 palabras del título en minúsculas, ASCII
  (sin tildes), separadas por guiones. Ejemplo: `issue-5-skill-refine`.

  ```bash
  git switch -c <rama> origin/<default>
  ```

No crees worktrees ni abras sesiones.

## 7. Leer

Antes de tocar nada, leé:

- `CLAUDE.md` del proyecto.
- El cuerpo y los comentarios del issue (los comentarios cuentan como notas).
- Los ADRs que enlaza el issue.
- Los archivos de "Plan y archivos" en su estado actual, y las plantillas o scripts que el issue dice
  que se usan tal cual.

## 8. Ejecutar

Seguí "Plan y archivos" como **lista cerrada**: solo se crean, modifican o borran esos archivos (en
`docs`, esos entregables, en `deliverablesPath` o donde diga el issue si es `null`).

- **Fuera de la lista o decisión que no alcanza:** pará y preguntá con `AskUserQuestion`, nombrando el
  issue y el archivo o el tema, con dos opciones: ampliar la lista (se anota en "Desvíos" del PR o del
  comentario) o dejarlo como issue nuevo. No amplíes sin preguntar.
- **ADRs planeados** ("va al ADR NNNN"): crealos en `docs/decisions/` con la plantilla
  `${CLAUDE_PLUGIN_ROOT}/templates/adr.md`: borrá los comentarios HTML, completá Estado, Fecha
  (hoy) e Issue, y registrá cada decisión con sus alternativas descartadas tal como están en el issue.
- **`CLAUDE.md` del proyecto:** se toca solo si está en la lista o como desvío aprobado.

**Hallazgos fuera de alcance:** lo que aparezca y no sea parte del issue no se resuelve acá. Proponelo
como issue nuevo con la plantilla `backlog.md` (`.github/ISSUE_TEMPLATE/backlog.md` del proyecto si
existe; si no, `${CLAUDE_PLUGIN_ROOT}/templates/ISSUE_TEMPLATE/backlog.md`, sin front matter ni
comentarios HTML) y, con OK, crealo y sumalo al Project:

```bash
gh issue create -R <repo> --title "<título>" --body-file <archivo del scratchpad>
bash "${CLAUDE_PLUGIN_ROOT}/scripts/item-move.sh" <m> Backlog
```

Anotá su número para la sección "Hallazgos" del PR (o del comentario).

## 9. Verificar

Antes de pedir ningún OK:

1. Corré cada comando de "Cómo se verifica" y compará con el resultado esperado.
2. Recorré cada criterio de aceptación, uno por línea, con **ok**, **falla** (y por qué) o **lo
   verifica el usuario** (los que necesitan una sesión interactiva, hardware o una acción que el
   issue reserva al usuario).

Si una falla se corrige dentro del alcance, corregila y volvé a verificar. Si no se puede corregir
dentro del alcance, **no pidas el OK**: reportá la falla y preguntá cómo seguir.

## 10. Entregar

### Modo `code`

Mostrá, en un solo mensaje:

- Los archivos cambiados (`git status --short` y un resumen de `git diff`).
- El mensaje del commit: un solo commit, título en español en tercera persona del presente con el
  número (`Agrega la skill refine (#5)`); cuerpo corto con lo que cambia; `Closes #<n>` en una línea
  propia; y las líneas de atribución que pida el entorno o el `CLAUDE.md`. `Closes` tiene que estar
  en el commit: el squash por defecto arma su cuerpo con los mensajes de los commits.
- El título del PR (igual al del commit) y su cuerpo: qué cambia, tabla de criterios con su
  resultado, "Desvíos" (si hubo), "Hallazgos" con los issues creados (si hubo) y `Closes #<n>`.
- El resultado de los criterios del paso 9.

Pedí **un solo OK** con `AskUserQuestion` para commit, push y PR. Con el sí:

```bash
git add <archivos de la lista>
git commit -F <archivo del scratchpad con el mensaje>
git push -u origin <rama>
gh pr create -R <repo> --base <default> --head <rama> --title "<título>" --body-file <archivo del scratchpad>
```

El PR no va en borrador. Sin el sí, dejá todo sin commitear y el issue en In progress, y terminá
diciéndolo.

### Modo `docs`

Sin rama, sin commit y sin PR. Los entregables quedan donde dice el paso 8, sin commitear si viven en
el repo. Comentá en el issue:

```bash
gh issue comment <n> -R <repo> --body-file <archivo del scratchpad>
```

El comentario lleva: la lista de archivos y qué cambió en cada uno (en los binarios, descrito en
texto: qué diapositivas, qué hojas, qué secciones), la tabla de criterios con su resultado,
"Desvíos" y "Hallazgos" si hubo, y que los archivos están **sin commitear**: `tomtom:review` los
revisa y, al aprobar, los commitea con OK.

## 11. In review

Con el PR creado (`code`) o el comentario hecho (`docs`):

```bash
bash "${CLAUDE_PLUGIN_ROOT}/scripts/item-move.sh" <n> "In review"
```

Mostrá la salida aunque diga "sin cambios" (el workflow del Project pudo haberlo movido ya).

## 12. Cierre

Resumen corto:

- Link al PR (`code`) o al comentario (`docs`).
- Criterios verificados y los que quedan para el usuario.
- Desvíos e issues creados.

Terminá con el comando para la sesión siguiente, que conviene correr en otra sesión:
`/tomtom:review <n>`. No preguntes dónde sigue ni abras sesiones.
