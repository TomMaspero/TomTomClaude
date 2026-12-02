# 0005. Archivo de config por proyecto: `.claude/tomtom.json`

- **Estado:** Aceptada
- **Fecha:** 2026-12-02
- **Issue:** #1

## Contexto

Las skills no deberían redescubrir en cada sesión los IDs del Project, de sus campos y de sus opciones (`gh project item-edit` los necesita). Por eso cada proyecto guarda una config con esos IDs, el modo (ver ADR 0004) y otras convenciones. El plan la llamaba `atomo.json` como nombre provisorio.

## Decisión

La config vive en `.claude/tomtom.json`, en la raíz del repo del proyecto. El nombre coincide con el slug del plugin (ver ADR 0001).

## Alternativas descartadas

- **`.tomtom.json` en la raíz:** más visible, pero suma un archivo a la raíz de cada repo.
- **`.claude/tomtom/config.json`:** una carpeta propia no se justifica mientras haya un solo archivo.

## Consecuencias

- El esquema se define en #4, a partir del borrador de la sección 6 de `docs/flujo.md`. La plantilla es `templates/tomtom.json.tmpl`.
- `tomtom:setup` (#10) escribe este archivo y los scripts (`item-move`, `ready-issues`) lo leen.
