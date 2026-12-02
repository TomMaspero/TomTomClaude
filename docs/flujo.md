# Flujo TomTom's

Referencia breve del flujo tal como lo implementa el plugin `tomtom`. Las decisiones y su porqué están en [decisions/](decisions/).

## Etapas

| Etapa | Skill | Status | Qué hace |
|---|---|---|---|
| Arranque | `tomtom:setup` | — | Crea (o toma) el Project, escribe `.claude/tomtom.json` y deja plantillas y carpetas en el repo |
| 1. Backlog | `tomtom:backlog` | → Backlog | De `docs/requirements/` a issues crudos con `backlog.md` |
| 2. Coordinación | `tomtom:coordinate` | — | Elige un tramo, marca bloqueos y prioridades, da el comando de cada sesión |
| 3. Refinamiento | `tomtom:refine <n>` | Backlog → Ready | Decisiones, issue reescrito con `refined.md`, chequeo de la DoR |
| 4. Implementación | `tomtom:implement <n>` | Ready → In progress → In review | Ejecuta la lista cerrada del issue y deja el entregable, sin mergear |
| 5. Revisión | `tomtom:review <n>` | In review → Done | QA contra los criterios y la DoD, arreglos, merge (o commit) y chequeo de Done |

Un issue por sesión. Refinar e implementar van, por defecto, en sesiones distintas. Las skills no abren sesiones: dan el comando para la siguiente.

## Dos caminos: full y lite

El campo **Flujo** del Project dice qué camino toma cada issue (sin valor, cuenta como `full`):

- **`full`:** refine → implement → review, en sesiones distintas. Para lo complejo, prioritario o con decisiones abiertas.
- **`lite`:** `tomtom:lite` decide lo razonable sin refinar, implementa, mergea y comprueba Done, uno o varios issues en la misma sesión. Para lo atómico, chico, sin decisiones abiertas y sin riesgo.

`backlog` y `refine` proponen el valor de Flujo al crear o refinar un issue.

## Principios

1. **El issue refinado se sostiene solo.** Si la implementación pregunta algo ya decidido, el refinamiento quedó corto.
2. **Lo que aparece fuera de alcance va a Backlog** como issue nuevo; no agranda el issue actual.
3. **Las decisiones transversales van a un ADR** en `docs/decisions/` (plantilla `templates/adr.md`).
4. **Lo aprendido vuelve al `CLAUDE.md`** del proyecto.
5. **Lo automatizable se automatiza:** los workflows del Project agregan issues y mueven a Done al cerrar.

## Modos

Cada proyecto declara su modo en `.claude/tomtom.json` (ADR 0004). El campo Tipo del Project solo clasifica.

| | `code` | `docs` |
|---|---|---|
| Entregable de implement | Rama + PR con `Closes #n` en el commit | Archivos sin commitear y un comentario en el issue |
| Cierre en review | Merge con squash del PR | Commit y push de los archivos (o `gh issue close` si viven fuera del repo) |

Las fallas de la QA se arreglan en review si la sesión está en la rama del PR (ADR 0008).

## Tablero

- **Status:** Backlog → Ready → In progress → In review → Done.
- **Priority:** P0, P1, P2 (la fija coordinate). **Size:** XS a XL (L o más se parte en sub-issues). **Tipo:** code, docs, research, infra. **Flujo:** lite, full.
- **Dependencias:** sub-issues y bloqueos nativos de GitHub. `scripts/ready-issues.sh` lista lo que está en Ready sin bloqueos ni sub-issues abiertos.
- **Workflows:** Auto-add to project (se activa a mano: no hay API), Item closed y Pull request merged (mueven a Done).

## Definition of Ready

Contexto y objetivo claros; decisiones con alternativas descartadas; alcance y fuera de alcance; criterios verificables con sí o no; lista cerrada de archivos o entregables; cómo se verifica; dependencias cerradas o marcadas como bloqueo; tamaño ≤ M.

## Definition of Done

Criterios verificados uno por uno; entregable enlazado (PR o comentario); hallazgos convertidos en issues; ADR si hubo una decisión transversal; `CLAUDE.md` actualizado si se aprendió algo reutilizable.

## Archivos en cada proyecto

```
CLAUDE.md                        # con el bloque del flujo entre <!-- tomtom:start/end -->
.claude/tomtom.json              # repo, modo, IDs del Project y sus campos
.github/ISSUE_TEMPLATE/          # backlog.md y refined.md
docs/requirements/               # lo que lee tomtom:backlog
docs/decisions/                  # ADRs
```

## Pendiente

Las alternativas de tablero (Project plantilla, vista multi-repo, Linear, backlog en markdown) se investigan en el #13.
