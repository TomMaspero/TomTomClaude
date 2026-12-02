# Plugin "atomo": flujo de trabajo atómico con Claude Code + GitHub Projects

> Documento de arranque para crear, en Claude Code, el repositorio del plugin, su tablero y sus skills.
> Leelo completo antes de empezar. Las secciones marcadas **[DECIDIR]** son decisiones abiertas que conviene cerrar en la primera sesión.

---

## 1. Contexto

Este flujo nació trabajando en **alborfarm** y hoy se usa en el **CanSat**. La idea es trabajar de forma atómica, una sesión de Claude por unidad de trabajo, sin perder el control del proyecto.

Hoy funciona así:

1. **Backlog.** En una sesión, a partir de los requisitos, se generan los issues iniciales dentro de un GitHub Project.
2. **Coordinación.** Una sesión nueva toma un subconjunto del backlog y lo organiza.
3. **Refinamiento.** Cada issue tiene su propia sesión. Claude plantea las decisiones, el issue se reescribe y pasa a **Ready**.
4. **Implementación.** En la misma sesión o en otra, el issue pasa a **In progress** y se ejecuta.
5. **Revisión.** Pasa a **In review**: PR y QA si corresponde.
6. **Cierre.** Pasa a **Done**.

**No es solo para código.** Por ejemplo, el PDR del CanSat consistió solo en actualizar presentaciones de PowerPoint y se llevó igual con Claude Code. El plugin tiene que soportar proyectos de código y proyectos de documentos o entregables.

### Objetivos del plugin

- Que el flujo quede escrito una sola vez, en skills, y no dependa de la memoria.
- Que arrancar un proyecto nuevo con el flujo sea un solo comando.
- Que cada sesión arranque fría pero con todo el contexto que necesita: el issue y el CLAUDE.md alcanzan.
- Que mover tarjetas a mano sea lo mínimo posible.

---

## 2. Principios del flujo

1. **El issue refinado se sostiene solo.** Una sesión nueva tiene que poder implementarlo sin preguntar nada que ya se haya decidido. *Si la implementación pregunta algo ya decidido, el refinamiento quedó corto.*
2. **Por defecto, refinar e implementar van en sesiones distintas.** La implementación arranca limpia y de paso pone a prueba que el issue esté bien escrito.
3. **Lo que aparece durante la implementación va al Backlog**, como issue nuevo. No se agranda el alcance del issue actual.
4. **Las decisiones que trascienden un issue** van a un ADR corto en `docs/decisions/` y se enlazan desde el issue.
5. **Lo que se aprende vuelve al CLAUDE.md** del proyecto: convenciones, comandos, trampas conocidas.
6. **Automatizar lo automatizable.** Los workflows nativos del Project agregan los issues y mueven a Done al cerrar o mergear.

---

## 3. Nomenclatura

### Nombre del plugin **[DECIDIR]**

Nombre provisorio: **`atomo`**, por el trabajo atómico. Alternativas: `flujo`, `issueflow`, `taller`.

### Nombres de las skills **[DECIDIR]**

Dentro de un plugin, Claude Code ya muestra las skills con el nombre del plugin delante (`atomo:refine`). El sufijo igual ayuda a reconocerlas en listados, búsquedas y conversaciones. Propuesta con sufijo `-atomo`:

| Skill | Etapa | Qué hace |
|---|---|---|
| `setup-atomo` | Arranque | Configura un proyecto nuevo con el flujo: tablero, campos, plantillas, CLAUDE.md, config |
| `backlog-atomo` | 1 | Lee los requisitos y genera los issues iniciales en Backlog |
| `coordinate-atomo` | 2 | Elige y ordena un subconjunto del backlog, marca dependencias y propone el orden de sesiones |
| `refine-atomo <n>` | 3 | Plantea decisiones, reescribe el issue con la plantilla, chequea la DoR y lo pasa a Ready |
| `implement-atomo <n>` | 4 | Pasa a In progress, ejecuta, deja el entregable (PR o archivo) y lo pasa a In review |
| `review-atomo <n>` | 5 | QA contra los criterios de aceptación, chequea la DoD y cierra o devuelve |

Alternativas para el nombre de `setup`: `kickoff-atomo`, `init-atomo`, `start-atomo`. Mi sugerencia es **`setup-atomo`** o **`kickoff-atomo`**: "kickoff" deja claro que es el arranque del proyecto y no la configuración del plugin.

Posible agregado: `status-atomo`, un resumen del tablero (qué está en curso, qué está listo, qué está bloqueado). Sirve para retomar después de unos días.

---

## 4. Modos de proyecto: código y documentos

Cada proyecto declara su modo en la configuración (sección 6). Las skills se adaptan:

