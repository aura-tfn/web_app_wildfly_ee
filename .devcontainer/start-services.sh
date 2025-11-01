#!/bin/bash
set -e

echo "=== Iniciando servicios ==="

# Iniciar PostgreSQL
echo "Iniciando PostgreSQL..."
sudo service postgresql start

# Esperar a que PostgreSQL esté listo
sleep 2

# Verificar que PostgreSQL está corriendo
if sudo service postgresql status 2>/dev/null | grep -qE "(running|online)"; then
    echo "✓ PostgreSQL está corriendo"
else
    echo "✗ Error al iniciar PostgreSQL"
    exit 1
fi

# Configurar PostgreSQL si no está configurado
echo "Configurando PostgreSQL..."
bash /usr/local/bin/setup-postgres.sh

# Configurar módulo PostgreSQL en Wildfly si no existe
if [ ! -f /opt/wildfly/modules/org/postgresql/main/module.xml ]; then
    echo "Configurando módulo PostgreSQL en Wildfly..."
    bash /usr/local/bin/setup-wildfly.sh
fi

# Iniciar Wildfly en background
echo "Iniciando Wildfly..."
/opt/wildfly/bin/standalone.sh > /tmp/wildfly.log 2>&1 &
WILDFLY_PID=$!

# Esperar a que Wildfly esté listo
echo "Esperando a que Wildfly esté listo..."
for i in {1..60}; do
    if curl -f http://localhost:9990/management 2>/dev/null > /dev/null; then
        echo "✓ Wildfly está listo"
        break
    fi
    if [ $i -eq 60 ]; then
        echo "✗ Timeout esperando Wildfly"
        exit 1
    fi
    sleep 1
done

# Configurar datasource
echo "Configurando datasource JTA..."
/opt/wildfly/bin/jboss-cli.sh --connect --file=.devcontainer/configure-datasource.cli || {
    echo "Advertencia: No se pudo configurar el datasource automáticamente"
    echo "Puedes configurarlo manualmente ejecutando:"
    echo "  /opt/wildfly/bin/jboss-cli.sh --connect --file=.devcontainer/configure-datasource.cli"
}

echo ""
echo "=== Servicios iniciados ==="
echo "Wildfly: http://localhost:8080"
echo "Wildfly Admin Console: http://localhost:9990 (admin/admin)"
echo "PostgreSQL: localhost:5432"
echo ""
echo "Para detener los servicios, usa: Ctrl+C o pkill -f standalone.sh"

# Mantener el script corriendo
wait $WILDFLY_PID

