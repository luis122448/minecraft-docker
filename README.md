![Project logo](./resources/logo.png)

# Minecraft Docker Server

Docker Compose and Bash scripts to install, run, back up and restart a modded Minecraft 1.20.1 server.

![Bash](https://img.shields.io/badge/Bash-4EAA25?logo=gnubash&logoColor=white)
![Docker](https://img.shields.io/badge/Docker_Compose-2496ED?logo=docker&logoColor=white)
![Minecraft](https://img.shields.io/badge/Minecraft-1.20.1%20Forge-62B47A?logo=minecraft&logoColor=white)
![itzg/minecraft-server](https://img.shields.io/badge/image-itzg%2Fminecraft--server-blue)

> **Status:** this is the first version of the project (October 2024). It was superseded by [minecraft-server-bash](https://github.com/luis122448/minecraft-server-bash); see [Related repositories](#related-repositories).

---

## Overview

This repository wraps the [`itzg/minecraft-server`](https://github.com/itzg/docker-minecraft-server) Docker image with a few shell scripts. It:

- writes a fixed `.env` file for the container (Minecraft 1.20.1, `TYPE=CURSEFORGE`, survival, RCON enabled);
- zips the local `./server` directory (Forge 1.20.1-47.3.11 installer and its start script) into `./data/mods/server.zip`, the server pack the container reads through `CF_SERVER_MOD`;
- keeps all server data in `./data` inside the repository, mounted as `/data` in the container;
- starts, stops, restarts and backs up the server with Docker Compose.

There is no restore script and no SSH tunnel in this repository; both were added later in minecraft-server-bash.

## Features

- **Single Compose service** `mc` (container `minecraft-server`) exposing the game port `25565` and the RCON port `25575`.
- **Fixed configuration**: `install.sh` always writes the same `.env`; edit the values in the script or in `.env`.
- **Safe re-install**: `install.sh` stops the server, backs up `./data` and keeps the existing world unless you confirm the reset or pass `--force`.
- **Zip backups** of `./data` into `./backups`, with automatic deletion of backups older than 30 days.
- **Mods update**: `restart.sh` copies `./mods` into the server installation and redeploys.
- **RCON** for remote console access, plus a sample gamerules script.
- **Port test**: `test/` starts an nginx container on port 80 to check that the host is reachable.

## Architecture

```mermaid
flowchart LR
    P[Players] -->|"25565/tcp"| C
    A[Admin / RCON client] -->|"25575/tcp"| C
    subgraph H[Host machine]
        S[Bash scripts] -->|write| E[.env]
        S -->|"zip ./server"| Z["./data/mods/server.zip"]
        E --> C["Docker Compose<br/>itzg/minecraft-server<br/>container: minecraft-server"]
        C <--> D["./data (mounted as /data)"]
        Z --> D
        S -->|zip| B["./backups"]
    end
```

## Requirements

- Linux with `sudo`
- Docker and the Docker Compose plugin (`docker compose`)
- `zip`
- `ufw` (only for `test/test.sh`)
- Java (only to run `server/start.sh` by hand)

## Quick start

All scripts use paths relative to the repository root, so run them from there.

```bash
# 1. Clone the repository
git clone https://github.com/luis122448/minecraft-docker.git
cd minecraft-docker

# 2. Set your own values in install.sh (RCON_PASSWORD and the other placeholders)

# 3. Write .env, back up existing data and build the server pack
bash install.sh            # keeps an existing world (asks before deleting it)
bash install.sh --force    # backs up, then deletes ./data for a fresh world

# 4. Start the server
bash deploy.sh
sudo docker ps             # container "minecraft-server" should be running
```

`install.sh` does not start the server; it leaves it stopped after `docker compose down`.

### `install.sh` options

| Flag | Meaning | Default |
|------|---------|---------|
| `-f`, `--force` | Delete the existing `./data` (after a backup) without asking | off |

Without `--force`, `install.sh` asks before deleting an existing world (default **No**); when there is no terminal it keeps the world. If the backup fails, it aborts without touching `./data`.

### Connecting

| From | Address |
|------|---------|
| Same machine | `localhost:25565` |
| Local network | `<host-lan-ip>:25565` |
| RCON console | `<host>:25575` with the RCON password |

## Configuration

### Container variables (`.env`, written by `install.sh`)

`install.sh` overwrites `.env` on every run (the previous file is copied to `.env.bak`). The values below are the ones in the script. The script ships with `***` for `RCON_PASSWORD`, `USER_SERVER` and `IP_SERVER`; they are shown here as placeholders in angle brackets and you must replace them.

| Variable | Value in `install.sh` | Purpose |
|----------|-----------------------|---------|
| `EULA` | `true` | Accept the Minecraft EULA |
| `SERVER_NAME` | `"La Mantita Server"` | Server name |
| `SERVER_PORT` | `25565` | Game port inside the container |
| `VERSION` | `1.20.1` | Minecraft version |
| `TYPE` | `CURSEFORGE` | Install from a server pack |
| `CF_SERVER_MOD` | `/data/mods/server.zip` | Server pack built from `./server` |
| `CF_BASE_DIR` | `/data` | Base directory for the pack |
| `ENABLE_RCON` | `true` | Enable RCON |
| `RCON_PASSWORD` | `<your-rcon-password>` | RCON password |
| `MODE` | `survival` | Game mode |
| `DIFFICULTY` | `hard` | Difficulty |
| `ALLOW_CHEATS` | `true` | Allow cheats |
| `MAX_PLAYERS` | `20` | Player limit |
| `ONLINE_MODE` | `false` | Skip Mojang account checks |
| `USER_SERVER` | `<ssh-user>` | Not read by the scripts or the image |
| `IP_SERVER` | `<remote-vm-host>` | Not read by the scripts or the image |

`scripts/gamerules.sh` also expects `RCON_PASSWORD` in its environment. `.env`, `.env.bak`, keys, `./data` and `./backups` are git-ignored; never commit them.

### Files and paths

| Path | Purpose |
|------|---------|
| `./data` | Container `/data` volume (world, configs, server pack) |
| `./data/scripts` | Mounted as `/scripts` in the container |
| `./backups` | Zip backups (`data-DDMMYYYY-HHMMSS.zip`) |
| `./server` | Forge `forge-1.20.1-47.3.11-installer.jar` and `start.sh`, zipped into the server pack |
| `./mods` | Mod JARs (`alexsmobs-1.22.9.jar`, `citadel-2.6.0-1.20.1.jar`) |
| `scripts/gamerules.sh` | Waits 60 s, then sets `naturalRegeneration false` and `playersSleepingPercentage 30` with `rcon-cli` |

## Operations

| Task | Command | Notes |
|------|---------|-------|
| Install / reconfigure | `bash install.sh [--force]` | Writes `.env`, stops the server, backs up `./data`, keeps or deletes the world, rebuilds `./data/mods/server.zip` |
| Deploy | `bash deploy.sh` | `docker compose down`, then `docker compose up -d --force-recreate` (the `git pull` line is commented out) |
| Stop | `bash stop.sh` | `docker compose down` |
| Backup | `bash backup.sh` | Zips `./data` to `./backups/data-DDMMYYYY-HHMMSS.zip` and deletes backups older than 30 days. It does not stop the server |
| Update mods / restart | `bash restart.sh` | If `./data/server/nogui/mods` exists, copies `./mods` into `./data/server/nogui`; then runs `deploy.sh` |
| Forge install by hand | `cd server && bash start.sh` | `java -Xmx2G -Xms2G -jar forge-1.20.1-47.3.11-installer.jar --installServer nogui` |
| Port test | `bash test/test.sh` | Opens port 80 in `ufw`, runs `docker compose down` (this also stops the Minecraft server) and starts nginx from `test/docker-compose.yml` on port 80 |

To restore a backup, stop the server and extract the zip from the repository root (`unzip ./backups/data-<timestamp>.zip`), since the archive stores the `./data` prefix.

## Project structure

```
minecraft-docker/
├── install.sh            # write .env, back up and prepare ./data, build the server pack
├── docker-compose.yml    # itzg/minecraft-server service "mc" (container minecraft-server)
├── deploy.sh             # (re)start
├── stop.sh               # stop
├── restart.sh            # copy mods + redeploy
├── backup.sh             # zip ./data with 30-day retention
├── server/               # Forge installer JAR + start.sh (zipped into server.zip)
├── mods/                 # mod JARs
├── scripts/gamerules.sh  # sample RCON gamerules
├── test/                 # nginx port test (test.sh, docker-compose.yml)
└── resources/            # logo.png
```

## Troubleshooting

- **Server crashes on start**: check that the mods and the server pack match Minecraft 1.20.1 and Forge 47.3.11 (`sudo docker logs minecraft-server`).
- **RCON rejects the password**: replace the placeholder `RCON_PASSWORD` in `install.sh` before running it, or edit `.env` and redeploy (re-running `install.sh` overwrites `.env`).
- **`restart.sh` prints "No server mods found"**: `./data/server/nogui/mods` does not exist yet; start the server once so the pack is installed.
- **Minecraft went down after the port test**: `test/test.sh` stops the main stack; run `bash deploy.sh` again.
- **`install.sh` aborts with "backup failed"**: check `zip` and free disk space; `./data` was not modified.

## Related repositories

- [minecraft-server-bash](https://github.com/luis122448/minecraft-server-bash): the successor. Its first commit (2024-10-27) came 12 days after the last commit here (2024-10-15). It reuses the same `itzg/minecraft-server` setup and adds a flag-driven `install.sh` (version, mode, Vanilla or Forge, RAM, RCON password), host volumes under `/var/www/minecraft-server`, a restore script, a world reset script and an autossh reverse tunnel. New work happens there.

## Author

**Luis Antonio Calvo Quispe**

- Portal: [bbg.pe](https://bbg.pe)
- GitHub: [@luis122448](https://github.com/luis122448)
