FROM ubuntu:22.04

# Evitar prompts interactivos durante la instalación
ENV DEBIAN_FRONTEND=noninteractive

# Configurar locale para evitar warnings
ENV LANG=en_US.UTF-8 \
    LANGUAGE=en_US:en \
    LC_ALL=en_US.UTF-8

# Instalar dependencias base incluyendo locales
RUN apt-get update && apt-get install -y \
    curl \
    wget \
    unzip \
    sudo \
    gnupg2 \
    software-properties-common \
    apt-transport-https \
    ca-certificates \
    locales \
    && rm -rf /var/lib/apt/lists/* && \
    locale-gen en_US.UTF-8

# Instalar Java 17 (OpenJDK)
RUN apt-get update && apt-get install -y \
    openjdk-17-jdk \
    && rm -rf /var/lib/apt/lists/*

ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
ENV PATH=$PATH:$JAVA_HOME/bin

# Instalar PostgreSQL
RUN apt-get update && apt-get install -y \
    postgresql \
    postgresql-contrib \
    && rm -rf /var/lib/apt/lists/*

# Instalar Maven
ARG MAVEN_VERSION=3.9.6
ARG MAVEN_HOME=/opt/maven
RUN wget -q https://archive.apache.org/dist/maven/maven-3/${MAVEN_VERSION}/binaries/apache-maven-${MAVEN_VERSION}-bin.tar.gz \
    && tar -xzf apache-maven-${MAVEN_VERSION}-bin.tar.gz -C /opt \
    && mv /opt/apache-maven-${MAVEN_VERSION} ${MAVEN_HOME} \
    && rm apache-maven-${MAVEN_VERSION}-bin.tar.gz \
    || (echo "Error descargando Maven" && exit 1)

ENV MAVEN_HOME=${MAVEN_HOME}
ENV PATH=$PATH:${MAVEN_HOME}/bin

# Descargar e instalar Wildfly 27
ARG WILDFLY_VERSION=27.0.1.Final
ARG WILDFLY_HOME=/opt/wildfly
RUN wget -q https://github.com/wildfly/wildfly/releases/download/${WILDFLY_VERSION}/wildfly-${WILDFLY_VERSION}.tar.gz \
    && tar -xzf wildfly-${WILDFLY_VERSION}.tar.gz -C /opt \
    && mv /opt/wildfly-${WILDFLY_VERSION} ${WILDFLY_HOME} \
    && rm wildfly-${WILDFLY_VERSION}.tar.gz \
    || (echo "Error descargando Wildfly" && exit 1)

ENV WILDFLY_HOME=${WILDFLY_HOME}
ENV JBOSS_HOME=${WILDFLY_HOME}
ENV PATH=$PATH:${WILDFLY_HOME}/bin

# Crear usuario para desarrollo (vscode si no existe)
RUN if ! id -u vscode > /dev/null 2>&1; then \
        groupadd -r vscode && \
        useradd -r -g vscode -m -s /bin/bash vscode && \
        echo "vscode ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers; \
    fi

# Crear directorios necesarios
RUN mkdir -p /workspace && \
    if id -u vscode > /dev/null 2>&1; then \
        chown -R vscode:vscode /workspace; \
    fi

# Copiar scripts de configuración
COPY .devcontainer/setup-postgres.sh /usr/local/bin/
COPY .devcontainer/setup-wildfly.sh /usr/local/bin/
COPY .devcontainer/setup-wildfly-user.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/setup-postgres.sh /usr/local/bin/setup-wildfly.sh /usr/local/bin/setup-wildfly-user.sh && \
    bash -n /usr/local/bin/setup-postgres.sh && \
    bash -n /usr/local/bin/setup-wildfly.sh && \
    bash -n /usr/local/bin/setup-wildfly-user.sh

# Dar permisos a vscode para usar Wildfly
RUN if id -u vscode > /dev/null 2>&1; then \
        chown -R vscode:vscode ${WILDFLY_HOME}; \
    fi

# Exponer puertos
EXPOSE 8080 9990 5432

# Usuario por defecto será manejado por devcontainer.json
# Mantener como root para permitir que devcontainer configure el usuario

