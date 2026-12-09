# Base de Datos Vet-Care (`database/`)

Esta carpeta contiene los scripts SQL oficiales del sistema **Vet-Care**, separados de forma modular entre **estructura/lógica de base de datos** y **datos semilla (Seed Data)**.

Ambos scripts son **100% idempotentes** (pueden volver a ejecutarse sin generar duplicados ni eliminar información existente) y no contienen instrucciones destructivas como `DROP DATABASE` ni `TRUNCATE TABLE`.

---

## Requisitos

- **Motor:** MySQL **8.0 o superior** (compatible con MySQL Workbench y MySQL CLI).
- **Codificación:** `UTF-8` (`utf8mb4` / `utf8mb4_0900_ai_ci`).
- **Esquema:** `vetcare` (creado automáticamente por el primer script si aún no existe).

---

## Contenido de los archivos

### 1. `01_vetcare_database.sql` — Estructura, lógica y seguridad
Contiene **únicamente** la estructura y lógica de la base de datos (sin registros ficticios ni datos de demostración):

- Creación automática del esquema `vetcare` y las **38 tablas** del sistema (`35` del modelo original de Vet-Care + `3` tablas del módulo de **Cierre de Caja**: `cierre_caja`, `movimiento_caja`, `correccion_cierre_caja`).
- Llaves primarias, llaves foráneas, restricciones `CHECK`, índices y columnas generadas.
- Migraciones idempotentes de compatibilidad (`cita.duracion_minutos`, eliminado lógico `activo` en todas las tablas, `ruta_imagen` en `producto` y `medicamento`, ampliación de `raza.nombre_raza`, vínculo `id_cierre` e `id_usuario` en `factura`).
- **5 Triggers de integridad:**
  - `bi_cita_evitar_horario_duplicado` y `bu_cita_evitar_horario_duplicado` (validación de solapamiento de citas de 30 minutos respetando eliminado lógico).
  - `bi_cierre_caja_una_abierta_por_usuario` (impide más de una caja abierta simultánea por usuario).
  - `bi_factura_requiere_caja_abierta` (impide facturar sin una apertura de caja activa del usuario responsable).
  - `bu_factura_no_modificar_caja_cerrada` (impide registrar pagos o alterar facturas pertenecientes a una caja cerrada).
- **253 Procedimientos Almacenados únicos** (`sp_*`, sin duplicados) para catálogos, personal, autenticación, clientes, pacientes, clínica, inventario, facturación, dashboard y apertura/cierre de caja.

### 2. `02_vetcare_datos_semilla.sql` — Datos semilla (Seed Data)
Organizado en dos secciones claramente identificadas y ordenadas según llaves foráneas:

- **Sección A — Datos iniciales indispensables para el funcionamiento del sistema:**
  - Roles (`ADMIN`, `VETERINARIO`, `RECEPCION`), tipos de empleado y especialidades médicas.
  - Catálogo completo de **8 especies** y **153 razas / tipos / variedades**.
  - Catálogos clínicos y operativos: sexos, colores, estados de esterilización, estados de paciente, estados de cita, métodos de pago, estados de factura y tipos de ítem.
  - **13 categorías de productos**, **4 servicios veterinarios base**, **12 medicamentos** y **12 vacunas** más usadas en clínicas veterinarias.
  - Cuenta administrativa inicial (`admin` / `admin123`).
- **Sección B — Datos ficticios destinados a pruebas y demostraciones:**
  - Empleados, veterinario y usuarios de demostración (`vet` / `vet123` y `recepcion` / `recep123`).
  - Proveedores, clientes y pacientes de demostración (`PAC0001`–`PAC0004`).
  - **28 productos** con existencias iniciales en `stock_almacen` y rutas relativas a `imagenes_productos/`.
  - Citas y facturas de demostración (las facturas demo se insertan cumpliendo íntegramente las validaciones de apertura y cierre de caja, dejando `0` cajas abiertas al concluir).

---

## Orden obligatorio de ejecución

Ejecuta los scripts en el siguiente orden exacto:

1. **`01_vetcare_database.sql`** *(estructura, migraciones, triggers y procedimientos almacenados).*
2. **`02_vetcare_datos_semilla.sql`** *(datos iniciales indispensables y datos de prueba/demostración).*

> **Nota sobre el esquema original:** `01_vetcare_database.sql` ya incorpora la creación completa del esquema `vetcare` y todas las tablas del modelo original (`CREATE SCHEMA IF NOT EXISTS` / `CREATE TABLE IF NOT EXISTS`), por lo que no necesitas ejecutar ningún script adicional previo.

### Ejecución desde MySQL Workbench
1. Abre **File → Open SQL Script...** y ejecuta `01_vetcare_database.sql`.
2. Abre y ejecuta `02_vetcare_datos_semilla.sql`.

### Ejecución desde consola (MySQL CLI)
```bash
mysql --default-character-set=utf8mb4 -u root -p < 01_vetcare_database.sql
mysql --default-character-set=utf8mb4 -u root -p < 02_vetcare_datos_semilla.sql
```

---

## Credenciales de prueba (tras ejecutar `02_vetcare_datos_semilla.sql`)

| Rol | Usuario | Contraseña | Pantalla inicial |
|---|---|---|---|
| **Administrador** | `admin` | `admin123` | Inicio / Dashboard |
| **Veterinario** | `vet` | `vet123` | Mis Citas Pendientes |
| **Recepcionista** | `recepcion` | `recep123` | Citas |

> **Facturación y Caja:** para crear facturas o registrar pagos (con cualquier rol, incluido Administrador), primero debes realizar la **apertura de caja** desde el botón **«Abrir caja»** en Facturación o desde el módulo **Cierre de Caja**.

## Imágenes de productos y medicamentos
Los registros utilizan únicamente rutas relativas (`imagenes_productos/...` e `imagenes_medicamentos/...`) respecto a la raíz del proyecto `Prueba_VetCare/`. Cuando un producto o medicamento no tiene imagen asignada, el sistema utiliza automáticamente `sin_imagen.png`.
