# 0001. Slug técnico del plugin: `tomtom`

- **Estado:** Aceptada
- **Fecha:** 2026-12-02
- **Issue:** #1

## Contexto

El nombre visible del plugin es "TomTom's". Claude Code necesita además un nombre técnico en `.claude-plugin/plugin.json`, que también es el prefijo con el que muestra las skills del plugin (`<slug>:<skill>`). Ese nombre tiene que ser kebab-case, así que el apóstrofo no es válido.

## Decisión

El slug es `tomtom`. Va en `plugin.json` (`"name": "tomtom"`) y las skills se invocan como `tomtom:refine`, `tomtom:implement`, etc. El nombre visible sigue siendo "TomTom's".

## Alternativas descartadas

- **`tomtoms`:** más fiel al nombre visible, pero se lee mal como prefijo (`tomtoms:refine`).
- **`atomo`:** era el nombre provisorio de `docs/flujo.md`. Desacopla el slug del nombre visible sin ganar nada a cambio.

## Consecuencias

- `plugin.json` y `marketplace.json` (#2) usan `tomtom`.
- El archivo de config por proyecto toma el mismo nombre (ver ADR 0005).
- Las menciones a `atomo` en `docs/flujo.md` se actualizan en #12.
