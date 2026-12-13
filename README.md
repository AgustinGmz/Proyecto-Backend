# EduSpace Reservas & Aulas — Backend REST API

Backend REST en **ASP.NET Core (`net9.0`)** con persistencia en **SQL Server**, autenticación **JWT**, control de acceso basado en roles (**RBAC**), procedimientos almacenados transaccionales e integraciones externas mediante **`IHttpClientFactory`**.

## Arquitectura y Módulos
- **Autenticación (`/api/auth`):** Registro (`POST /register`), inicio de sesión (`POST /login`) y rotación de refresh tokens (`POST /refresh`) con contraseñas PBKDF2-SHA256.
- **Tipos y Espacios (`/api/tiposespacio`, `/api/espacios`):** Consulta pública con filtros por tipo de espacio y nombre, detalle por ID, alta/edición y desactivación lógica con validación de propietario (`Operador` dueño o `Administrador`).
- **Reservas y Pagos (`/api/reservas`, `/api/pagos`):** Registro atómico de reservas mediante procedimiento almacenado `sp_CrearReserva` (bloqueo `UPDLOCK`, verificación de bloques disponibles y cálculo de total en servidor), validación geográfica vía **Nominatim/OpenStreetMap** (`IHttpClientFactory`) y recepción de *webhook* firmado con HMAC-SHA256 (`POST /api/pagos/webhook`).
- **Panel Operador y Administración (`/api/operador`, `/api/admin`):** Reportes de ocupación e ingresos por operador, catálogo propio y gestión administrativa de usuarios por rol.
- **Formato uniforme:** Todos los endpoints responden con el envoltorio `GeneralResponse<T>` (`success`, `message`, `data`).

## Cómo ejecutar el proyecto

### Requisitos
- [.NET 9 SDK](https://dotnet.microsoft.com/) (o .NET 10 SDK con `RollForward` habilitado en el `.csproj`)
- **Docker** (recomendado para SQL Server 2022) o una instancia local de **SQL Server**

### 1. Levantar SQL Server y crear la base de datos
```bash
docker compose up -d
```

Ejecuta en orden los scripts ubicados en `DatabaseScripts/`:
1. `DatabaseScripts/01_esquema_inicial.sql`
2. `DatabaseScripts/02_stored_procedures.sql`

```bash
docker cp DatabaseScripts/01_esquema_inicial.sql eduspace-sqlserver:/tmp/01.sql
docker cp DatabaseScripts/02_stored_procedures.sql eduspace-sqlserver:/tmp/02.sql
docker exec eduspace-sqlserver /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "<SA_PASSWORD de tu archivo .env>" -C -i /tmp/01.sql
docker exec eduspace-sqlserver /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "<SA_PASSWORD de tu archivo .env>" -C -i /tmp/02.sql
```

### 2. Configurar variables locales
Copia `.env.example` a `.env` si deseas personalizar la cadena de conexión o clave JWT (sin subir `.env` al repositorio).

### 3. Compilar y ejecutar la API
```bash
dotnet build
dotnet run
```

La API quedará escuchando en `http://localhost:5181` y **Swagger UI** estará disponible en:
- `http://localhost:5181/swagger`

### Cuentas demo precargadas (solo entorno de desarrollo)
Al arrancar por primera vez con la base vacía en entorno `Development`, `DatabaseSeeder` crea estas cuentas de prueba:
- **Estudiante:** `estudiante@eduspace.mx` / `Estudiante123!`
- **Operador:** `operador@eduspace.mx` / `Operador123!`
- **Administrador:** `admin@eduspace.mx` / `Admin123!`

## Ejecutar todo con Docker (API + SQL Server)

1. Instala Docker Desktop.
2. Copia `.env.example` como `.env` y cambia las claves de desarrollo.
3. Inicia los contenedores:

   ```bash
   docker compose up --build -d
   ```

4. Crea las tablas y los procedimientos almacenados **una sola vez en una base nueva**:

   ```bash
   docker cp DatabaseScripts/01_esquema_inicial.sql eduspace-sqlserver:/tmp/01.sql
   docker cp DatabaseScripts/02_stored_procedures.sql eduspace-sqlserver:/tmp/02.sql
   docker exec eduspace-sqlserver /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$SA_PASSWORD" -C -i /tmp/01.sql
   docker exec eduspace-sqlserver /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$SA_PASSWORD" -C -i /tmp/02.sql
   ```

   En Windows PowerShell, sustituye `$SA_PASSWORD` por el valor de `SA_PASSWORD` definido en `.env`.

5. Reinicia la API para que vuelva a intentar cargar los datos iniciales: `docker compose restart api`.
6. Consulta Swagger en `http://localhost:8080/swagger`.

Para detener los contenedores: `docker compose down`. Para borrar también los datos de SQL Server: `docker compose down -v` (esto elimina permanentemente la base local).

> **Importante:** `01_esquema_inicial.sql` elimina y vuelve a crear tablas existentes. No lo ejecutes contra una base que contenga información que quieras conservar.

## Abrir y ejecutar desde GitHub Codespaces

1. Sube esta carpeta a un repositorio de GitHub.
2. En GitHub, selecciona **Code → Codespaces → Create codespace on main**.
3. En la terminal del Codespace, crea `.env` a partir de `.env.example` y ejecuta `docker compose up --build -d`.
4. Ejecuta los dos scripts SQL del paso anterior desde la terminal.
5. Reinicia la API con `docker compose restart api`.
6. Abre el puerto 8080 cuando Codespaces lo detecte y entra a `/swagger`.

Codespaces permite desarrollar y ejecutar el proyecto en el navegador; no equivale a un servidor público permanente.

## Integración continua de GitHub

El workflow `.github/workflows/ci.yml` restaura y compila la API con .NET 9 en cada push y pull request. El resultado aparece en la pestaña **Actions** del repositorio.

## Configuración para producción

No publiques `.env`, contraseñas, claves JWT ni secretos de webhook. Configura estos valores como variables/secretos del servicio donde alojes la API:

- `ConnectionStrings__DefaultConnection`
- `Jwt__Key` (mínimo 32 caracteres aleatorios)
- `Jwt__Issuer`
- `Jwt__Audience`
- `Jwt__ExpirationMinutes`
- `Webhook__Secret`

La API necesita SQL Server accesible desde el servicio de alojamiento. GitHub Pages no ejecuta APIs ASP.NET Core ni aloja SQL Server; para una API pública se requiere un host de contenedores o .NET y una base de datos administrada. Los endpoints de pasarela de pago y correo del ejemplo son direcciones de demostración y deben sustituirse por integraciones reales antes de producción.
