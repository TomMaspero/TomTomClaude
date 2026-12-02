# 0003. Skill de arranque de proyecto: `setup`

- **Estado:** Aceptada
- **Fecha:** 2026-12-02
- **Issue:** #1

## Contexto

Hace falta una skill que configure un proyecto nuevo con el flujo: tablero, campos, plantillas, CLAUDE.md y config por proyecto (sección 6 de `docs/flujo.md`). El plan dejaba abierto el nombre entre `setup`, `kickoff`, `init` y `start`.

## Decisión

La skill se llama `setup` y se invoca como `tomtom:setup`. El prefijo del plugin deja claro de qué es la configuración.

## Alternativas descartadas

- **`kickoff`:** más explícito sobre "arranque de proyecto", pero se prefirió el nombre convencional.
- **`init`:** choca con el `/init` nativo de Claude Code, que genera el CLAUDE.md.
- **`start`:** ambiguo, se puede leer como "empezar un issue".

## Consecuencias

- La skill vive en `skills/setup/SKILL.md` y se implementa en #10 junto con `scripts/project-create`.
- La documentación tiene que aclarar que `setup` configura un proyecto con el flujo, no instala ni configura el plugin.
