# 0002. Nombres de las skills sin sufijo

- **Estado:** Aceptada
- **Fecha:** 2026-12-02
- **Issue:** #1

## Contexto

`docs/flujo.md` proponía nombrar las skills con el sufijo del plugin (`refine-atomo`) para reconocerlas en listados y búsquedas. Claude Code ya muestra las skills de un plugin con su nombre delante (`tomtom:refine`, ver ADR 0001).

## Decisión

Las skills no llevan sufijo. Los nombres son `setup`, `backlog`, `coordinate`, `refine`, `implement` y `review`, más `status` si se suma. Se invocan como `tomtom:<skill>`.

## Alternativas descartadas

- **Sufijo `-tomtom` (`refine-tomtom`):** con el prefijo del plugin quedaría `tomtom:refine-tomtom`, redundante y largo. El plugin de albor, que ya funciona, tampoco usa sufijo.

## Consecuencias

- Las carpetas de skills son `skills/<skill>/SKILL.md` (`skills/refine/SKILL.md`, etc.).
- Las skills #5 a #9 usan estos nombres.
- Si un nombre choca con un comando nativo de Claude Code, se resuelve con un ADR nuevo (por eso la skill de arranque no se llama `init`, ver ADR 0003).
