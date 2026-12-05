# syntax=docker/dockerfile:1

# =============================================================================
# ChassIA — image d'outillage Flutter (build, analyze, test, APK)
#
# Cette image ne sert PAS à exécuter l'application : Docker ne gère pas
# l'émulateur Android ni le débogage USB. Elle garantit que tous les membres
# de l'équipe (et la CI) utilisent exactement le même environnement :
# Flutter 3.47.7 / Dart 3.13.5, JDK 17, Android SDK 36, build-tools 36.0.0.
#
# ⚠️ La version Flutter ci-dessous doit rester identique à :
#    - .fvmrc                         ({"flutter": "3.47.7"})
#    - docker-compose.yml             (build.args.FLUTTER_VERSION)
#    - scripts/check_flutter_version.sh (vérifie les trois)
#
# L'utilisateur root est volontaire : c'est une image de développement jetable
# (pas de service exposé), et cela évite les problèmes de droits entre le
# volume monté depuis l'hôte (Windows/Linux) et le cache pub dans le conteneur.
# Pour un usage CI/production, ajouter un utilisateur non-root dédié.
# =============================================================================
FROM ubuntu:24.04

ARG FLUTTER_VERSION=3.47.7
# URL pinnée par numéro de build : commandlinetools 19.0, build 13114758
# (le suffixe « _latest » fait partie du nom officiel du fichier, mais le
# numéro de build, lui, fige bien la version téléchargée).
ARG ANDROID_CMDLINE_TOOLS_URL=https://dl.google.com/android/repository/commandlinetools-linux-13114758_latest.zip

ENV DEBIAN_FRONTEND=noninteractive \
    FLUTTER_VERSION=${FLUTTER_VERSION} \
    FLUTTER_HOME=/opt/flutter \
    ANDROID_SDK_ROOT=/opt/android-sdk \
    ANDROID_HOME=/opt/android-sdk \
    JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64 \
    PUB_CACHE=/root/.pub-cache \
    PATH=/opt/flutter/bin:/opt/android-sdk/cmdline-tools/latest/bin:/opt/android-sdk/platform-tools:${PATH}

# Outils système + JDK 17 (exigé par Gradle/AGP et les options Java 17 du projet).
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        git \
        libglu1-mesa \
        openjdk-17-jdk-headless \
        unzip \
        xz-utils \
        zip \
    && rm -rf /var/lib/apt/lists/*

# Flutter, version figée (archive officielle stable Linux).
RUN curl -fsSL \
        "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" \
        -o /tmp/flutter.tar.xz \
    && tar -xJf /tmp/flutter.tar.xz -C /opt \
    && rm /tmp/flutter.tar.xz \
    && git config --global --add safe.directory /opt/flutter \
    && flutter config --no-analytics

# Android cmdline-tools : dézippé dans cmdline-tools/latest (structure attendue
# par sdkmanager), puis acceptation des licences et installation des composants.
RUN mkdir -p "${ANDROID_SDK_ROOT}/cmdline-tools" \
    && curl -fsSL "${ANDROID_CMDLINE_TOOLS_URL}" -o /tmp/cmdline-tools.zip \
    && unzip -q /tmp/cmdline-tools.zip -d /tmp/android-cmdline-tools \
    && mv /tmp/android-cmdline-tools/cmdline-tools "${ANDROID_SDK_ROOT}/cmdline-tools/latest" \
    && rm -rf /tmp/android-cmdline-tools /tmp/cmdline-tools.zip \
    && (yes | sdkmanager --licenses > /dev/null || true)

RUN sdkmanager --install \
        "platform-tools" \
        "platforms;android-36" \
        "build-tools;36.0.0" \
    && flutter config --android-sdk "${ANDROID_SDK_ROOT}"

WORKDIR /app

# safe.directory : le dépôt est monté depuis l'hôte avec un autre propriétaire.
RUN git config --global --add safe.directory /app

# Couche de cache : les dépendances Dart sont résolues une fois, puis le cache
# pub est partagé via le volume nommé « pub-cache » de docker-compose.yml.
COPY pubspec.* ./
RUN flutter pub get

COPY . .

CMD ["bash"]
