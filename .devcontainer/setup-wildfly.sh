#!/bin/bash
set -e

WILDFLY_HOME=/opt/wildfly
JBOSS_CLI=$WILDFLY_HOME/bin/jboss-cli.sh
POSTGRESQL_DRIVER=/tmp/postgresql-42.7.1.jar

# Variables de configuración de base de datos (ajustar según el entorno)
DB_HOST=${DB_HOST:-localhost}
DB_PORT=${DB_PORT:-5432}
DB_NAME=${DB_NAME:-wildfly_db}
DB_USER=${DB_USER:-wildfly_user}
DB_PASS=${DB_PASS:-wildfly_pass}

echo "Configurando Wildfly con datasource JTA para PostgreSQL..."

# Descargar driver PostgreSQL si no existe
if [ ! -f $POSTGRESQL_DRIVER ]; then
    echo "Descargando driver PostgreSQL..."
    curl -L -o $POSTGRESQL_DRIVER https://jdbc.postgresql.org/download/postgresql-42.7.1.jar
fi

# Crear estructura de módulo PostgreSQL
MODULE_DIR=$WILDFLY_HOME/modules/org/postgresql/main
mkdir -p $MODULE_DIR

# Copiar driver al módulo
cp $POSTGRESQL_DRIVER $MODULE_DIR/

# Crear module.xml con dependencias correctas
cat > $MODULE_DIR/module.xml <<'MODULE_EOF'
<?xml version="1.0" encoding="UTF-8"?>
<module xmlns="urn:jboss:module:1.9" name="org.postgresql">
    <resources>
        <resource-root path="postgresql-42.7.1.jar"/>
    </resources>
    <dependencies>
        <module name="javax.api"/>
        <module name="javax.transaction.api"/>
        <module name="javax.servlet.api" optional="true"/>
    </dependencies>
</module>
MODULE_EOF

echo "Módulo PostgreSQL creado"

# Función para esperar a que WildFly esté disponible
wait_for_wildfly() {
    echo "Esperando a que WildFly esté disponible..."
    local max_attempts=30
    local attempt=0
    
    while [ $attempt -lt $max_attempts ]; do
        if $JBOSS_CLI --connect --command=":read-attribute(name=server-state)" 2>/dev/null | grep -q "running"; then
            echo "WildFly está disponible"
            return 0
        fi
        attempt=$((attempt + 1))
        echo "Intento $attempt de $max_attempts..."
        sleep 2
    done
    
    echo "ERROR: WildFly no está disponible después de $max_attempts intentos"
    return 1
}

