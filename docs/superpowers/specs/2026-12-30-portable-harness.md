# H-001 · Harness portátil para Claude Code y Codex

**v0.1 · 30 dic 2026 · Borrador para revisión.** Alcance de diseño. Sin autorización de despliegue. Repositorio de referencia [liebanana/claude-common](https://github.com/liebanana/claude-common/tree/5a46540bb6e340dcfc6cdf4265870a8402ef71e0).

## H1 · Qué debe funcionar

> Una persona empieza una tarea en Claude Code, cierra la sesión y la retoma en Codex. El segundo agente encuentra el requisito, comprueba la revisión de Git y continúa desde la última prueba reproducible. El mismo recorrido funciona en sentido inverso.

### El problema que vale la pena resolver

El catálogo consultado contiene **50 recursos, incluidas 16 skills**. La distribución ya fija versiones, trabaja en ramas y admite simulación. El problema es que tener la misma versión de `common` no demuestra que dos clientes recibieron instrucciones equivalentes.

| Evidencia en el repositorio | Consecuencia para el diseño |
|---|---|
| `sync-consumers.sh` usa la versión de `.claude/common.lock` para informar el estado y omitir trabajo en la ejecución general. | Cambiar de perfil con la misma versión debe provocar una comparación nueva. |
| `sync-apply.sh` distribuye `CLAUDE.md`, ajustes, hooks y skills de Claude. | Mantener ese contrato para los consumidores existentes. Añadir Codex solo donde se solicite. |
| La directiva y la guía de orquestación incluyen nombres de modelos y operaciones de Claude. | Separar la obligación de revisar del mecanismo para ejecutar la revisión. |
| `definition-gate` y `orchestrate-agents` son experimentales. | Probar sus resultados con casos reales antes de promoverlos. |

### Alternativas evaluadas

**Seguir con Claude y un complemento de revisión** sirve para obtener una segunda opinión. Deja pendiente la continuidad cuando Codex abre el repositorio por su cuenta. **Duplicar el harness** permite cambiar cada proveedor por separado, con dos juegos de reglas que mantener.

**Propuesta elegida para probar.** Una política común, dos adaptadores y activación por consumidor. Usar un único coordinador por tarea. Delegar cuando haya trabajo independiente y un resultado verificable.

### Límite de la primera entrega

La primera entrega cubre Claude existente y un perfil dual. Quedan fuera el perfil exclusivo de Codex, otros proveedores, la migración masiva, un servidor de agentes, un panel central y la publicación autónoma. Ningún proyecto consumidor se convierte en dependencia de `common`.

## H2 · Contrato de distribución

> La unidad de cambio es un consumidor. Activar Codex en uno debe dejar al resto sin cambios de configuración.

### H-01 · Selección explícita

Extender una entrada de `sync/consumers.local.json`. Ejemplo propuesto para un consumidor ficticio, dentro de `consumers`. El archivo local y su inventario permanecen fuera del repositorio público.

```json
{
  "repo": "demo",
  "mode": "pr",
  "providers": ["claude", "codex"]
}
```

| Entrada | Comportamiento exigido |
|---|---|
| Sin `providers` o solo `claude` | Conservar el flujo de Claude. Un registro antiguo válido no requiere migración. |
| `claude` y `codex` | Activar el perfil dual. El orden no altera el resultado. |
| `skip` o `self` | Mantener la semántica actual. No instalar el adaptador en esos modos. |
| Lista vacía, duplicados, proveedor desconocido o solo Codex | Rechazar la configuración antes de escribir. Informar el valor incompatible. |

### H-02 · Qué recibe cada cliente

**Claude Code.** Conservar `CLAUDE.md`, `AGENT-DIRECTIVE.md`, `.claude/common.lock` y las rutas actuales. No regenerar las reglas de usuario para instalar únicamente Codex.

**Codex.** Insertar un bloque propio delimitado en `AGENTS.md` y distribuir las skills aprobadas en `.agents/skills/`. El bloque apunta a una guía local y breve, derivada de las obligaciones comunes. No asumir que un import de Claude funciona en Codex.

**Integridad.** El perfil dual debe proceder de una versión que declare este contrato. Ante un tag anterior, conservar el estado y reportar incompatibilidad. No alterar tags existentes. En una instalación nueva se revisa el resultado completo antes de generar el cambio.

**Precedencia.** Si `AGENTS.override.md`, una guía anidada o un límite de lectura impide recibir una regla obligatoria, marcar la ruta afectada. No borrar instrucciones locales. Probar desde la raíz y desde el directorio de trabajo real.

## H3 · Actualización y reversión

> Prueba decisiva. Un consumidor tiene Claude al día. Al activar Codex sin cambiar el tag, la simulación debe mostrar qué se agregará. La segunda ejecución idéntica debe producir un diff vacío.

### H-03 · Cómo detectar cambios

Conservar el registro de Claude. Añadir para el perfil dual `.agents/claude-common.lock.json` con versión de esquema, tag, commit de origen, perfiles normalizados, revisión del adaptador, inventario de rutas y huellas SHA-256 de los archivos y del bloque administrado. No incluir horas de ejecución, secretos ni rutas absolutas.

Un consumidor dual está al día si los dos registros corresponden al objetivo y las rutas administradas coinciden con su contenido esperado. El estado distingue actualización pendiente, cambio local, conflicto y versión incompatible. Eliminar el perfil también exige comparación, aunque la versión coincida.

### H-04 · Aplicación segura

1. Resolver el tag y la base del consumidor. Preparar un worktree temporal limpio. Comprobar antes de escribir todas las rutas, los archivos auxiliares y los delimitadores.
2. Simular altas, cambios y bajas. Rechazar rutas fuera de sus directorios, enlaces que escapen del destino, nombres de skills duplicados y colisiones con archivos locales. Un registro dañado nunca acredita propiedad.
3. Aplicar en el espacio temporal y verificar que el diff contiene exactamente las rutas previstas. Comprobar también las ignoradas. Una modificación exclusiva de Codex puede ser válida sin tocar `.claude/common.lock`.
4. Generar una rama revisable solo al superar los controles. Cualquier fallo descarta la propuesta de ese consumidor. No tocar su rama base, cambios locales ni ramas ajenas. Publicar requiere autorización separada.

### H-05 · Salida reversible

Si el registro dual existe y el perfil vuelve a Claude, mostrar la retirada en la simulación. Retirar únicamente contenido propio cuya huella coincida. Si `AGENTS.md` ya existía, conservar byte por byte el texto ajeno al bloque. Si se creó y queda vacío, retirarlo. Proteger todo archivo modificado localmente.

**Recuperación.** Conservar la revisión anterior. Si el cambio ya se integró, revertir el commit de sincronización en otra rama y repetir las pruebas de Claude. Si alguien editó una ruta afectada, resolver el conflicto antes de restaurar. No forzar un reinicio de la rama compartida.

## H4 · Cómo trabajan los agentes

> El coordinador es responsable del resultado y de la integración. Cambiar de herramienta no transfiere permisos adicionales ni autoriza nuevos gastos.

### H-06 · Política común y adaptadores

Separar las obligaciones compartidas de las instrucciones que requieren un cliente concreto. La fuente propuesta es `policy/core.md` en `common`. Un adaptador selecciona cómo cumplir cada obligación y declara qué capacidades faltan. El perfil heredado de Claude conserva su contrato durante el piloto. Probar equivalencia antes de unificar las plantillas.

| Responsabilidad | Entrada y resultado verificable |
|---|---|
| Coordinador | Registra la petición, consulta `index.json` y el backlog, fija alcance y responsable. Solo él consolida el registro de decisiones. |
| Investigación y definición | Compara alternativas, conserva fuentes, referencia la especificación y enumera las pruebas que decidirán el resultado. |
| Implementación | Recibe alcance de escritura, revisión base y pruebas. Devuelve diff, revisión resultante y evidencia por criterio. |
| Revisión independiente | Inspecciona en lectura el cambio real y busca un contraejemplo. Devuelve hallazgos con pasos o explica qué verificó. |
| Integración | Repite las pruebas sobre la combinación final. Un cambio de revisión invalida la evidencia que dependa del código cambiado. |

### H-07 · Ciclo por petición

**Analizar → comparar → especificar → planear → implementar.** Antes de construir, comprobar fuentes, decisiones, pruebas y criterio de cierre. Mantener abiertas las cuestiones de alcance o gasto que requieren al responsable del producto. Una tarea de investigación termina con una recomendación documentada.

**Delegación.** Usar el mismo agente si el trabajo es secuencial y acotado. Para tareas independientes, asignar una rama y un worktree por escritor. Cambios al mismo contrato se hacen en serie. El coordinador integra los resultados, nunca dos agentes sobre el mismo checkout.

**Adaptación.** Reutilizar `request-ledger`, `definition-gate`, `orchestrate-agents`, `verify-fix-claims` y `rehydrate` como casos iniciales. Verificar dependencias, rutas, comandos y modelo por separado. Una skill sin equivalente comprobado queda explícitamente pendiente. Si falta un revisor obligatorio, detener solo la integración afectada.

## H5 · Retomar una tarea sin el chat

> El agente que recibe una tarea tiene que poder explicar qué cambió, qué falta y cómo comprobarlo antes de escribir una línea.

### H-08 · Estado persistente

El registro de solicitudes conserva la intención. La especificación define el resultado. Git identifica el código. El traspaso en `docs/handovers/<id>.md` apunta a esos elementos y deja una acción concreta. Nunca usar una conversación como única evidencia.

```text
id = DEMO-01
spec = H-001 / H-03
base = <sha de la base>
revision = <sha del cambio disponible>
estado = pendiente_de_revision
alcance = solo lectura
prueba = <comando reproducible y entorno>
evidencia = <ruta, resultado y número de casos>
siguiente = repetir la prueba con el perfil invertido
bloqueos = ninguno
```

**Al reanudar.** Comprobar que la revisión existe y que coincide con la asignada. Revisar cambios posteriores, ramas y trabajo pendiente. Si falta el cambio, declarar el bloqueo. Si la prueba ya se completó en esa revisión, continuar por el siguiente criterio. No relanzar trabajo externo ni repetir gastos por defecto.

### H-09 · Autonomía y evidencia

| Situación | Decisión propuesta |
|---|---|
| Sesión interactiva o desatendida | Cambia la forma de reportar. Los permisos se mantienen. Sin un alcance definido solo se permite inspección. |
| Integración, publicación o nuevo servicio de pago | Requiere autorización aplicable. Si falta, guardar el avance y continuar tareas independientes. |
| Datos del producto | Mantener audios, prompts privados y resultados sensibles en el consumidor. Generalizar y revisar antes de proponer algo a `common`. |
| Prueba omitida, sin casos o sin entorno | Marcar `SKIPPED` o `UNVERIFIED` con causa. No computar como éxito. |

**Medición por tarea.** Guardar cliente y versión, duración, reintentos, intervenciones humanas, pruebas ejecutadas y fallidas. Registrar tokens y costo solo si se observan. Un dato ausente queda como desconocido. Comparar ejecución individual y delegada sobre la misma tarea y revisión.

## H6 · Cómo aceptar el harness

> La instalación y el comportamiento se verifican por separado. Encontrar archivos en disco no demuestra que un agente haya cargado las reglas.

| Caso | Prueba en un consumidor desechable | Resultado exigido |
|---|---|---|
| T01 | Consumidor actual sin `providers`. | Mismo resultado que la referencia de Claude. Cero archivos específicos de Codex. |
| T02 | Activar el perfil dual con el mismo tag compatible, sin filtro de repositorio. | La simulación detecta las altas. El cambio exclusivo de Codex pasa la validación. |
| T03 | Repetir e invertir el orden de los proveedores. | Cero cambios y ninguna propuesta duplicada. |
| T04 | Probar archivo auxiliar local, marcas incompletas, registro corrupto y ruta ignorada. | Cada conflicto se identifica y conserva el árbol original. |
| T05 | Desactivar Codex, con y sin una edición local intermedia. | Retirada limpia o conflicto protegido. Las reglas propias sobreviven. |
| T06 | Iniciar clientes reales desde raíz y subdirectorio. Probar también un override. | Cada uno demuestra la regla con una señal de prueba. Se detecta el caso bloqueado. |
| T07 | Pasar una tarea Claude → Codex y después otra en sentido inverso, sin chat. | Se retoman revisión y criterio correctos, sin duplicar cambios. |
| T08 | Retirar el revisor, dejar cero casos o cambiar el SHA tras revisar. | No hay aprobación aparente. Se explica la evidencia faltante. |
| T09 | Probar versión incompatible, lista inválida y modos `skip` y `self`. | Error claro o exclusión deliberada según el contrato. |
| T10 | Interrumpir la aplicación. Repetir con dos consumidores, uno en conflicto. | Sin cambios parciales. Se informa por separado el resultado de cada uno. |

### Secuencia recomendada

**A. Caracterizar.** Capturar el comportamiento actual y definir el caso T02 que falta. **B. Aislar.** Probar T01–T05 y T09–T10 sin publicar. **C. Validar el uso.** Ejecutar T06–T08 en clientes identificados y repetir con una tarea del piloto.

**Salida.** Todos los casos aplicables tienen evidencia y el perfil de Claude conserva el comportamiento acordado. El responsable decide si amplía el piloto después de revisar fallos, tiempo y costo. Ningún caso de esta tabla se presenta como ejecutado.

### Después del piloto

Con las dos transferencias validadas, evaluar la revisión cruzada con el complemento registrado en el catálogo. Comparar tiempo, costo observable, fallos encontrados e intervenciones con una revisión individual. Solo ampliar el esquema si los beneficios compensan la coordinación. Los trabajos desatendidos requieren límites de gasto y tiempo, recuperación probada e interrupción segura. Un panel y el enrutamiento por modelo quedan para cuando haya suficientes ejecuciones comparables.

## Fuentes de H-001

Lectura estática del commit [5a46540bb6](https://github.com/liebanana/claude-common/tree/5a46540bb6e340dcfc6cdf4265870a8402ef71e0). El [historial](https://github.com/liebanana/claude-common/blob/5a46540bb6e340dcfc6cdf4265870a8402ef71e0/CHANGELOG.md) indica v1.7.0 como última sección publicada. Los campos nuevos, la política separada y las pruebas son propuestas de este documento.

- **H1, H4.** [Catálogo generado](https://github.com/liebanana/claude-common/blob/5a46540bb6e340dcfc6cdf4265870a8402ef71e0/index.json), [directiva](https://github.com/liebanana/claude-common/blob/5a46540bb6e340dcfc6cdf4265870a8402ef71e0/AGENT-DIRECTIVE.md), [definición](https://github.com/liebanana/claude-common/blob/5a46540bb6e340dcfc6cdf4265870a8402ef71e0/skills/definition-gate/SKILL.md) y [orquestación](https://github.com/liebanana/claude-common/blob/5a46540bb6e340dcfc6cdf4265870a8402ef71e0/skills/orchestrate-agents/SKILL.md).
- **H2, H3.** [Diseño anterior](https://github.com/liebanana/claude-common/blob/5a46540bb6e340dcfc6cdf4265870a8402ef71e0/docs/superpowers/specs/2026-09-14-consumer-sync-design.md), [manifiesto](https://github.com/liebanana/claude-common/blob/5a46540bb6e340dcfc6cdf4265870a8402ef71e0/sync/consumers.example.json), [selección de versión y ramas](https://github.com/liebanana/claude-common/blob/5a46540bb6e340dcfc6cdf4265870a8402ef71e0/scripts/sync-consumers.sh) y [contrato de archivos](https://github.com/liebanana/claude-common/blob/5a46540bb6e340dcfc6cdf4265870a8402ef71e0/scripts/lib/sync-apply.sh).
- **H2, H6.** [Instrucciones de Codex](https://learn.chatgpt.com/docs/agent-configuration/agents-md), [skills de Codex](https://learn.chatgpt.com/docs/build-skills), [skills de Claude Code](https://code.claude.com/docs/en/skills) y [complemento opcional de revisión](https://github.com/openai/codex-plugin-cc). La guía del cliente determina qué archivos busca. La prueba T06 determina si se cargan en el entorno elegido.
- **H4, H5.** [Recuperación](https://github.com/liebanana/claude-common/blob/5a46540bb6e340dcfc6cdf4265870a8402ef71e0/skills/rehydrate/SKILL.md), [evidencia](https://github.com/liebanana/claude-common/blob/5a46540bb6e340dcfc6cdf4265870a8402ef71e0/docs/evidence-and-claim-levels.md) y [trabajo paralelo](https://github.com/liebanana/claude-common/blob/5a46540bb6e340dcfc6cdf4265870a8402ef71e0/docs/parallel-writers-and-shared-hosts.md).
