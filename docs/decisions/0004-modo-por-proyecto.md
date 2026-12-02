# 0004. Modo del proyecto (`code` o `docs`) declarado por proyecto

- **Estado:** Aceptada
- **Fecha:** 2026-12-02
- **Issue:** #1

## Contexto

El plugin tiene que servir para proyectos de código y para proyectos de documentos o entregables. El entregable, la revisión, el paso a Done y el "cómo se prueba" cambian según el modo (tabla de la sección 4 de `docs/flujo.md`). El plan dejaba abierto si el modo se declara por proyecto, por issue (campo Tipo del Project) o en ambos lados.

## Decisión

Cada proyecto declara un único modo, `code` o `docs`, en su config (`.claude/tomtom.json`, ver ADR 0005). Las skills `implement` y `review` se adaptan a ese modo.

El campo **Tipo** del Project (code, docs, research, infra) queda como clasificación de los issues y **no cambia el comportamiento de las skills**.

## Alternativas descartadas

- **Por issue (solo el campo Tipo):** obliga a completar Tipo en todos los issues para que las skills sepan qué hacer.
- **Ambos (default del proyecto que cada issue puede pisar):** más flexible, pero suma lógica a las skills que la v1 no necesita.

## Consecuencias

- Las skills leen el modo de la config, no de cada issue.
- Un proyecto mixto (como el CanSat, con firmware y documentación) elige el modo de su entregable principal.
- Si eso no alcanza en la práctica, se reabre con un ADR nuevo que reemplace a este.
