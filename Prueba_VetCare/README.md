# VetCare — Sistema de Gestión Veterinaria (Java 25 + JavaFX 25 + MySQL)

Proyecto de **Programación Orientada a Objetos** implementado bajo el patrón **MVC**, diseño **Material Design**, acceso seguro a **MySQL** exclusivamente mediante **procedimientos almacenados (`CallableStatement`)** y **eliminado lógico** con opción de restauración.

## Tecnologías
- **Java:** JDK 25 (`maven.compiler.release=25`, compatible con JDK 25 y JDK 27)
- **Interfaz gráfica:** JavaFX 25 (estilos Material Design en CSS + íconos vectoriales SVG)
- **Base de datos:** MySQL 8.0+ (esquema `vetcare`, puerto `3306`)
- **IDE:** Apache NetBeans 31 (proyecto Maven con `nbactions.xml` configurado para `javafx:run`)

## Arquitectura MVC
```text
src/main/java/com/vetcare/
├── config/       DatabaseConnection, SessionManager
├── model/        Entidades POJO (Cliente, Paciente, Cita, Consulta, Producto, Factura, DashboardKpi, ...)
├── dao/          13 DAOs que invocan exclusivamente procedimientos almacenados sp_* vía CallableStatement
├── view/         Vistas JavaFX 25 Material Design (Login, MainLayout con sidebar colapsable, Dashboard, CRUDs)
├── controller/   Controladores MVC que conectan las vistas con los DAOs
├── util/         IconFactory (SVG Material), AlertUtil, PasswordUtil (SHA-256)
├── VetCareApplication.java
└── Launcher.java
```

## Puesta en marcha

### 1. Base de datos MySQL
Ejecuta en orden los dos scripts oficiales dentro de `database/` en MySQL 8.0+ *(consulta `database/README.md` para detalles y comandos)*:
1. **`database/01_vetcare_database.sql`** — Crea el esquema `vetcare`, las **38 tablas**, migraciones idempotentes, **5 triggers** (citas de 30 minutos y validación obligatoria de apertura de caja) y **253 procedimientos almacenados** sin datos ficticios.
2. **`database/02_vetcare_datos_semilla.sql`** — Carga los datos iniciales indispensables (roles, catálogos, 8 especies, 153 razas, 12 medicamentos, 12 vacunas y administrador inicial) y los datos de demostración (usuarios, clientes, pacientes, 28 productos con rutas relativas de imágenes, citas y facturas).
   - Ambos scripts son 100% idempotentes: pueden re-ejecutarse sobre una instalación existente sin duplicar ni borrar información.
   - **Credenciales iniciales:**
     - **Administrador:** `admin` / `admin123`
     - **Veterinario (demo):** `vet` / `vet123`
     - **Recepcionista (demo):** `recepcion` / `recep123`

### 2. Conexión a MySQL (listo para compartir en equipo)
- El inicio de sesión solicita únicamente **Usuario** y **Contraseña** de VetCare (`admin` / `admin123`).
- Por defecto intenta conectar a `localhost:3306/vetcare` con usuario `root` sin contraseña (definido en `src/main/resources/config/db.properties`).
- Si en el equipo de algún compañero MySQL usa contraseña u otro usuario, basta con configurarlo **una sola vez** desde el enlace **"Configurar conexión MySQL"** en el Login (se guarda en `db.properties` local, el cual está ignorado en `.gitignore` para no afectar a los demás en GitHub).

### 3. Abrir y ejecutar en Apache NetBeans 31
1. En NetBeans: **File → Open Project** y selecciona la carpeta raíz del proyecto (`Prueba_VetCare`).
2. Presiona **Run Project (`F6`)** — NetBeans ejecutará automáticamente `clean javafx:run` gracias a `nbactions.xml`.

## Funcionalidades principales
- **Inicio de sesión Vet-Care:** Autenticación con PBKDF2-HMAC-SHA256 salado. Las contraseñas SHA-256 heredadas se actualizan al iniciar sesión correctamente.
- **Dashboard Material Design:** 4 tarjetas KPI (Ingresos totales y mes actual, Citas registradas/hoy/pendientes, Pacientes y Clientes activos, Productos y alertas de stock bajo), **gráfico de línea** (tendencia mensual de ingresos o citas) y **3 gráficos de barras** (citas por estado, pacientes por especie, top servicios facturados).
- **Panel lateral verde petróleo (`#0D3538`) con perfil interactivo:** Íconos vectoriales de referencia, categoría colapsable **`Mantenimiento`** con **17 catálogos**, y tarjeta de perfil fija en la parte inferior con avatar de iniciales, indicador de sesión activa y menú desplegable (*Mi perfil, Editar perfil, Cambiar contraseña y Cerrar sesión*).
- **Gestión de imágenes con rutas relativas:** Soporte de imágenes (`JPG`, `JPEG`, `PNG`), previsualización, nombres únicos, miniaturas en tabla e imagen predeterminada `sin_imagen.png` en **Productos** (`imagenes_productos/`) y **Medicamentos** (`imagenes_medicamentos/`).
- **Eliminado lógico + Restauración:** Todos los módulos incluyen desactivación lógica (`activo = 0` / `estado = 0`), filtro **"Mostrar inactivos"** y botón **"Restaurar"**.
