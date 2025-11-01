#!/bin/bash
set -e

WILDFLY_HOME=/opt/wildfly

echo "Configurando usuario admin para Wildfly..."

# Verificar si el usuario admin ya existe
MGMT_USERS=$WILDFLY_HOME/standalone/configuration/mgmt-users.properties

if grep -q "^admin=" "$MGMT_USERS" 2>/dev/null; then
    echo "Usuario admin ya existe"
else
    # Crear usuario admin con contraseña "admin" usando add-user.sh
    echo "Creando usuario admin..."
    
    # Usuario: admin, Contraseña: admin, Realm: ManagementRealm, Grupo: SuperUser
    # Referencia: https://docs.wildfly.org/27/Admin_Guide.html
    $WILDFLY_HOME/bin/add-user.sh -u admin -p admin -g SuperUser 2>/dev/null || true
    
    echo "Usuario admin creado con contraseña: admin"
fi

echo "Configuración de usuario completada"

