# TomTom's Claude Plugin

## Qué es

El plugin `tomtom` ("TomTom's") de Claude Code: un flujo de trabajo atómico con GitHub Projects (backlog, refinamiento, implementación y revisión, un issue por sesión). El repo es a la vez el plugin y su marketplace (`tomtom@tomtom`). El diseño está en [docs/flujo.md](docs/flujo.md) y las decisiones en [docs/decisions/](docs/decisions/).

## Estructura

```
.claude-plugin/   plugin.json y marketplace.json (el plugin vive en la raíz, "source": "./")
skills/           skills del plugin, una carpeta por skill con su SKILL.md
templates/        plantillas que las skills dejan en cada proyecto
scripts/          scripts bash que usan las skills
docs/             flujo.md (diseño) y decisions/ (ADRs)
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

## Trampas conocidas

- `gh project item-list` y `projectV2.items` devuelven 0 items en este Project: el item se lee desde el issue (`issue.projectItems` en GraphQL) y se edita con `gh project item-edit`.
- Al mergear con squash, el cuerpo del commit tiene que incluir `Closes #n`. Con un `--body` propio sin la palabra clave, el issue no se cierra (pasó con #2 y #3), aunque el PR esté vinculado. El `(#n)` del título no cierra.
- Después del merge, esperar unos segundos y comprobar que el issue se cerró y que el workflow "Item closed" lo pasó a Done. Mover a mano solo si no pasó, y avisarlo.
- Con `version` fijada en `plugin.json`, la instalación desde GitHub no ve los cambios hasta que se sube. Hoy no se fija: cada commit de `main` cuenta como versión.
- `claude plugin validate --strict` termina con código 1 por dos avisos que se aceptan: falta `version` (decisión de arriba) y `CLAUDE.md` en la raíz del plugin (la raíz del plugin es la del repo). Cualquier otro aviso es un error real.
- Instalado desde la ruta local, el plugin no se lee en vivo: se copia a `~/.claude/plugins/cache/tomtom/tomtom/<sha de HEAD>`. Para ver cambios, usar `claude --plugin-dir .` o reinstalar.
