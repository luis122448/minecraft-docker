#!/bin/bash
# Usage: install.sh [-f|--force]
#   Existing world data in ./data is backed up and kept, unless you confirm
#   the reset at the prompt or pass -f / --force.

cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1

FORCE=false
case "${1:-}" in
  -f|--force) FORCE=true ;;
esac

ENV_FILE=".env"
ENV_FILE_BAK=".env.bak"

echo "Backing up environment variables file: $ENV_FILE_BAK"
cp -r "$ENV_FILE" "$ENV_FILE_BAK" &&

rm -rf "$ENV_FILE" &&

echo "Creating environment variables file: $ENV_FILE"
touch "$ENV_FILE" &&

# Environment variables
cat <<EOF > ".env"
# Important: This file is used by docker-compose.yml
EULA=true
SERVER_NAME="La Mantita Server"
SERVER_PORT=25565
VERSION=1.20.1

# Modpack
TYPE=CURSEFORGE
CF_SERVER_MOD=/data/mods/server.zip
CF_BASE_DIR=/data

# Rcon
ENABLE_RCON=true
RCON_PASSWORD=***

# Server properties
MODE=survival
DIFFICULTY=hard
ALLOW_CHEATS=true
MAX_PLAYERS=20
ONLINE_MODE=false
USER_SERVER=***
IP_SERVER=***
EOF

# Stop the server before backing up and modifying the data
sudo docker compose down

if [ -d ./data ] && [ -n "$(ls -A ./data 2>/dev/null)" ]; then
  echo "Backing up data directory"
  bash ./backup.sh || { echo "Error: backup failed, aborting without touching ./data" >&2; exit 1; }

  WIPE_DATA=false
  if [ "$FORCE" = true ]; then
    WIPE_DATA=true
  elif [ -t 0 ]; then
    read -r -p "Delete the existing world in ./data and start a fresh one? (y/N): " confirm_delete || confirm_delete=""
    [[ "$confirm_delete" =~ ^[Yy]$ ]] && WIPE_DATA=true
  fi

  if [ "$WIPE_DATA" = true ]; then
    echo "Removing ./data"
    rm -rf ./data
  else
    echo "Keeping the existing world in ./data (use --force to reset it)"
  fi
fi

# Server pack used by CF_SERVER_MOD=/data/mods/server.zip (./data is mounted as /data)
echo "Zipping server mods"
mkdir -p ./data/mods &&
rm -f ./data/mods/server.zip &&
zip -r ./data/mods/server.zip ./server
