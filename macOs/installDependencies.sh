#!/bin/bash
set -e

# Definir diretórios de instalação
source ./projectConfig.sh

WORKING_DIR="$(pwd)"
DEP_DIR="${WORKING_DIR}/dependencies"
BUILD_DIR="${DEP_DIR}/build_${ARCH_NAME}"
INSTALL_DIR="${DEP_DIR}/install_${ARCH_NAME}"

mkdir -p "${DEP_DIR}"
mkdir -p "${BUILD_DIR}"
mkdir -p "${INSTALL_DIR}"

# Extra CMake Modules from the official KDE tarball (needed by Kirigami and the app).
ECM_VERSION="6.32.0"
ECM_INSTALL_DIR="${INSTALL_DIR}/ecm"
if [ ! -f "${ECM_INSTALL_DIR}/share/ECM/cmake/ECMConfig.cmake" ]; then
    echo "Instalando Extra CMake Modules ${ECM_VERSION}..."
    curl -fL -o /tmp/ecm.tar.xz "https://download.kde.org/stable/frameworks/6.32/extra-cmake-modules-${ECM_VERSION}.tar.xz"
    mkdir -p "${DEP_DIR}/ecm-src"
    tar xf /tmp/ecm.tar.xz -C "${DEP_DIR}/ecm-src" --strip-components=1
    cmake -S "${DEP_DIR}/ecm-src" -B "${BUILD_DIR}/ecm" \
        -DCMAKE_INSTALL_PREFIX="${ECM_INSTALL_DIR}" \
        -DCMAKE_OSX_ARCHITECTURES=$ARCH_NAME \
        -DCMAKE_OSX_DEPLOYMENT_TARGET=$OS_TARGET \
        -DBUILD_HTML_DOCS=OFF -DBUILD_MAN_DOCS=OFF
    cmake --build "${BUILD_DIR}/ecm"
    cmake --install "${BUILD_DIR}/ecm"
fi
export ECM_DIR="${ECM_INSTALL_DIR}/share/ECM/cmake"
export CMAKE_PREFIX_PATH="${CMAKE_PREFIX_PATH};${ECM_INSTALL_DIR}"

install_dependency() {
    local REPO_URL=$1
    local VERSION=$2
    local EXTRA_CMAKE_ARGS=${3:-}
    local REPO_NAME=$(basename "$REPO_URL" .git)
    local REPO_DIR="${DEP_DIR}/${REPO_NAME}"

    if [ ! -d "$REPO_DIR" ]; then
        echo "Clonando $REPO_NAME..."
        git clone "$REPO_URL" "$REPO_DIR"
    else
        echo "$REPO_NAME já está clonado."
    fi

    if [ ! -d "${INSTALL_DIR}/${REPO_NAME}" ]; then
        echo "Construindo e instalando $REPO_NAME..."

        cd "$REPO_DIR"
        git checkout "$VERSION"

        mkdir -p "${BUILD_DIR}/${REPO_NAME}"
        cd "${BUILD_DIR}/${REPO_NAME}"
        # shellcheck disable=SC2086
        cmake "$REPO_DIR" -DCMAKE_INSTALL_PREFIX="${INSTALL_DIR}/${REPO_NAME}" -DCMAKE_OSX_ARCHITECTURES=$ARCH_NAME -DCMAKE_OSX_DEPLOYMENT_TARGET=$OS_TARGET ${EXTRA_CMAKE_ARGS}
        make
        make install
        cd "$WORKING_DIR"
    else
        echo "$REPO_NAME já está instalado."
    fi
}

# Install Homebrew dependencies
echo "Instalando ferramentas via Homebrew..."
if [ -n "$QT_DIR" ]; then
    echo "Using official Qt at $QT_DIR; skipping Homebrew qt and CI-provided cmake/ninja/make/pkg-config."
else
    brew update
    brew install cmake make ninja pkg-config
    brew install qt@6 vulkan-headers vulkan-loader molten-vk glib
fi
HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1 brew install p7zip

# The android-platform-tools cask can ship a stale SHA; fetch platform-tools directly.
if [ ! -x "$HOME/platform-tools/adb" ]; then
    curl -fL -o /tmp/platform-tools-darwin.zip https://dl.google.com/android/repository/platform-tools-latest-darwin.zip
    unzip -q -o /tmp/platform-tools-darwin.zip -d "$HOME"
fi
# Make sure CMake's FindPython3 uses the same interpreter that has lxml installed.
export Python3_EXECUTABLE="${Python3_EXECUTABLE:-$(command -v python3)}"
export PYTHON_EXECUTABLE="$Python3_EXECUTABLE"
python3 -m pip install --user --break-system-packages lxml

# Install cmake dependencies
install_dependency "https://github.com/danvratil/qcoro.git" v0.13.0 \
    "-DQCORO_WITH_QTWEBSOCKETS=OFF -DQCORO_WITH_QTQUICK=OFF -DQCORO_WITH_QTTEST=OFF -DQCORO_WITH_QTDBUS=OFF -DQCORO_BUILD_EXAMPLES=OFF -DQCORO_BUILD_TESTING=OFF"
install_dependency "https://invent.kde.org/frameworks/kirigami.git" v6.32.0
# breeze-icons runs tools/generate-24px-versions.py with ${Python_EXECUTABLE}.
# Point it at the interpreter that has lxml installed.
install_dependency "https://github.com/KDE/breeze-icons.git" v6.32.0 \
    "-DPython_EXECUTABLE=${Python3_EXECUTABLE}"

echo "Todas as dependências foram instaladas com sucesso."
