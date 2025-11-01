# Web Application con Wildfly EE

Proyecto de desarrollo con Jakarta EE 10 en Wildfly 27 usando PostgreSQL como base de datos.

## Requisitos

- Docker
- Visual Studio Code con extensión "Dev Containers"

## Configuración del Developer Container

Este proyecto incluye un Developer Container configurado con:

- **Ubuntu 22.04** como sistema operativo base
- **Java 17** (OpenJDK)
- **PostgreSQL** como servidor de base de datos
- **Wildfly 27.0.1.Final** como servidor de aplicaciones
- **Jakarta EE 10** (incluido en Wildfly 27)
- **Maven 3.9.6** para construcción de proyectos

## Inicio Rápido

1. Abre el proyecto en Visual Studio Code
2. Abre la paleta de comandos (Ctrl+Shift+P / Cmd+Shift+P)
3. Selecciona "Dev Containers: Reopen in Container"
4. Espera a que el contenedor se construya e inicie

## Servicios

Una vez que el contenedor esté listo:

### Iniciar todos los servicios

```bash
bash .devcontainer/start-services.sh
```

Este script:
- Inicia PostgreSQL
- Configura la base de datos
- Inicia Wildfly
- Configura el datasource JTA

### Iniciar servicios manualmente

1. **PostgreSQL:**
   ```bash
   sudo service postgresql start
   ```

2. **Wildfly:**
   ```bash
   /opt/wildfly/bin/standalone.sh
   ```

3. **Configurar datasource JTA:**
   ```bash
   /opt/wildfly/bin/jboss-cli.sh --connect --file=.devcontainer/configure-datasource.cli
   ```

## Acceso a Servicios

- **Wildfly HTTP:** http://localhost:8080
- **Wildfly Admin Console:** http://localhost:9990
  - Usuario: `admin`
  - Contraseña: `admin`
- **PostgreSQL:** localhost:5432

## Credenciales de Base de Datos

- **Base de datos:** `wildfly_db`
- **Usuario:** `wildfly_user`
- **Contraseña:** `wildfly_pass`

## Datasource JTA

El datasource está configurado con JTA habilitado:

- **JNDI Name:** `java:jboss/datasources/PostgreSQLDS`
- **Driver:** PostgreSQL 42.7.1
- **Pool de conexiones:** 5-20 conexiones

## Uso en Aplicaciones Jakarta EE

Para usar el datasource en tu aplicación:

```java
@Resource(lookup = "java:jboss/datasources/PostgreSQLDS")
private DataSource dataSource;
```

O usando `@PersistenceContext` con un `persistence.xml`:

```xml
<persistence-unit name="myPU" transaction-type="JTA">
    <jta-data-source>java:jboss/datasources/PostgreSQLDS</jta-data-source>
    ...
</persistence-unit>
```

## Verificación

Para verificar que todo está funcionando:

1. Verifica que PostgreSQL está corriendo:
   ```bash
   psql -h localhost -U wildfly_user -d wildfly_db
   ```

2. Verifica el datasource en Wildfly Admin Console:
   - Ve a http://localhost:9990
   - Navega a Configuration → Subsystems → Datasources & Drivers → Datasources
   - Deberías ver `PostgreSQLDS` con estado "Enabled"

## Estructura del Proyecto

```
.
├── .devcontainer/
│   ├── Dockerfile                      # Imagen del contenedor
│   ├── devcontainer.json               # Configuración del contenedor
│   ├── configure-datasource.cli        # Script CLI para datasource
│   ├── setup-postgres.sh               # Script de configuración PostgreSQL
│   ├── setup-wildfly.sh                # Script de configuración Wildfly
│   ├── start-services.sh               # Script para iniciar todos los servicios
│   └── post-create.sh                  # Script ejecutado después de crear el contenedor
└── README.md
```

## Notas

- El contenedor se reconstruye cuando cambias el `Dockerfile` o `devcontainer.json`
- Los datos de PostgreSQL persisten mientras el contenedor existe
- Para reiniciar desde cero, elimina y recrea el contenedor

