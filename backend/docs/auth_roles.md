# Autenticación y Roles — FatigueMetricSoccer (FMS)

## Diferencia entre autenticación y autorización

- **Autenticación** (FASE 5B-1): verifica *quién* eres mediante username + password. Devuelve un token firmado.
- **Autorización** (FASE 5B-2A): verifica *qué puedes hacer* según tu rol. Controla el acceso a endpoints.

## FASE 5B-1: Login básico

Implementado:

- Tabla `usuarios` con columnas: `id`, `username`, `password_hash`, `rol`, `activo`, `jugador_id`, `created_at`.
- Las contraseñas se almacenan con **hash** (`werkzeug.security.generate_password_hash`), no cifrado reversible.
- Tokens firmados con `itsdangerous.URLSafeTimedSerializer`, expiran en 24 horas.
- El token contiene solo `user_id`, `username`, `rol` — no contiene contraseñas ni datos sensibles.

### Endpoints

| Endpoint | Método | Descripción |
|---|---|---|
| `/auth/register` | POST | Registro de usuarios (regla bootstrap: primer usuario admin, luego solo admin) |
| `/auth/login` | POST | Autenticación pública, devuelve token |
| `/auth/me` | GET | Datos del usuario autenticado (requiere Bearer token) |

## FASE 5B-2A: Autorización base por roles

### Módulo creado: `security/auth_guard.py`

- `obtener_token_desde_header()` — extrae el token Bearer del header Authorization.
- `obtener_usuario_actual()` — verifica token, busca usuario en DB, valida que esté activo.
- `auth_required` — decorador que protege un endpoint (requiere token válido).
- `roles_required(*roles)` — decorador que protege un endpoint (requiere token + rol específico).

### Regla de bootstrap

- **Primer usuario**: debe ser `admin`. Se crea sin necesidad de token.
- **Usuarios siguientes**: solo un usuario con rol `admin` puede registrar nuevos usuarios.
- Si no existe ningún usuario, cualquiera podría intentar registrarse, pero solo se permite si el rol es `admin`.

### Roles actuales

- `admin` — puede crear usuarios y asignar roles.
- `profesor` — sin permisos propios por ahora.
- `jugador` — sin permisos propios por ahora.

### Permisos aplicados ahora

| Endpoint | Permiso actual |
|---|---|
| `POST /auth/register` | Bootstrap: primer admin sin token; luego solo admin |
| `POST /auth/login` | Público |
| `GET /auth/me` | Requiere token válido (cualquier rol activo) |

## FASE 5D-2A: Gestión de usuarios por administrador

Se agregaron endpoints para que el administrador gestione usuarios desde la app. Los roles `profesor` y `jugador` **no** pueden gestionar usuarios.

No existe `DELETE` físico de usuarios por trazabilidad. En su lugar se usa desactivación lógica (`activo = 0`).

### Endpoints nuevos

| Endpoint | Método | Descripción | Acceso |
|---|---|---|---|
| `/auth/users` | GET | Lista todos los usuarios (filtro opcional `?rol=`) | Solo admin |
| `/auth/users/<id>` | GET | Obtiene un usuario por id | Solo admin |
| `/auth/users/<id>` | PUT | Actualiza username, rol, activo, jugador_id | Solo admin |
| `/auth/users/<id>/password` | PATCH | Cambia contraseña de un usuario | Solo admin |
| `/auth/users/<id>/estado` | PATCH | Activa o desactiva un usuario | Solo admin |

### Reglas de gestión

- Los usuarios se diferencian por el campo `rol` en la tabla `usuarios`.
- `admin`, `profesor` y `jugador` no son tablas separadas.
- No existe `DELETE` físico por trazabilidad de datos de menores.
- Las contraseñas siempre se guardan con `generate_password_hash`.
- `password_hash` nunca se devuelve en respuestas.
- No se puede asignar un rol inválido o futuro (`preparador_fisico`, `apoderado`).

### Seguridad: protección contra lockout

- El sistema **no permite** desactivar al único administrador activo ni cambiar su rol a no-admin.
- Si existen dos o más administradores activos, se permite desactivar o cambiar el rol de uno.
- La validación se aplica tanto en `PUT /auth/users/<id>` como en `PATCH /auth/users/<id>/estado`.
- Se mantiene siempre al menos un usuario con `rol = "admin"` y `activo = 1`.

### Seguridad: cambio de contraseña

- El endpoint `PATCH /auth/users/<id>/password` requiere `nueva_password` con al menos 4 caracteres.
- Las contraseñas se almacenan con `generate_password_hash` (no reversibles).
- No se guarda ni expone la contraseña en plano en ningún momento.

### Permisos actuales por rol

#### Admin
- Crear usuarios
- Asignar roles
- Listar usuarios
- Actualizar usuarios
- Cambiar contraseñas
- Activar/desactivar usuarios
- Entrenar modelo de fatiga (pendiente)
- Consultar historial general (pendiente)

#### Profesor
- Registrar métricas (pendiente)
- Ejecutar predicción de fatiga (pendiente)
- Consultar historial de sus jugadores (pendiente)

#### Jugador
- Consultar su perfil (pendiente)
- Consultar su propio historial (pendiente)

### Roles futuros (no implementados)

- `preparador_fisico`
- `apoderado`

## Relación con otros módulos

- `crypto_service.py` → cifrado reversible para datos sensibles (métricas físicas, resultados).
- `auth_service.py` → hash de contraseñas (no reversible), creación/autenticación de usuarios.
- `auth_guard.py` → decoradores de autorización que consumen `auth_service`.
- El cifrado y la autenticación son capas independientes.
