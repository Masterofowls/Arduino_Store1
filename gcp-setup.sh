#!/bin/bash

# Google Cloud VPS Setup Script
# Creates GCP project, compute instance, and firewall rules

set -e

# Color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

print_info() { echo -e "${BLUE}[i]${NC} $1"; }
print_success() { echo -e "${GREEN}[✓]${NC} $1"; }
print_error() { echo -e "${RED}[✗]${NC} $1"; }
print_warn() { echo -e "${YELLOW}[!]${NC} $1"; }

# Configuration
PROJECT_ID="${1:-arduino-store-$(date +%s)}"
PROJECT_NAME="${2:-Arduino Store}"
ZONE="${3:-us-central1-a}"
INSTANCE_NAME="${4:-arduino-store}"
MACHINE_TYPE="${5:-e2-medium}"
REGION="${ZONE%-*}"
BOOT_DISK_SIZE="50GB"
IMAGE_FAMILY="ubuntu-2204-lts"

print_info "Google Cloud VPS Setup"
print_info "====================="
echo ""
echo "Configuration:"
echo "  Project ID: $PROJECT_ID"
echo "  Project Name: $PROJECT_NAME"
echo "  Zone: $ZONE"
echo "  Instance: $INSTANCE_NAME"
echo "  Machine Type: $MACHINE_TYPE"
echo ""

# Check if gcloud is installed
if ! command -v gcloud &> /dev/null; then
    print_error "gcloud CLI is not installed"
    echo "Install from: https://cloud.google.com/sdk/docs/install"
    exit 1
fi

print_success "gcloud CLI found"

# Step 1: Create GCP Project
print_info "Creating Google Cloud Project..."
if gcloud projects describe $PROJECT_ID &>/dev/null; then
    print_warn "Project $PROJECT_ID already exists"
else
    gcloud projects create $PROJECT_ID --name="$PROJECT_NAME" --quiet || {
        print_error "Failed to create project"
        exit 1
    }
    print_success "Project created"
fi

# Set as default project
gcloud config set project $PROJECT_ID --quiet
print_success "Project set as default"

# Step 2: Enable required APIs
print_info "Enabling required Google Cloud APIs..."
gcloud services enable compute.googleapis.com --quiet
gcloud services enable cloudresourcemanager.googleapis.com --quiet
print_success "APIs enabled"

# Step 3: Create firewall rules
print_info "Creating firewall rules..."

# Allow HTTP
if gcloud compute firewall-rules describe allow-http &>/dev/null 2>&1; then
    print_warn "Firewall rule 'allow-http' already exists"
else
    gcloud compute firewall-rules create allow-http \
        --allow=tcp:80 \
        --source-ranges=0.0.0.0/0 \
        --target-tags=http-server \
        --quiet
    print_success "HTTP firewall rule created"
fi

# Allow HTTPS
if gcloud compute firewall-rules describe allow-https &>/dev/null 2>&1; then
    print_warn "Firewall rule 'allow-https' already exists"
else
    gcloud compute firewall-rules create allow-https \
        --allow=tcp:443 \
        --source-ranges=0.0.0.0/0 \
        --target-tags=https-server \
        --quiet
    print_success "HTTPS firewall rule created"
fi

# Allow SSH
if gcloud compute firewall-rules describe allow-ssh &>/dev/null 2>&1; then
    print_warn "Firewall rule 'allow-ssh' already exists"
else
    gcloud compute firewall-rules create allow-ssh \
        --allow=tcp:22 \
        --source-ranges=0.0.0.0/0 \
        --target-tags=ssh-server \
        --quiet
    print_success "SSH firewall rule created"
fi

# Step 4: Create Compute Engine Instance
print_info "Creating Compute Engine instance..."
if gcloud compute instances describe $INSTANCE_NAME --zone=$ZONE &>/dev/null 2>&1; then
    print_warn "Instance '$INSTANCE_NAME' already exists"
    read -p "Do you want to use the existing instance? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_error "Please delete the existing instance first"
        exit 1
    fi
else
    gcloud compute instances create $INSTANCE_NAME \
        --zone=$ZONE \
        --machine-type=$MACHINE_TYPE \
        --boot-disk-size=$BOOT_DISK_SIZE \
        --boot-disk-type=pd-standard \
        --image-family=$IMAGE_FAMILY \
        --image-project=ubuntu-os-cloud \
        --tags=http-server,https-server,ssh-server \
        --scopes=https://www.googleapis.com/auth/cloud-platform \
        --enable-display-device=false \
        --quiet
    print_success "Compute Engine instance created"
fi

# Step 5: Get instance external IP
print_info "Retrieving instance information..."
EXTERNAL_IP=$(gcloud compute instances describe $INSTANCE_NAME \
    --zone=$ZONE \
    --format='value(networkInterfaces[0].accessConfigs[0].natIP)')

INTERNAL_IP=$(gcloud compute instances describe $INSTANCE_NAME \
    --zone=$ZONE \
    --format='value(networkInterfaces[0].networkIP)')

print_success "Instance created successfully!"
echo ""
echo "Instance Information:"
echo "  External IP: $EXTERNAL_IP"
echo "  Internal IP: $INTERNAL_IP"
echo "  Zone: $ZONE"
echo ""
echo "Next Steps:"
echo "1. Point your domain to: $EXTERNAL_IP"
echo "2. Wait for DNS propagation (5-15 minutes)"
echo "3. SSH into instance:"
echo "   gcloud compute ssh $INSTANCE_NAME --zone=$ZONE"
echo "4. Clone your repository and run deploy.sh"
echo ""
echo "Alternative SSH command:"
echo "   ssh -i ~/.ssh/google_compute_engine ubuntu@$EXTERNAL_IP"
echo ""

# Save connection info
cat > gcp-instance-info.txt << EOF
Project ID: $PROJECT_ID
Instance Name: $INSTANCE_NAME
Zone: $ZONE
External IP: $EXTERNAL_IP
Internal IP: $INTERNAL_IP
SSH Command: gcloud compute ssh $INSTANCE_NAME --zone=$ZONE
EOF

print_success "Instance info saved to gcp-instance-info.txt"