| Aspecto | Modo `code` | Modo `docs` (presentaciones, informes, planillas) |
|---|---|---|
| Entregable | Rama + PR con `Closes #n` | Archivo(s) en el repo o en una carpeta indicada |
| In review | Revisión del PR + tests / QA | Revisión del archivo por el usuario, checklist de contenido y formato |
| Paso a Done | Automático al mergear el PR | Manual al aprobar, o PR igual si los archivos viven en el repo |
| "Cómo se prueba" en el issue | Tests, comandos, prueba en hardware | Qué tiene que verse, contra qué fuente se verifica, quién aprueba |

Notas:
- Los binarios (`.pptx`, `.xlsx`) se pueden versionar en git, pero el diff de un PR no muestra nada útil. En modo `docs`, la revisión tiene que describir los cambios en texto, por ejemplo una lista de diapositivas modificadas en el comentario del issue.
- Un proyecto mixto (el CanSat tiene firmware y también documentación) puede usar el campo **Tipo** por issue en lugar de un modo global. **[DECIDIR]**: ¿modo por proyecto, por issue, o ambos (default del proyecto que cada issue puede cambiar)?

---

## 5. Convenciones del tablero

### Estados (campo Status)

`Backlog` → `Ready` → `In progress` → `In review` → `Done`

### Campos estándar

| Campo | Tipo | Valores sugeridos |
|---|---|---|
| Status | Single select | Los de arriba |
| Prioridad | Single select | P0, P1, P2 |
| Tamaño | Single select | XS, S, M, L (L = señal para partir el issue) |
| Tipo | Single select | code, docs, research, infra |
| Lote | Text o Iteration | Para agrupar lo que toma una sesión coordinadora |

Cada proyecto puede sumar campos propios (en el CanSat, por ejemplo, `Subsistema` o `Requiere hardware`).

### Workflows nativos a activar

- Auto-add: issues nuevos del repo → Backlog.
- Item closed / PR merged → Done.

### Dependencias

Usar sub-issues y relaciones de bloqueo nativas de GitHub para que `coordinate-atomo` pueda calcular qué está listo para arrancar.

### Definition of Ready (para pasar a Ready)

- [ ] Contexto y objetivo claros
- [ ] Decisiones tomadas, con alternativas descartadas y su porqué
- [ ] Alcance y fuera de alcance explícitos
- [ ] Criterios de aceptación verificables
- [ ] Plan tentativo y archivos o módulos afectados
- [ ] Cómo se prueba / verifica
- [ ] Sin dependencias abiertas (o marcadas como bloqueo)
- [ ] Tamaño ≤ M

### Definition of Done

- [ ] Criterios de aceptación verificados uno por uno
- [ ] Entregable enlazado en el issue (PR o archivo)
- [ ] Hallazgos convertidos en issues nuevos en Backlog
- [ ] ADR creado si hubo una decisión transversal
- [ ] CLAUDE.md actualizado si se aprendió algo reutilizable

---

## 6. Archivos que `setup-atomo` deja en cada proyecto

```
<repo-del-proyecto>/
├── CLAUDE.md                    # flujo, convenciones, comandos, arquitectura breve
├── .claude/
│   └── atomo.json               # config del proyecto para las skills
├── .github/
│   └── ISSUE_TEMPLATE/
│       ├── backlog.md           # issue crudo, derivado de requisitos
│       └── refined.md           # estructura de issue Ready (la DoR como secciones)
└── docs/
    ├── requirements/            # fuente de requisitos que lee backlog-atomo
    └── decisions/               # ADRs: 0001-titulo.md
```

### `.claude/atomo.json` (borrador)

La idea es que las skills no tengan que redescubrir cada vez los IDs del project. `gh project item-edit` necesita los IDs de campos y opciones.

```json
{
  "mode": "code",
  "owner": "<usuario-o-org>",
  "repo": "<owner>/<repo>",
  "project": { "number": 0, "id": "PVT_..." },
  "fields": {
    "status":   { "id": "PVTSSF_...", "options": { "Backlog": "...", "Ready": "...", "In progress": "...", "In review": "...", "Done": "..." } },
    "priority": { "id": "...", "options": { "P0": "...", "P1": "...", "P2": "..." } },
    "size":     { "id": "...", "options": { "XS": "...", "S": "...", "M": "...", "L": "..." } },
    "type":     { "id": "...", "options": { "code": "...", "docs": "...", "research": "...", "infra": "..." } }
  },
  "branchPattern": "issue-{n}-{slug}",
  "deliverablesPath": null
}
```

---

## 7. Estructura del repo del plugin

> Tomar como referencia la estructura del plugin de albor, que ya funciona, y contrastarla con la documentación actual de plugins de Claude Code.

