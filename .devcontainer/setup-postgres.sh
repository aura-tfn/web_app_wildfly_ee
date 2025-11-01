#!/bin/bash
set -e

echo "Configurando PostgreSQL..."

# Iniciar PostgreSQL
sudo service postgresql start || true

# Esperar a que PostgreSQL esté listo
sleep 3

# Crear base de datos y usuario
sudo -u postgres psql -c "CREATE USER wildfly_user WITH PASSWORD 'wildfly_pass';" || echo "Usuario ya existe"
sudo -u postgres psql -c "ALTER USER wildfly_user CREATEDB;" || true
sudo -u postgres psql -c "CREATE DATABASE wildfly_db OWNER wildfly_user;" || echo "Base de datos ya existe"
sudo -u postgres psql -c "GRANT ALL PRIVILEGES ON DATABASE wildfly_db TO wildfly_user;" || true

echo "PostgreSQL configurado exitosamente"
echo "Base de datos: wildfly_db"
echo "Usuario: wildfly_user"
echo "Contraseña: wildfly_pass"

