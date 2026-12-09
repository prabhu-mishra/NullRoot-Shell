#!/usr/bin/env bash
# 1.25.0: AppImages (Install / remove apps → AppImages). Double-clicking an AppImage
# opens it in NullRoot, and AppImage updates are looked for after login and every 6 hours.
exec "$NR_DIR/scripts/apps-setup.sh"
