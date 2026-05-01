#!/usr/bin/env bash
# ==============================================================================
# HelixEdge Linux Build & Packaging Script
#
# Produces:
#   1. A .deb installer for Debian/Ubuntu systems
#   2. A portable .tar.gz archive for any Linux distribution
#
# Prerequisites:
#   - Flutter SDK installed and on PATH
#   - dpkg-deb (included on Debian/Ubuntu)
#   - Standard build tools (cmake, clang, etc.)
#
# Usage:
#   chmod +x packaging/linux/build_linux.sh
#   ./packaging/linux/build_linux.sh
# ==============================================================================

set -euo pipefail

APP_NAME="helixedge"
APP_DISPLAY_NAME="HelixEdge"
APP_VERSION="1.0.0"
APP_DESC="HelixEdge: Offline Multiplexed Genomic Surveillance System"
APP_MAINTAINER="HelixEdge Team <support@helixedge.io>"
APP_ARCH="amd64"
INSTALL_PREFIX="/opt/helixedge"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
BUILD_DIR="${PROJECT_ROOT}/build/linux/x64/release/bundle"
DEB_ROOT="${PROJECT_ROOT}/build/deb_package"
DIST_DIR="${PROJECT_ROOT}/dist"

echo "=========================================="
echo " HelixEdge Linux Build & Packaging"
echo "=========================================="
echo ""

# --------------------------------------------------------------------------
# Step 1: Flutter Build
# --------------------------------------------------------------------------
echo "[1/4] Building Flutter Linux release..."
cd "${PROJECT_ROOT}"
flutter build linux --release

if [ ! -d "${BUILD_DIR}" ]; then
    echo "ERROR: Build directory not found at ${BUILD_DIR}"
    exit 1
fi
echo "      Build complete."

# --------------------------------------------------------------------------
# Step 2: Create .deb package structure
# --------------------------------------------------------------------------
echo "[2/4] Creating .deb package structure..."

rm -rf "${DEB_ROOT}"
mkdir -p "${DEB_ROOT}/DEBIAN"
mkdir -p "${DEB_ROOT}${INSTALL_PREFIX}"
mkdir -p "${DEB_ROOT}/usr/share/applications"
mkdir -p "${DEB_ROOT}/usr/share/icons/hicolor/256x256/apps"
mkdir -p "${DEB_ROOT}/usr/bin"