```
atomo/
├── .claude-plugin/
│   ├── plugin.json              # nombre, versión, descripción, autor
│   └── marketplace.json         # para instalarlo con /plugin marketplace add
├── skills/
│   ├── setup-atomo/SKILL.md
│   ├── backlog-atomo/SKILL.md
│   ├── coordinate-atomo/SKILL.md
│   ├── refine-atomo/SKILL.md
│   ├── implement-atomo/SKILL.md
│   └── review-atomo/SKILL.md
├── templates/                   # lo que setup-atomo copia a cada proyecto
│   ├── CLAUDE.md.tmpl
│   ├── atomo.json.tmpl
│   ├── ISSUE_TEMPLATE/backlog.md
│   ├── ISSUE_TEMPLATE/refined.md
│   └── adr.md
├── scripts/                     # helpers de gh reutilizables por las skills
│   ├── project-create.sh        # crea project, campos y opciones; escribe atomo.json
│   ├── item-move.sh             # mueve un issue de estado usando atomo.json
│   └── ready-issues.sh          # lista issues Ready sin bloqueos
├── docs/
│   ├── flujo.md                 # este documento, ya como referencia viva
│   └── decisions/
├── CLAUDE.md
└── README.md
```

### Prerrequisitos

- `gh` autenticado con permiso sobre Projects: `gh auth refresh -s project`.
- Plugin instalado a nivel usuario, para que esté disponible en todos los proyectos.

---

## 8. Plan de construcción (el plugin se construye con su propio flujo)

Hay un problema de huevo y gallina: el flujo todavía no existe como skills. Por eso los primeros pasos se hacen a mano, siguiendo este documento, y cada skill nueva se usa desde el issue siguiente.

### Fase 0: manual (primera sesión de Claude Code)

1. Crear el repo `atomo` en GitHub con la estructura de la sección 7 (vacía) y este documento en `docs/flujo.md`.
2. Crear el Project del plugin a mano o con `gh`, con los estados y campos de la sección 5, y activar los workflows nativos.
3. Cargar el backlog inicial (abajo) como issues en estado Backlog.
4. Cerrar las decisiones **[DECIDIR]** y registrar cada una como ADR.

### Backlog inicial del plugin

Orden sugerido: cada skill ayuda a construir las siguientes.

| # | Issue | Por qué en este orden |
|---|---|---|
| 1 | Esqueleto del plugin: `plugin.json`, `marketplace.json`, instalación local verificada | Sin esto no se puede probar ninguna skill |
| 2 | Plantillas: `refined.md`, `backlog.md`, `adr.md`, `CLAUDE.md.tmpl` | Las usan todas las skills |
| 3 | `atomo.json` + scripts `item-move.sh` y `ready-issues.sh` | Base para mover tarjetas desde las skills |
| 4 | Skill `refine-atomo` | A partir de acá, los issues siguientes se refinan con ella |
| 5 | Skill `implement-atomo` (modo code y modo docs) | Se implementan los siguientes con ella |
| 6 | Skill `review-atomo` | Cierra el ciclo |
| 7 | Skill `coordinate-atomo` | Ya hay un ciclo completo que coordinar |
| 8 | Skill `backlog-atomo` | Se prueba generando el backlog de un proyecto real |
| 9 | Script `project-create.sh` + skill `setup-atomo` | Automatiza lo que se hizo a mano en la fase 0 |
| 10 | Migrar el CanSat (o un proyecto nuevo) al plugin como prueba de punta a punta | Validación real, en modo docs y code |
| 11 | README + `docs/flujo.md` actualizado | Documentación final |

### Criterio de "listo" del plugin v1

Poder arrancar un proyecto vacío con `setup-atomo`, generar el backlog desde un archivo de requisitos y llevar al menos un issue de código y uno de documentos de Backlog a Done usando solo las skills.

---

## 9. Líneas de investigación (no bloquean la v1)

La decisión actual es **un tablero por proyecto**. Queda abierto seguir evaluando:

- **Project plantilla.** Copiar un project base ("Make a copy") en lugar de crearlo por script. Comparar con `project-create.sh`.
- **Vista general de todos los proyectos.** Un project aparte que junte lo que está en Ready o In progress de todos los repos (un project acepta issues de varios repos).
- **Un único project multi-repo** con vistas por proyecto. Ventaja: priorizar todo junto. Contra: campos y estados forzados a ser iguales, y es incómodo de compartir con equipos.
- **Linear**: mejor manejo de ciclos y dependencias, y se integra con Claude.
- **Backlog en markdown dentro del repo**: cero configuración y versionado, pero sin tablero.
- **Proyectos sin repo de código** (como el PDR): ¿conviene igual un repo "contenedor" para los issues y el CLAUDE.md, o un tablero sin repo?

---

## 10. Prompt sugerido para la primera sesión en Claude Code

```
Leé docs/flujo.md (este documento). Vamos a ejecutar la Fase 0 del plan:
1. Revisá la estructura de mi plugin de albor como referencia y proponé el
   esqueleto del repo "atomo" siguiendo la sección 7.
2. Antes de crear nada, planteame las decisiones marcadas [DECIDIR] una por una.
3. Con las decisiones cerradas: creá el repo en GitHub, el Project con los
   estados/campos de la sección 5, y cargá el backlog inicial de la sección 8.
4. Registrá cada decisión como ADR en docs/decisions/.
```