# Función para configurar el datasource
configure_datasource() {
    echo "Configurando datasource PostgreSQL..."
    
    # Verificar si el driver ya existe, si no, agregarlo
    $JBOSS_CLI --connect --command="/subsystem=datasources/jdbc-driver=postgresql:read-resource" 2>/dev/null || \
    $JBOSS_CLI --connect --command="/subsystem=datasources/jdbc-driver=postgresql:add(driver-name=postgresql,driver-module-name=org.postgresql,driver-class-name=org.postgresql.Driver,driver-xa-datasource-class-name=org.postgresql.xa.PGXADataSource)"
    
    echo "Driver PostgreSQL configurado"
    
    # Eliminar datasource existente si existe
    $JBOSS_CLI --connect --command="/subsystem=datasources/data-source=PostgreSQLDS:remove" 2>/dev/null || true
    
    # Configurar datasource JTA con propiedades básicas
    $JBOSS_CLI --connect --command="/subsystem=datasources/data-source=PostgreSQLDS:add( \
        jndi-name=java:jboss/datasources/PostgreSQLDS, \
        driver-name=postgresql, \
        connection-url=jdbc:postgresql://${DB_HOST}:${DB_PORT}/${DB_NAME}, \
        user-name=${DB_USER}, \
        password=${DB_PASS}, \
        jta=true, \
        use-java-context=true, \
        enabled=true)"
    
    echo "Datasource PostgreSQLDS configurado"
    
    # Configurar pool de conexiones
    $JBOSS_CLI --connect --command="/subsystem=datasources/data-source=PostgreSQLDS:write-attribute(name=min-pool-size,value=5)"
    $JBOSS_CLI --connect --command="/subsystem=datasources/data-source=PostgreSQLDS:write-attribute(name=max-pool-size,value=20)"
    $JBOSS_CLI --connect --command="/subsystem=datasources/data-source=PostgreSQLDS:write-attribute(name=pool-prefill,value=true)"
    
    # Configurar timeouts
    $JBOSS_CLI --connect --command="/subsystem=datasources/data-source=PostgreSQLDS:write-attribute(name=blocking-timeout-wait-millis,value=5000)"
    $JBOSS_CLI --connect --command="/subsystem=datasources/data-source=PostgreSQLDS:write-attribute(name=idle-timeout-minutes,value=15)"
    $JBOSS_CLI --connect --command="/subsystem=datasources/data-source=PostgreSQLDS:write-attribute(name=query-timeout,value=300)"
    
    # Configurar validación de conexiones específica para PostgreSQL
    $JBOSS_CLI --connect --command="/subsystem=datasources/data-source=PostgreSQLDS:write-attribute(name=valid-connection-checker-class-name,value=org.jboss.jca.adapters.jdbc.extensions.postgres.PostgreSQLValidConnectionChecker)"
    $JBOSS_CLI --connect --command="/subsystem=datasources/data-source=PostgreSQLDS:write-attribute(name=exception-sorter-class-name,value=org.jboss.jca.adapters.jdbc.extensions.postgres.PostgreSQLExceptionSorter)"
    $JBOSS_CLI --connect --command="/subsystem=datasources/data-source=PostgreSQLDS:write-attribute(name=validate-on-match,value=true)"
    $JBOSS_CLI --connect --command="/subsystem=datasources/data-source=PostgreSQLDS:write-attribute(name=background-validation,value=false)"
    
    # Configurar otras opciones
    $JBOSS_CLI --connect --command="/subsystem=datasources/data-source=PostgreSQLDS:write-attribute(name=use-ccm,value=true)"
    
    echo "Propiedades del datasource configuradas correctamente"
    
    # Probar la conexión
    echo "Probando conexión al datasource..."
    if $JBOSS_CLI --connect --command="/subsystem=datasources/data-source=PostgreSQLDS:test-connection-in-pool" | grep -q "success"; then
        echo "✓ Conexión al datasource PostgreSQLDS exitosa"
        
        # Ejecutar reload de WildFly para aplicar todos los cambios
        echo ""
        echo "Recargando configuración de WildFly..."
        $JBOSS_CLI --connect --command=":reload"
        echo "✓ Comando reload ejecutado"
        
        return 0
    else
        echo "✗ ERROR: No se pudo conectar al datasource"
        return 1
    fi
}

# Verificar si WildFly ya está corriendo
if ! pgrep -f "jboss-modules.jar" > /dev/null; then
    echo "WildFly no está corriendo. Iniciando WildFly en segundo plano..."
    $WILDFLY_HOME/bin/standalone.sh -b 0.0.0.0 -bmanagement 0.0.0.0 &
    WILDFLY_PID=$!
    echo "WildFly iniciado con PID: $WILDFLY_PID"
fi

# Esperar a que WildFly esté disponible
if wait_for_wildfly; then
    # Configurar datasource
    if configure_datasource; then
        # Esperar a que WildFly complete el reload
        echo ""
        echo "Esperando a que WildFly complete el reinicio..."
        sleep 5
        
        if wait_for_wildfly; then
            echo ""
            echo "=========================================="
            echo "Configuración completada exitosamente"
            echo "=========================================="
            echo "Datasource JNDI: java:jboss/datasources/PostgreSQLDS"
            echo "Base de datos: ${DB_HOST}:${DB_PORT}/${DB_NAME}"
            echo "Usuario: ${DB_USER}"
            echo "WildFly recargado y operativo"
            echo "=========================================="
        else
            echo "ADVERTENCIA: WildFly puede estar reiniciándose"
            echo "La configuración se completó pero verifica el estado del servidor"
        fi
    else
        echo ""
        echo "ERROR: Falló la configuración del datasource"
        echo "Verifica que PostgreSQL esté corriendo y accesible en ${DB_HOST}:${DB_PORT}"
        exit 1
    fi
else
    echo "ERROR: No se pudo conectar a WildFly"
    exit 1
fi
