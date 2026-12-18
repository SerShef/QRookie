source ./projectConfig.sh

WORKING_DIR="$(pwd)"
BUILD_DIR="$(pwd)/build_${ARCH_NAME}"

cd "${BUILD_DIR}"

echo "Copying qml to bundle..."
if [ -n "$QT_DIR" ]; then
    SRC_DIR="${QT_DIR}/qml/"
else
    BREW_QML_VERSION=$(ls "$HOMEBREW_CELLAR/qt" | sort -r | head -n 1)
    SRC_DIR="${HOMEBREW_CELLAR}/qt/${BREW_QML_VERSION}/share/qt/qml/"
fi
DEST_DIR="${APP_PATH}/Contents/Resources/Qml/"
FOLDERS=("Qt" "QtCore" "QtNetwork" "QtQml" "QtQuick")
FOLDERS=("QtQuick")

mkdir -p "${DEST_DIR}"
for FOLDER in "${FOLDERS[@]}"; do
    SRC_PATH="${SRC_DIR}${FOLDER}"
    if [ -d "${SRC_PATH}" ]; then
        # Homebrew's Qt6 QML files are symlinks into the Cellar; dereference them
        # so the bundle contains real files instead of links that break on install.
        cp -RL "${SRC_PATH}" "${DEST_DIR}"
        echo "Copied ${SRC_PATH} to ${DEST_DIR}"
    else
        echo "Directory ${SRC_PATH} does not exist"
    fi
done

echo "Packaging the app bundle with macdeployqt..."
MACDEPLOY_ARGS=()
if [ -n "$DEVELOPER_NAME" ] && [ -n "$DEVELOPER_ID" ]; then
    MACDEPLOY_ARGS+=(-codesign="$DEVELOPER_ID" -hardened-runtime -timestamp -sign-for-notarization="$DEVELOPER_ID")
else
    echo "No signing identity configured; packaging without codesign."
fi
macdeployqt "$APP_PATH" "${MACDEPLOY_ARGS[@]}"

if [ -z "$DEVELOPER_NAME" ]; then
    echo "Applying ad-hoc signature to the app bundle..."
    codesign --force --deep --sign - "$APP_PATH"
fi
