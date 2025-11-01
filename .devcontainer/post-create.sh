#!/bin/bash
set -e

echo "=== Configurando el entorno de desarrollo ==="

# Configurar PostgreSQL
echo "1. Configurando PostgreSQL..."
bash /usr/local/bin/setup-postgres.sh

# Descargar driver PostgreSQL
echo "2. Descargando driver PostgreSQL..."
mkdir -p /tmp
if [ ! -f /tmp/postgresql-42.7.1.jar ]; then
    curl -L -o /tmp/postgresql-42.7.1.jar https://jdbc.postgresql.org/download/postgresql-42.7.1.jar
fi

# Configurar módulo PostgreSQL en Wildfly
echo "3. Configurando módulo PostgreSQL en Wildfly..."
bash /usr/local/bin/setup-wildfly.sh

# Configurar usuario admin para Wildfly
echo "4. Configurando usuario admin para Wildfly..."
bash /usr/local/bin/setup-wildfly-user.sh

# Dar permisos de ejecución al script de inicio (puede fallar en WSL, ignoramos el error)
chmod +x .devcontainer/start-services.sh 2>/dev/null || true

echo ""
echo "=== Configuración completada ==="
echo ""
echo "Para iniciar todos los servicios (PostgreSQL y Wildfly con datasource JTA):"
echo "  bash .devcontainer/start-services.sh"
echo ""
echo "O manualmente:"
echo "  1. Iniciar PostgreSQL: sudo service postgresql start"
echo "  2. Iniciar Wildfly: /opt/wildfly/bin/standalone.sh"
echo "  3. Configurar datasource: /opt/wildfly/bin/jboss-cli.sh --connect --file=.devcontainer/configure-datasource.cli"
echo ""
echo "URLs de servicio:"
echo "  Wildfly: http://localhost:8080"
echo "  Wildfly Admin Console: http://localhost:9990 (usuario: admin, contraseña: admin)"
echo "  PostgreSQL: localhost:5432"
echo ""
echo "Credenciales de base de datos:"
echo "  Base de datos: wildfly_db"
echo "  Usuario: wildfly_user"
echo "  Contraseña: wildfly_pass"
echo ""
echo "JNDI del datasource: java:jboss/datasources/PostgreSQLDS"

