---
name: refine
description: 'Refina un issue de GitHub del flujo TomTom''s y lo deja en Ready: lee el contexto, comprueba lo que el issue da por hecho, plantea las decisiones una por una con su recomendación, reescribe el issue con la plantilla refined.md, chequea la Definition of Ready, lo parte en sub-issues si es grande y lo mueve a Ready en el GitHub Project. Usar cuando se pida "refiná el #7", "refinar el issue 7", "pasalo a Ready", "/tomtom:refine 7" o se pegue la URL de un issue para refinarlo. No usar para implementar un issue (tomtom:implement) ni para crear issues desde requisitos (tomtom:backlog).'
argument-hint: <número o URL del issue>
allowed-tools: Bash(gh issue view *) Bash(gh api graphql *) Bash(gh api rate_limit *) Bash(bash "${CLAUDE_PLUGIN_ROOT}/scripts/item-move.sh" *)
---

# /tomtom:refine

Lleva un issue de Backlog a Ready en esta sesión. El resultado es un issue que **se sostiene solo**:
una sesión nueva tiene que poder implementarlo sin preguntar nada que ya se haya decidido. Si la
implementación pregunta algo ya decidido, el refinamiento quedó corto.

Reglas de toda la skill:

- **No se tocan los archivos del repo.** Nada de crear, editar ni commitear archivos, ni cambiar de
  rama. Lo único que se escribe es en GitHub (el issue, issues nuevos, relaciones y campos del
  Project). Las pruebas van al scratchpad o son de solo lectura.
- Respetá el idioma y las reglas del `CLAUDE.md` del proyecto.
- Si un comando o script sale con código distinto de 0, mostrá su mensaje y no reintentes a ciegas.
- Nunca commit, push ni merge.

## 1. Issue

Sacá el número de `$ARGUMENTS`: acepta `7`, `#7` o la URL del issue (`.../issues/7`). Si viene vacío o
no tiene un número, pedí el número y pará.

## 2. Config

La config es `$TOMTOM_CONFIG` si está definida; si no, `<raíz del repo>/.claude/tomtom.json`
(`git rev-parse --show-toplevel`). Leé lo que hace falta con el jq de `gh` (no hay `jq` instalado):

```bash
cfg="${TOMTOM_CONFIG:-$(git rev-parse --show-toplevel)/.claude/tomtom.json}"
gh api rate_limit --jq "$(cat "$cfg") | [.mode, .repo, (.fields.status.id // \"-\"), (.fields.size.id // \"-\"), (.fields.type.name // \"-\")] | @tsv"
```

Si el archivo no existe, está vacío o no tiene `fields.status`, **pará antes de empezar** y decí
dónde la buscaste (la ruta exacta) y que la crea `tomtom:setup` o se copia de
`${CLAUDE_PLUGIN_ROOT}/templates/tomtom.json.tmpl` y se completa con los IDs del Project.

Guardá `mode` (`code` o `docs`), `repo` y si existen los campos `size` y `type`.

## 3. Estado

```bash
gh issue view <n> -R <repo> --json number,title,body,state,comments,blockedBy,blocking,parent,projectItems
```

Según el Status (`projectItems[].status.name`) y `state`:

- **Backlog o sin Status:** seguí.
- **Ready:** avisá que ya está refinado y preguntá con `AskUserQuestion` si lo refinás de nuevo. Si
  no, pará.
- **In progress, In review, Done o cerrado:** pará sin plantear decisiones. Explicá que un issue que
  ya se empezó no se re-refina: lo nuevo va como issue nuevo a Backlog.

## 4. Contexto

Leé, antes de plantear nada:

- `CLAUDE.md` del proyecto y `docs/flujo.md` si existe.
- Los ADRs de `docs/decisions/`. Las decisiones que ya tomaron **no se reabren**: van al Contexto
  del issue con el link al ADR.
- El cuerpo y los comentarios del issue. Los comentarios cuentan como notas para el refinamiento.
- Los issues que menciona o con los que se relaciona: bloqueos, padre, hermanos. Un issue hermano
  ya refinado es el mejor modelo de formato y nivel de detalle.
- El código o los entregables que va a tocar.

## 5. Comprobar

Verificá contra la realidad lo que el issue da por hecho: versiones de herramientas, respuestas de
APIs, comandos, archivos y su contenido actual. Usá pruebas en el scratchpad o de solo lectura.
Anotá lo que comprobaste (con fecha y versiones) para el Contexto del issue.

Lo que no se pueda comprobar ahora se dice explícitamente y se convierte en un criterio de
aceptación para la implementación.

## 6. Decisiones

Hacé la lista de lo que hay que decidir para que la implementación no pregunte nada. Lo que tiene un
default obvio o se deduce del código no se pregunta: se decide y se anota en la tabla.

Planteá el resto con `AskUserQuestion`, una decisión por pregunta (hasta 4 preguntas por llamada):

- 2 a 4 opciones, la recomendada primera con "(Recomendado)" al final del label.
- Cada pregunta se entiende sola: nombra el issue y el tema (`Skill X (#7): ¿...?`).
- La descripción de cada opción dice qué implica y por qué conviene o no.

Cada decisión va a la tabla con sus alternativas descartadas y su porqué. Si una decisión trasciende
el issue (aplica a otros issues o a todo el proyecto), anotala como "va al ADR NNNN", con el número
siguiente al último de `docs/decisions/`, y sumá el archivo del ADR a "Plan y archivos". **No lo
crees:** lo crea la implementación con `${CLAUDE_PLUGIN_ROOT}/templates/adr.md`.

## 7. Tamaño

