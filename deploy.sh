#!/bin/bash
# Description: Deploy the application

# Restar Tunnel SSH
# ssh -i "./ssh/key.pem" -N -R 25565:localhost:25565 <ssh-user>@<remote-vm-host>

# Stop the application
sudo docker compose down

# Pull the latest changes
# sudo git pull origin main

# Build and run the application
sudo docker compose up --build --force-recreate --no-deps -d
