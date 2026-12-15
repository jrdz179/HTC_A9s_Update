# Entorno reproducible de compilación para LineageOS 14.1 (Android 7.1.2)
# Dispositivo objetivo: HTC One A9s (htc_e36_ml_uhl / MT6755)
# Base Ubuntu 18.04 LTS: última LTS con Python 2.7, OpenJDK 8 y glibc/libncurses5
# compatibles con el toolchain y el servidor Jack de Android 7.1.2.

FROM ubuntu:18.04

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    USE_CCACHE=1 \
    CCACHE_COMPRESS=1 \
    CCACHE_EXEC=/usr/bin/ccache

# Dependencias oficiales de AOSP / LineageOS 14.1 + herramientas ext4/bootimg
RUN apt-get update && apt-get install -y --no-install-recommends \
    bc \
    bison \
    build-essential \
    ca-certificates \
    ccache \
    cpio \
    curl \
    e2fsprogs \
    flex \
    g++-multilib \
    gcc-multilib \
    git \
    git-lfs \
    gnupg \
    gperf \
    imagemagick \
    lib32ncurses5-dev \
    lib32readline-dev \
    lib32z1-dev \
    liblz4-tool \
    libncurses5-dev \
    libsdl1.2-dev \
    libssl-dev \
    libwxgtk3.0-dev \
    libxml2 \
    libxml2-utils \
    lzop \
    openjdk-8-jdk \
    pngcrush \
    python \
    python3 \
    rsync \
    schedtool \
    squashfs-tools \
    sudo \
    unzip \
    wget \
    xsltproc \
    zip \
    zlib1g-dev \
    && rm -rf /var/lib/apt/lists/*

# Instalar herramienta 'repo' oficial de Google (versión compatible con Python 3 en Ubuntu 18.04)
RUN curl -fsSL https://storage.googleapis.com/git-repo-downloads/repo -o /usr/local/bin/repo \
    && chmod 0755 /usr/local/bin/repo

# Configurar Java 8 por defecto (requerido por LineageOS 14.1 / Jack)
ENV JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64
ENV PATH="${JAVA_HOME}/bin:${PATH}"

# Crear usuario no-root configurable para evitar archivos propiedad de root en el host
ARG BUILD_USER=builder
ARG BUILD_UID=1000
ARG BUILD_GID=1000

RUN groupadd -g "${BUILD_GID}" "${BUILD_USER}" \
    && useradd -m -u "${BUILD_UID}" -g "${BUILD_GID}" -s /bin/bash "${BUILD_USER}" \
    && echo "${BUILD_USER} ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/${BUILD_USER}" \
    && chmod 0440 "/etc/sudoers.d/${BUILD_USER}"

# Habilitar TLSv1/TLSv1.1 en OpenJDK 8u292+ para el servidor local Jack de Android 7.1.2
RUN sed -i 's/TLSv1, TLSv1.1, //g' /etc/java-8-openjdk/security/java.security

USER ${BUILD_USER}
WORKDIR /workspace

CMD ["/bin/bash"]