# Copy the build bundle
cp -r "${BUILD_DIR}"/* "${DEB_ROOT}${INSTALL_PREFIX}/"

# Create symlink in /usr/bin
cat > "${DEB_ROOT}/usr/bin/${APP_NAME}" << 'LAUNCHER'
#!/usr/bin/env bash
exec /opt/helixedge/helixedge_frontend "$@"
LAUNCHER
chmod +x "${DEB_ROOT}/usr/bin/${APP_NAME}"

# Copy .desktop file
cp "${SCRIPT_DIR}/helixedge.desktop" "${DEB_ROOT}/usr/share/applications/"

# If an icon exists, copy it; otherwise create a placeholder
if [ -f "${PROJECT_ROOT}/assets/images/logo.png" ]; then
    cp "${PROJECT_ROOT}/assets/images/logo.png" \
       "${DEB_ROOT}/usr/share/icons/hicolor/256x256/apps/helixedge.png"
fi

# Create DEBIAN/control
cat > "${DEB_ROOT}/DEBIAN/control" << EOF
Package: ${APP_NAME}
Version: ${APP_VERSION}
Section: science
Priority: optional
Architecture: ${APP_ARCH}
Maintainer: ${APP_MAINTAINER}
Description: ${APP_DESC}
 HelixEdge is an offline genomic surveillance system designed for
 edge deployment in resource-constrained clinical environments.
 It processes multiplexed nanopore sequencing data for rapid
 pathogen identification and antimicrobial resistance profiling.
Depends: libgtk-3-0, libsqlite3-0
EOF

# Create DEBIAN/postinst
cat > "${DEB_ROOT}/DEBIAN/postinst" << 'EOF'
#!/usr/bin/env bash
set -e
# Create data directory
mkdir -p /var/lib/helixedge
chmod 755 /var/lib/helixedge
# Update icon cache
if command -v gtk-update-icon-cache &> /dev/null; then
    gtk-update-icon-cache -f /usr/share/icons/hicolor/ 2>/dev/null || true
fi
# Update desktop database
if command -v update-desktop-database &> /dev/null; then
    update-desktop-database /usr/share/applications/ 2>/dev/null || true
fi
echo ""
echo "================================================"
echo " HelixEdge installed successfully!"
echo " Launch from your application menu or run:"
echo "   helixedge"
echo "================================================"
echo ""
EOF
chmod +x "${DEB_ROOT}/DEBIAN/postinst"

# Create DEBIAN/prerm
cat > "${DEB_ROOT}/DEBIAN/prerm" << 'EOF'
#!/usr/bin/env bash
set -e
echo "Removing HelixEdge..."
EOF
chmod +x "${DEB_ROOT}/DEBIAN/prerm"

# Build .deb (only if dpkg-deb is available — Debian/Ubuntu systems)
echo "      Building .deb package..."
mkdir -p "${DIST_DIR}"
if command -v dpkg-deb &> /dev/null; then
    dpkg-deb --build "${DEB_ROOT}" "${DIST_DIR}/${APP_NAME}_${APP_VERSION}_${APP_ARCH}.deb"
    echo "      .deb package created: dist/${APP_NAME}_${APP_VERSION}_${APP_ARCH}.deb"
else
    echo "      NOTICE: dpkg-deb not found (not a Debian system)."
    echo "      .deb package skipped. The portable .tar.gz will be created next."
    echo "      To build a .deb, run this script on a Debian/Ubuntu system."
fi

# --------------------------------------------------------------------------
# Step 3: Create portable .tar.gz archive
# --------------------------------------------------------------------------
echo "[3/4] Creating portable .tar.gz archive..."

TARBALL_NAME="${APP_NAME}-${APP_VERSION}-linux-x64"
TARBALL_DIR="${PROJECT_ROOT}/build/${TARBALL_NAME}"
rm -rf "${TARBALL_DIR}"
mkdir -p "${TARBALL_DIR}"

cp -r "${BUILD_DIR}"/* "${TARBALL_DIR}/"

# Add a run script
cat > "${TARBALL_DIR}/run_helixedge.sh" << 'RUNSCRIPT'
#!/usr/bin/env bash
# HelixEdge Portable Launcher
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export LD_LIBRARY_PATH="${SCRIPT_DIR}/lib:${LD_LIBRARY_PATH:-}"
exec "${SCRIPT_DIR}/helixedge_frontend" "$@"
RUNSCRIPT
chmod +x "${TARBALL_DIR}/run_helixedge.sh"

# Add a README
cat > "${TARBALL_DIR}/README.txt" << 'README'
HelixEdge: Offline Multiplexed Genomic Surveillance System
==========================================================

To run:
  ./run_helixedge.sh

Requirements:
  - GTK 3.0 runtime libraries
  - SQLite 3 runtime library

For installation via .deb package, see the dist/ directory.
README

cd "${PROJECT_ROOT}/build"
tar -czf "${DIST_DIR}/${TARBALL_NAME}.tar.gz" "${TARBALL_NAME}/"
echo "      Archive created: dist/${TARBALL_NAME}.tar.gz"

# --------------------------------------------------------------------------
# Step 4: Summary
# --------------------------------------------------------------------------
echo ""
echo "[4/4] Build complete!"
echo ""
echo "  Artifacts in dist/:"
ls -lh "${DIST_DIR}/" 2>/dev/null || echo "  (check build output)"
echo ""
echo "  .deb install:  sudo dpkg -i dist/${APP_NAME}_${APP_VERSION}_${APP_ARCH}.deb"
echo "  Portable run:  tar xzf dist/${TARBALL_NAME}.tar.gz && cd ${TARBALL_NAME} && ./run_helixedge.sh"
echo ""
