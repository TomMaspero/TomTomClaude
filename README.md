# TomTom's (`tomtom`)

Plugin de Claude Code para trabajar de forma atómica con GitHub Projects: un issue por sesión, de los requisitos al merge. Sirve para proyectos de código y de documentos. El flujo está en [docs/flujo.md](docs/flujo.md).

## Prerrequisitos

- [Claude Code](https://claude.com/claude-code) y [GitHub CLI](https://cli.github.com/) (`gh`) autenticado con permiso sobre Projects: `gh auth refresh -s project`.
- Git Bash (o cualquier bash) para los scripts. No hace falta `jq`: se usa el de `gh`.

## Instalación

```bash
claude plugin marketplace add TomMaspero/TomTomClaude
claude plugin install tomtom@tomtom
```

Para actualizar: `claude plugin marketplace update tomtom` y `claude plugin update tomtom@tomtom`.

## Uso

En la raíz del repo del proyecto:

| Skill | Para qué |
|---|---|
| `/tomtom:setup` | Una vez por proyecto: crea el Project, la config `.claude/tomtom.json`, las plantillas y las carpetas de `docs/`. Después, activar a mano el workflow "Auto-add to project". |
| `/tomtom:backlog` | Genera los issues iniciales en Backlog desde `docs/requirements/`. |
| `/tomtom:coordinate` | Ordena un tramo del backlog, marca bloqueos y prioridades y da el comando de cada sesión. |
| `/tomtom:refine <n>` | Refina un issue y lo pasa a Ready. |
| `/tomtom:implement <n>` | Lo implementa y lo deja en In review con su PR (o los archivos, en modo `docs`). |
| `/tomtom:review <n>` | QA, arreglos, merge con OK y chequeo de Done. |
| `/tomtom:lite [n ...]` | Camino corto para issues simples (Flujo = `lite`): implementa, mergea y comprueba Done sin refinar. |

**Cuándo usar cada camino:** `lite` para lo atómico, chico y sin decisiones abiertas; el resto, `full` (refine → implement → review). Lo decide el campo Flujo del Project, que proponen `backlog` y `refine`.

Cada skill también se dispara en lenguaje natural ("refiná el #7", "qué sigue", "revisá el #7").

Scripts (los usan las skills; también se pueden correr a mano desde el proyecto):

- `scripts/project-create.sh <owner/repo> [--mode code|docs]` o `--from <número>`: crea el Project o escribe la config de uno existente.
- `scripts/item-move.sh <n> <Status>` o `--field <clave> <opción>`: mueve un issue en el Project.
- `scripts/ready-issues.sh`: issues listos para arrancar.

## Desarrollo

`claude --plugin-dir .` prueba el plugin sin instalarlo y `claude plugin validate --strict .` lo valida. Más en [CLAUDE.md](CLAUDE.md).
