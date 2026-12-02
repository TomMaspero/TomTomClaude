# TomTom's Claude Plugin

## Qué es

El plugin `tomtom` ("TomTom's") de Claude Code: un flujo de trabajo atómico con GitHub Projects (backlog, refinamiento, implementación y revisión, un issue por sesión). El repo es a la vez el plugin y su marketplace (`tomtom@tomtom`). El diseño está en [docs/flujo.md](docs/flujo.md) y las decisiones en [docs/decisions/](docs/decisions/).

## Estructura

```
.claude-plugin/   plugin.json y marketplace.json (el plugin vive en la raíz, "source": "./")
skills/           skills del plugin, una carpeta por skill con su SKILL.md
templates/        plantillas que las skills dejan en cada proyecto
scripts/          scripts bash que usan las skills
docs/             flujo.md (referencia del flujo) y decisions/ (ADRs)
```

## Cómo se trabaja

- Backlog en el GitHub Project 6 de TomMaspero: Backlog → Ready → In progress → In review → Done.
- Un issue por sesión. Se refina antes de implementar.
- Lo que aparece durante la implementación y queda fuera de alcance va como issue nuevo a Backlog.
- Las decisiones transversales van a un ADR en `docs/decisions/`.
- Todo en español.
- Sin commit, push ni merge sin OK explícito.

## Comandos

- `claude plugin validate --strict .`: valida plugin y marketplace.
- `claude --plugin-dir .`: prueba el plugin sin instalarlo. Ojo: reemplaza en silencio a la copia instalada con el mismo nombre.
- `/reload-plugins`: recarga los plugins en la sesión.
- `claude plugin list` y `claude plugin details tomtom`: estado de la instalación.
- `bash scripts/item-move.sh <n> <Status>` (o `--field <clave> <opción>`): mueve un issue en el Project según `.claude/tomtom.json`.
- `bash scripts/ready-issues.sh`: issues en Ready sin bloqueos ni sub-issues abiertos.
- `bash scripts/project-create.sh <owner/repo> [--mode code|docs]` (o `--from <número>`): crea el Project con sus campos, lo vincula y escribe `.claude/tomtom.json`; con `--from`, solo la config.
- `/tomtom:setup`: configura un proyecto con el flujo (Project, config, bloque de `CLAUDE.md`, plantillas de issue y carpetas de `docs/`).
- `/tomtom:refine <n>` (o "refiná el #n"): refina un issue y lo pasa a Ready, sin tocar archivos del repo.
- `/tomtom:implement <n>` (o "implementá el #n"): pasa un issue de Ready a In progress, lo implementa y lo deja en In review con su PR, sin mergear.
- `/tomtom:review <n>` (o "revisá el #n"): hace la QA de un issue en In review leyendo el diff, arregla lo que falle si está en la rama del PR y, con OK, mergea (o commitea en `docs`) y comprueba que llegó a Done.
- `/tomtom:lite [n ...]` (o "cerrá los lite"): implementa, mergea y lleva a Done los issues con Flujo `lite`, sin refinar.
- `/tomtom:coordinate` (o "qué sigue"): ordena un tramo del backlog, marca bloqueos y prioridades y da el comando de cada sesión.
- `/tomtom:backlog` (o "armá el backlog"): genera issues crudos en Backlog desde `docs/requirements/`, con OK.

## Trampas conocidas

- `gh project item-list` y `projectV2.items` llegaron a devolver 0 items en este Project (el 2026-12-02 ya funcionaban). Los scripts no dependen de eso: leen el item desde el issue (`issue.projectItems` en GraphQL) y lo editan con `gh project item-edit`.
- No hay `jq` instalado: los scripts leen JSON con el jq interno de `gh` (`gh api rate_limit --jq "$(cat f) | expr"`, ADR 0006). Es gojq: no tiene `keys_unsorted` y ordena las claves.
- `issueDependenciesSummary.blockedBy` cuenta solo los bloqueos abiertos; `totalBlockedBy`, todos.
- Al mergear con squash, el cuerpo del commit tiene que incluir `Closes #n`. Con un `--body` propio sin la palabra clave, el issue no se cierra (pasó con #2 y #3), aunque el PR esté vinculado. El `(#n)` del título no cierra. Con la palabra clave (#1, #4), se cierra al instante.
- El workflow "Item closed" del Project mueve a Done al cerrarse el issue, pero tarda unos segundos (el #10 pasó un rato por "In progress" ya cerrado). Comprobar con una espera corta antes de mover a mano.
- Con `version` fijada en `plugin.json`, la instalación desde GitHub no ve los cambios hasta que se sube. Hoy no se fija: cada commit de `main` cuenta como versión.
- `claude plugin validate --strict` termina con código 1 por dos avisos que se aceptan: falta `version` (decisión de arriba) y `CLAUDE.md` en la raíz del plugin (la raíz del plugin es la del repo). Cualquier otro aviso es un error real.
- Instalado desde la ruta local, el plugin no se lee en vivo: se copia a `~/.claude/plugins/cache/tomtom/tomtom/<sha de HEAD>`. Para ver cambios, usar `claude --plugin-dir .` o reinstalar.
