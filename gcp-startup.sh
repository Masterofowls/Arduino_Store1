#!/bin/bash

# Google Cloud Startup Script
# Run this script on the GCP instance after SSH connection

set -e

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}Arduino Store - Google Cloud Quick Start${NC}"
echo ""

# Step 1: Check prerequisites
echo "Checking prerequisites..."
command -v git >/dev/null 2>&1 || { echo "Git not installed"; exit 1; }
command -v sudo >/dev/null 2>&1 || { echo "sudo not available"; exit 1; }

# Step 2: Update system
echo "Updating system..."
sudo apt-get update -qq

# Step 3: Clone repository
REPO_DIR="/opt/arduino-store"
if [ ! -d "$REPO_DIR" ]; then
    echo "Cloning repository..."
    sudo mkdir -p $REPO_DIR
    sudo git clone https://github.com/your-username/Arduino_Store.git $REPO_DIR
    sudo chown -R $USER:$USER $REPO_DIR
fi

cd $REPO_DIR

# Step 4: Run deployment
echo -e "${GREEN}Running deployment script...${NC}"
sudo bash gcp-deploy.sh

echo -e "${GREEN}✓ Startup complete!${NC}"
