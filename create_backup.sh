
#!/bin/bash

set -euo pipefail

# Always run from the project root directory
PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$PROJECT_DIR"

BACKUP_DIR="$PROJECT_DIR/backups"
TIMESTAMP="$(date '+%Y-%m-%d_%H-%M-%S')"

BACKUP_NAME="mymoney_backup_${TIMESTAMP}.zip"
TEMP_ARCHIVE="/tmp/${BACKUP_NAME}"

mkdir -p "$BACKUP_DIR"

echo "===================================="
echo "       MYMONEY BACKUP STARTED"
echo "===================================="

# Create a complete project backup
zip -r "$TEMP_ARCHIVE" . \
  -x "./backups/*" \
  "./build/*" \
  "./.dart_tool/*" \
  "./.git/*" \
  "./.DS_Store" \
  "*/.DS_Store"

echo ""
echo "Verifying backup..."

# Verify archive integrity
unzip -t "$TEMP_ARCHIVE" > /dev/null

echo "Backup verified successfully."

# Delete previous MyMoney ZIP backups only after verification
find "$BACKUP_DIR" -maxdepth 1 -type f \
  -name "mymoney_backup_*.zip" -delete

# Move new backup into the backups folder
mv "$TEMP_ARCHIVE" "$BACKUP_DIR/$BACKUP_NAME"

echo ""
echo "===================================="
echo "       BACKUP COMPLETED!"
echo "===================================="
echo "Location: $BACKUP_DIR/$BACKUP_NAME"
echo "Size: $(du -h "$BACKUP_DIR/$BACKUP_NAME" | cut -f1)"
echo ""
