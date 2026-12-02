---
name: lite
description: 'Camino corto del flujo TomTom''s para issues simples (campo Flujo = lite): por cada issue decide lo razonable sin refinar, lo implementa, abre un PR con Closes #n, lo mergea con squash y comprueba que quedó en Done. Acepta varios issues o, sin argumentos, toma todos los lite en Ready o Backlog sin bloqueos. Usar cuando se pida "cerrá los lite", "hacé el #12 en lite", "/tomtom:lite 12 13" o "resolvé los issues simples". No usar para issues full: van por tomtom:refine, tomtom:implement y tomtom:review.'
argument-hint: <opcional: números de issue>
allowed-tools: Bash(gh issue view *) Bash(gh api graphql *) Bash(gh api rate_limit *) Bash(git status *) Bash(git diff *) Bash(bash "${CLAUDE_PLUGIN_ROOT}/scripts/item-move.sh" *)
---

# /tomtom:lite

Para issues atómicos, chicos, sin decisiones abiertas y sin riesgo. Invocar la skill es el OK para
commit, push, PR y merge de cada issue `lite`: no se pide OK por paso. Se pregunta solo si algo
bloquea de verdad.

Reglas: respetá el idioma y el `CLAUDE.md` del proyecto; si un comando sale con código distinto de 0,
mostrá el mensaje y no reintentes a ciegas; nunca `--force` ni push directo a la default.

## 1. Config

```bash
cfg="${TOMTOM_CONFIG:-$(git rev-parse --show-toplevel)/.claude/tomtom.json}"
gh api rate_limit --jq "$(cat "$cfg") | [.mode, .repo, .project.number, (.fields.flow.name // \"-\")] | @tsv"
```

Sin config, pará y decí que la crea `tomtom:setup`. Sin `fields.flow`, pará: el Project necesita el
campo `Flujo` (`lite`, `full`); lo crea `project-create.sh` en proyectos nuevos.

## 2. Issues

Con números en `$ARGUMENTS`, esos. Sin argumentos, los abiertos del Project con Flujo `lite`, Status
Ready o Backlog y sin bloqueos abiertos:

```bash
gh api graphql -f query='query($o:String!,$r:String!){repository(owner:$o,name:$r){issues(states:OPEN,first:100){nodes{number title issueDependenciesSummary{blockedBy} projectItems(first:10){nodes{project{number} status:fieldValueByName(name:"Status"){... on ProjectV2ItemFieldSingleSelectValue{name}} flow:fieldValueByName(name:"Flujo"){... on ProjectV2ItemFieldSingleSelectValue{name}}}}}}}}' -f o=<owner> -f r=<repo>
```

Un issue sin valor en Flujo cuenta como `full`. Los `full`, los bloqueados y los que ya están en
In progress, In review o cerrados se saltean y se listan al final (los `full`, con
`/tomtom:refine <n>`). Mostrá la lista que vas a hacer y arrancá sin esperar.

## 3. Por cada issue, en orden

El árbol tiene que estar limpio (`git status --porcelain` vacío); si no, pará.

1. `item-move.sh <n> "In progress"`.
2. Leé el issue y sus comentarios. Decidí lo razonable sin preguntar. Si resulta no ser simple
   (decisiones de peso, riesgo, más de un PR), pará con ese issue: devolvelo a su Status, fijale
   `item-move.sh <n> --field flow full` y seguí con el siguiente.
3. `code`: rama desde la default actualizada (`git fetch origin` y
   `git switch -c <branchPattern> origin/<default>`). Implementá y corré la verificación mínima que
   tenga el proyecto (`CLAUDE.md`).
4. Commit `<qué> (#n)` con cuerpo corto, `Closes #<n>` en una línea propia y la atribución que pida
   el entorno; `git push -u origin <rama>`; `gh pr create -R <repo> --base <default> --title ... --body-file ...`
   con una línea de decisiones y `Closes #<n>`.
5. `gh pr merge <pr> -R <repo> --squash` (sin `--body`: el squash toma el mensaje del commit, que
   trae `Closes`). Sin `--delete-branch` ni `--auto`.
6. `docs`: sin rama ni PR; commit y push a la rama actual con `Closes #<n>`. Si no es la default,
   avisá que el issue se cierra cuando llegue.
7. Done: hasta 6 vueltas de `sleep 10` y
   `gh issue view <n> -R <repo> --json state,projectItems --jq '.state + " " + ([.projectItems[].status.name] | join(","))'`
   hasta `CLOSED Done`. Cerrado pero no en Done: `item-move.sh <n> Done` y avisá.

Lo que aparezca fuera de alcance no se resuelve: se anota para el cierre.

## 4. Cierre

Tabla: issue, PR (link), estado final. Después, los salteados con su motivo y lo que quedó fuera de
alcance.
