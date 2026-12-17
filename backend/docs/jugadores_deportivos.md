# Jugadores deportivos — FatigueMetricSoccer (FMS)

## Diferencia conceptual

En FMS hay dos entidades distintas que no deben confundirse:

| Entidad | Descripción | Ejemplo |
|---|---|---|
| **Usuario con rol jugador** | Cuenta del sistema para iniciar sesión en la app. | `username: "carlos10"`, `rol: "jugador"`, `jugador_id: 3` |
| **Jugador deportivo** | Futbolista registrado con datos físicos y deportivos. | `nombre: "Carlos López"`, `edad: 17`, `posicion: "Delantero"` |

Un usuario con rol `jugador` puede estar vinculado a un jugador deportivo mediante el campo `jugador_id` en la tabla `usuarios`. Pero no es obligatorio.

## Tabla `jugadores`

Campos actuales:

| Campo | Tipo | Obligatorio | Descripción |
|---|---|---|---|
| `id` | INTEGER (PK) | Sí | Identificador único |
| `nombre` | TEXT | Sí | Nombre del futbolista |
| `edad` | INTEGER | No | Edad en años (debe ser positiva si se envía) |
| `posicion` | TEXT | No | Posición en el campo |
| `peso` | REAL | No | Peso en kg (debe ser positivo si se envía) |
| `talla` | REAL | No | Talla en metros (debe ser positiva si se envía) |
| `activo` | INTEGER (0/1) | No (default 1) | 1 = activo, 0 = inactivo |

No hay DELETE físico como flujo principal. Se usa `activo = 0/1` para desactivar/reactivar.

## Endpoints

| Endpoint | Método | Descripción | Acceso |
|---|---|---|---|
| `/jugadores` | GET | Lista todos los jugadores (filtro opcional `?activo=true/false`) | Admin, Profesor |
| `/jugadores/<id>` | GET | Obtiene un jugador por ID | Admin, Profesor, Jugador (solo propio) |
| `/jugadores` | POST | Crea un nuevo jugador | Admin, Profesor |
| `/jugadores/<id>` | PUT | Actualiza datos de un jugador | Admin, Profesor |
| `/jugadores/<id>/estado` | PATCH | Activa o desactiva un jugador | Admin, Profesor |
| `/jugadores/<id>` | DELETE | Elimina físicamente un jugador (legacy) | Solo Admin |

## Permisos por rol

| Acción | Admin | Profesor | Jugador (sin vínculo) | Jugador (con vínculo) |
|---|---|---|---|---|
| Listar jugadores | ✅ | ✅ | ❌ 403 | ❌ 403 |
| Ver cualquier jugador | ✅ | ✅ | ❌ 403 | ❌ 403 |
| Ver su propio jugador | ✅ | ✅ | ❌ 403 | ✅ |
| Crear jugador | ✅ | ✅ | ❌ 403 | ❌ 403 |
| Editar jugador | ✅ | ✅ | ❌ 403 | ❌ 403 |
| Activar/desactivar | ✅ | ✅ | ❌ 403 | ❌ 403 |
| Eliminar físicamente | ✅ | ❌ 403 | ❌ 403 | ❌ 403 |

Un usuario `jugador` solo puede acceder a `GET /jugadores/<id>` si su `jugador_id` coincide con el `id` solicitado.

## Validaciones

- `nombre`: obligatorio.
- `edad`: opcional, pero si se envía debe ser numérico positivo.
- `peso`: opcional, pero si se envía debe ser numérico positivo.
- `talla`: opcional, pero si se envía debe ser numérico positivo.
- `activo`: 0 o 1 en estado; no se acepta en creación ni edición general (solo vía `/estado`).

## Limitaciones pendientes

- No hay asociación profesor ↔ jugador (un profesor no tiene "sus jugadores").
- No hay historial de fatiga vinculado a un jugador concreto desde el frontend.
- El jugador vinculado puede ver su perfil pero no tiene pantalla en Flutter todavía.
- No hay endpoints para subir métricas físicas de un jugador.
- La posición no tiene una lista cerrada (se acepta cualquier texto).