Estimá XS, S, M, L o XL. Si da L o más, proponé la partición en hijos de tamaño ≤ M y, con OK:

1. Creá cada hijo con la plantilla `backlog.md` (paso 8), con las decisiones comunes ya tomadas y el
   link al padre:
   `gh issue create -R <repo> --parent <n> --title "<título>" --body-file <archivo del scratchpad>`
2. Movelo a Backlog y fijale el Size estimado (paso 10).
3. El padre se reescribe igual con `refined.md`: contexto, decisiones comunes, la partición en "Plan y
   archivos" (un renglón por hijo con su número) y Tamaño L o XL. Pasa a Ready:
   `ready-issues.sh` lo ignora mientras tenga hijos abiertos.

Cada hijo se refina después en su propia sesión.

## 8. Escribir

**Plantilla:** `.github/ISSUE_TEMPLATE/refined.md` del proyecto si existe; si no,
`${CLAUDE_PLUGIN_ROOT}/templates/ISSUE_TEMPLATE/refined.md`. Para issues nuevos, `backlog.md` con el
mismo orden de búsqueda.

Al completarla:

- Borrá el front matter y todos los comentarios HTML (`<!-- ... -->`).
- En "Plan y archivos" y "Cómo se verifica", seguí solo la guía del modo de la config (`code` o
  `docs`).
- Mantené las diez secciones en su orden y el pie `_Refinado con tomtom:refine._`.
- Contexto: por qué existe, decisiones previas con sus ADRs, referencias y lo comprobado en el paso 5.
- Plan y archivos: lista **cerrada** (crear, modificar, borrar) con lo que cambia en cada uno.
- Criterios de aceptación: cada uno se verifica con un sí o un no. En modo `code`, incluí que los
  cambios queden en un PR con `Closes #<n>` en el cuerpo del commit de squash.
- Cómo se verifica: comandos exactos con su resultado esperado (`code`), o qué tiene que verse,
  contra qué fuente y quién aprueba (`docs`).

Escribí el cuerpo en un archivo del scratchpad y subilo directo, sin pedir OK del borrador (las
decisiones ya se aprobaron; GitHub guarda el historial):

```bash
gh issue edit <n> -R <repo> --body-file <archivo>
```

Mantené el título salvo que el refinamiento lo haya dejado incorrecto.

**Bloqueos:** los que aparecen al refinar se marcan como relación nativa, con OK:
`gh issue edit <n> -R <repo> --add-blocked-by <m>` (o `--add-blocking <m>`). Un issue con bloqueos
abiertos puede pasar a Ready si están marcados así.

**Hallazgos fuera de alcance:** proponelos como issues nuevos con `backlog.md` y, con OK, crealos
(`gh issue create -R <repo> --title ... --body-file ...`) y sumalos al Project con
`item-move.sh <m> Backlog`. Van en "Fuera de alcance" con su número.

## 9. Definition of Ready

Releé el cuerpo que quedó en GitHub (`gh issue view <n> -R <repo> --json body`) y recorré la DoR, un
punto por línea, con "ok" o lo que falla:

- Contexto y objetivo claros.
- Decisiones tomadas, con alternativas descartadas y su porqué.
- Alcance y fuera de alcance explícitos.
- Criterios de aceptación verificables con sí o no.
- Plan con la lista cerrada de archivos o entregables.
- Cómo se verifica, con comandos o fuente concreta.
- Sin dependencias abiertas, o marcadas como bloqueo nativo.
- Tamaño ≤ M, o partido en sub-issues (paso 7).
- Ningún criterio choca con una decisión, y nada de lo que se da por hecho quedó sin comprobar ni
  convertido en criterio.

Si falla un punto, corregí el cuerpo y volvé a chequear antes de seguir.

## 10. Tablero

Con el script del plugin (lee la misma config):

```bash
bash "${CLAUDE_PLUGIN_ROOT}/scripts/item-move.sh" <n> Ready
bash "${CLAUDE_PLUGIN_ROOT}/scripts/item-move.sh" <n> --field size <XS|S|M|L|XL>
```

- Size siempre. Si la config no tiene `fields.size`, salteálo y avisá.
- Tipo solo si está vacío y la config tiene `fields.type`. Para saberlo:

  ```bash
  gh api graphql -f query='query($o:String!,$r:String!,$n:Int!,$f:String!){repository(owner:$o,name:$r){issue(number:$n){projectItems(first:20){nodes{project{id} v:fieldValueByName(name:$f){... on ProjectV2ItemFieldSingleSelectValue{name}}}}}}}' -f o=<owner> -f r=<nombre del repo> -F n=<n> -f f=<fields.type.name>
  ```

  Si está vacío en el item del Project de la config, proponé el tipo (con las opciones de la config)
  y fijalo con `item-move.sh <n> --field type <tipo>`.
- Flujo, si la config tiene `fields.flow`: proponé `lite` (atómico, chico, sin decisiones abiertas y
  sin riesgo) o `full` y fijalo con `item-move.sh <n> --field flow <lite|full>`.
- Priority no se toca: es de la coordinación.

Mostrá la salida de cada llamada.

## 11. Cierre

Resumen corto: link al issue, tamaño, decisiones principales, issues creados y bloqueos marcados.

Después preguntá con `AskUserQuestion` dónde sigue la implementación, con estas opciones:

1. **Otra sesión (Recomendado):** la implementación arranca limpia y pone a prueba el issue.
   Terminá con el comando para pegar en la sesión nueva: `/tomtom:implement <n>`.
2. **Esta sesión:** seguí con `tomtom:implement <n>` si está instalada; si no, implementá siguiendo
   el issue al pie de la letra.

No abras sesiones nuevas desde esta skill.
