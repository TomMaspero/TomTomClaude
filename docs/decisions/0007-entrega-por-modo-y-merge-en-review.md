# 0007. Entrega según el modo y merge en review

- **Estado:** Aceptada
- **Fecha:** 2026-12-02
- **Issue:** #6

## Contexto

`implement` deja el entregable de un issue y `review` lo revisa (etapas 4 y 5 de `docs/flujo.md`). Hacía falta fijar quién mergea en `code` y qué deja implement en `docs`, donde los entregables pueden ser binarios (diapositivas, planillas) y un diff no sirve para revisarlos. El repo arma el cuerpo del squash con los mensajes de los commits (`squash_merge_commit_message: COMMIT_MESSAGES`), así que `Closes #n` tiene que ir en el commit para que el merge cierre el issue.

## Decisión

- **Quién mergea:** `implement` no mergea nunca. En `code` deja la rama, un commit con `Closes #n` en su cuerpo y un PR abierto, y pasa el issue a In review. El merge (squash con `Closes #n` en el cuerpo, espera al workflow "Item closed" y chequeo de Done) es de `tomtom:review`, después de la QA y con OK.
- **Entrega en `docs`:** sin rama, sin commit y sin PR. Los entregables quedan en `deliverablesPath` (o donde diga el issue), sin commitear si viven en el repo, e `implement` comenta en el issue la lista de archivos y qué cambió en cada uno (descrito en texto para los binarios), el resultado de los criterios y que están sin commitear. `review` los revisa y, al aprobar, commitea con OK.

## Alternativas descartadas

- **implement mergea con OK:** mezcla implementar y revisar en la misma sesión y deja a review sin rol en `code`.
- **PR también en `docs`:** el diff de binarios no sirve para revisar y suma ceremonia.
- **Commit directo a la default en `docs`:** cierra el issue antes de la revisión.
- **Commit en rama sin PR en `docs`:** el merge queda fuera de GitHub.

## Consecuencias

- `skills/implement/SKILL.md` (#6) termina en In review, con el PR abierto o el comentario hecho.
- `tomtom:review` (#7) hace el merge en `code` y el commit en `docs`, y comprueba que el issue se cerró y pasó a Done.
- Un issue no llega a Done sin pasar por review.
