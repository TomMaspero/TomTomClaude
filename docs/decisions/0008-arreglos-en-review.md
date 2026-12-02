# 0008. Las fallas de la QA se arreglan en review

- **Estado:** Aceptada
- **Fecha:** 2026-12-02
- **Issue:** #7

## Contexto

`tomtom:review` hace la QA de un issue en In review leyendo el diff, sin correr nada del PR. Hacía falta decidir qué pasa cuando un criterio falla: si el issue vuelve a implement o se arregla en la misma sesión. `tomtom:implement` hoy no sabe retomar una rama que ya tiene PR.

## Decisión

Las fallas se arreglan en la misma sesión de review, sin devolver el issue a implement, solo si la sesión ya está en la rama del PR (`code`) o en la carpeta de los archivos (`docs`). El arreglo respeta la lista cerrada del issue y va en un commit propio (`Corrige <qué> (#n)`) antes del merge. Si la sesión no está en la rama, review para, lista las fallas y dice desde qué rama volver a correrla; el issue queda en In review.

## Alternativas descartadas

- **Devolver a In progress con un comentario:** obliga a otra vuelta de implement, que no sabe retomar una rama con PR.
- **Devolver a Ready:** implement crearía otra rama y otro PR.
- **`gh pr checkout` o un worktree para arreglar:** cambia la carpeta de trabajo sin que el usuario lo pida; se descartó.

## Consecuencias

- `implement` no necesita retomar issues devueltos.
- Para poder arreglar, review conviene correrla en la rama del PR.
