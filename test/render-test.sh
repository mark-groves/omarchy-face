#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export QT_FORCE_STDERR_LOGGING=1 QT_QPA_PLATFORM=offscreen QSG_RHI_BACKEND=opengl QT_SCALE_FACTOR=1
for backend in rhi software; do
  QT_QUICK_BACKEND=$backend timeout 15 /usr/lib/qt6/bin/qmltestrunner -input test/tst_Scan.qml
done
