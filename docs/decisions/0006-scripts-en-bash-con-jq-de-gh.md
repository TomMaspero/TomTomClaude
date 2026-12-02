# 0006. Scripts en bash, con el jq interno de `gh` para leer JSON

- **Estado:** Aceptada
- **Fecha:** 2026-12-02
- **Issue:** #4

## Contexto

Las skills usan scripts para hablar con GitHub (`item-move`, `ready-issues` y, más adelante, `project-create`). Se trabaja en Windows, sin `jq` instalado, y el plugin tiene que andar también en mac y Linux. Los scripts leen `.claude/tomtom.json` (ADR 0005), así que necesitan parsear JSON sin dependencias extra.

## Decisión

Los scripts del plugin son bash (`scripts/*.sh`) y se invocan como `bash <ruta>`. En Windows corren en Git Bash, que Claude Code ya exige.

Para leer JSON local se usa el jq que trae `gh`: el archivo se pasa como literal en la expresión, sobre el endpoint `rate_limit`, que no gasta cuota (`gh api rate_limit --jq "$(cat archivo) | .project.id"`). La función `cfg` de `scripts/lib.sh` lo encapsula. Las únicas dependencias son bash, las coreutils de Git Bash y `gh`.

## Alternativas descartadas

- **PowerShell:** en mac y Linux obliga a instalar `pwsh`.
- **Bash y PowerShell:** duplica cada script.
- **`node -e` o `python`:** ninguno es requisito de Claude Code (el instalador nativo no trae node).
- **`sed` sobre un formato canónico:** se rompe si alguien edita la config a mano.

## Consecuencias

- Leer la config cuesta una llamada de red (unos 0,7 s): cada script agrupa lo que necesita en una sola llamada a `cfg`.
- El jq de `gh` es gojq: no preserva el orden de las claves y no tiene `keys_unsorted`.
- `project-create` (#10) sigue este mismo patrón y reusa `scripts/lib.sh`.
