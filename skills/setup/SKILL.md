---
name: setup
description: 'Configura un proyecto con el flujo TomTom''s: crea (o toma) el GitHub Project con Status, Priority, Size y Tipo, escribe .claude/tomtom.json y deja en el repo el bloque del flujo en CLAUDE.md, las plantillas de issue y las carpetas docs/requirements y docs/decisions. Usar cuando se pida "configurá el flujo en este proyecto", "arrancá el proyecto con tomtom", "creá el tablero" o "/tomtom:setup". No instala ni configura el plugin. No usar para crear issues (tomtom:backlog).'
argument-hint: <opcional: owner/repo y modo code|docs>
allowed-tools: Bash(gh auth status *) Bash(gh repo view *) Bash(gh project list *) Bash(git status *)
---

# /tomtom:setup

Deja un repo listo para el flujo. Se corre una vez por proyecto, en la raíz del repo.

Reglas: respetá el idioma del proyecto; si un comando sale con código distinto de 0, mostrá el mensaje
y no reintentes a ciegas; commit solo con OK.

## 1. Prerrequisitos

- `gh auth status`: el token tiene que tener el scope `project`. Si no, pedí al usuario que corra
  `gh auth refresh -s project` y pará.
- Repo: `gh repo view --json nameWithOwner --jq .nameWithOwner` (o el de `$ARGUMENTS`). Si no hay
  repo en GitHub, pará: el flujo necesita uno.
- Si ya existe `.claude/tomtom.json`, avisá y pará: el proyecto ya está configurado.

## 2. Preguntas

Con `AskUserQuestion`, en una sola llamada:

- **Modo:** `code` (rama + PR) o `docs` (archivos, sin PR). Recomendá según lo que haya en el repo.
- **Project:** crear uno nuevo (Recomendado) o usar uno existente (`gh project list --owner <owner>`).

## 3. Project y config

```bash
bash "${CLAUDE_PLUGIN_ROOT}/scripts/project-create.sh" <owner/repo> --mode <modo>
# o, con un Project existente:
bash "${CLAUDE_PLUGIN_ROOT}/scripts/project-create.sh" <owner/repo> --from <número> --mode <modo>
```

Un Project existente tiene que tener Status con Backlog, Ready, In progress, In review y Done; si no,
avisá qué falta. Si el modo es `docs` y los entregables viven en otra carpeta, completá
`deliverablesPath` en la config.

## 4. Archivos

Copiá desde `${CLAUDE_PLUGIN_ROOT}/templates/`, sin pisar lo que ya exista:

| Destino | Origen |
|---|---|
| `CLAUDE.md` | `CLAUDE.md.tmpl` con `{{project_name}}`, `{{repo}}`, `{{mode}}`, `{{project_number}}` y `{{project_url}}` reemplazados. Si ya hay `CLAUDE.md`, solo agregá (o reemplazá) el bloque entre `<!-- tomtom:start -->` y `<!-- tomtom:end -->`. |
| `.github/ISSUE_TEMPLATE/backlog.md` | `ISSUE_TEMPLATE/backlog.md` |
| `.github/ISSUE_TEMPLATE/refined.md` | `ISSUE_TEMPLATE/refined.md` |
| `docs/requirements/.gitkeep` | vacío |
| `docs/decisions/.gitkeep` | vacío, si la carpeta no existe |

## 5. Pasos manuales

Decile al usuario que active en el Project (`<url>/workflows`):

- **Auto-add to project** para el repo, con el filtro `is:issue is:open`: no se puede por API.
- Que **Item closed** y **Pull request merged** estén activos (vienen activos por defecto): mueven a
  Done.

## 6. Cierre

Mostrá `git status --short` y proponé un commit (`Configura el flujo TomTom's`) con OK. Después, el
siguiente paso: cargar los requisitos en `docs/requirements/` y correr `/tomtom:backlog`.
