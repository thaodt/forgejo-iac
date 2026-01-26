#!/bin/bash
set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  Forgejo Self-Hosted Git Server Setup  ${NC}"
echo -e "${GREEN}========================================${NC}"
echo

# Check if running as root
if [ "$EUID" -eq 0 ]; then
    echo -e "${YELLOW}Warning: Running as root. Consider using a non-root user with docker group.${NC}"
fi

# Check for Docker
if ! command -v docker &> /dev/null; then
    echo -e "${YELLOW}Docker not found. Installing Docker...${NC}"
    curl -fsSL https://get.docker.com | sh

    # Add current user to docker group if not root
    if [ "$EUID" -ne 0 ]; then
        sudo usermod -aG docker $USER
        echo -e "${YELLOW}Added $USER to docker group. You may need to log out and back in.${NC}"
    fi
fi

# Check Docker Compose
if ! docker compose version &> /dev/null; then
    echo -e "${RED}Error: Docker Compose V2 not found. Please install Docker Compose.${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Docker and Docker Compose found${NC}"

# Check for .env file
if [ ! -f .env ]; then
    if [ -f .env.example ]; then
        echo -e "${YELLOW}No .env file found. Creating from .env.example...${NC}"
        cp .env.example .env

        # Generate a random secret key
        SECRET_KEY=$(openssl rand -hex 32)
        sed -i "s/CHANGE_ME_GENERATE_WITH_openssl_rand_hex_32/$SECRET_KEY/" .env

        # Generate a random database password
        DB_PASSWORD=$(openssl rand -hex 16)
        sed -i "s/CHANGE_ME_TO_A_SECURE_PASSWORD/$DB_PASSWORD/" .env

        echo -e "${YELLOW}Generated random secrets in .env${NC}"
        echo -e "${RED}IMPORTANT: Edit .env to set your domain and email!${NC}"
        echo
        echo "  nano .env"
        echo
        echo "Then run this script again."
        exit 0
    else
        echo -e "${RED}Error: No .env.example file found!${NC}"
        exit 1
    fi
fi

# Load and validate .env
source .env

if [ -z "$DOMAIN" ] || [ "$DOMAIN" = "git.prairiewolf.dev" ]; then
    echo -e "${YELLOW}Please edit .env and set your DOMAIN${NC}"
    read -p "Enter your domain (e.g., git.prairiewolf.dev): " DOMAIN
    sed -i "s/^DOMAIN=.*/DOMAIN=$DOMAIN/" .env
fi

if [ -z "$ACME_EMAIL" ] || [ "$ACME_EMAIL" = "your-email@example.com" ]; then
    echo -e "${YELLOW}Please set your email for Let's Encrypt certificates${NC}"
    read -p "Enter your email: " ACME_EMAIL
    sed -i "s/^ACME_EMAIL=.*/ACME_EMAIL=$ACME_EMAIL/" .env
fi

# Update traefik.yml with email
sed -i "s/\${ACME_EMAIL}/$ACME_EMAIL/" traefik/traefik.yml

echo -e "${GREEN}✓ Configuration validated${NC}"

# Create acme.json for SSL certificates
if [ ! -f traefik/acme.json ]; then
    touch traefik/acme.json
    chmod 600 traefik/acme.json
    echo -e "${GREEN}✓ Created acme.json for SSL certificates${NC}"
fi

# Create Docker networks
echo "Creating Docker networks..."
docker network create proxy 2>/dev/null || true
docker network create forgejo-internal 2>/dev/null || true
echo -e "${GREEN}✓ Docker networks created${NC}"

# Check if port 22 is in use by system SSH
if netstat -tuln 2>/dev/null | grep -q ":22 " || ss -tuln 2>/dev/null | grep -q ":22 "; then
    echo -e "${YELLOW}Warning: Port 22 is in use (probably by SSH).${NC}"
    echo "Options:"
    echo "  1. Change SSH_PORT in .env to a different port (e.g., 2222)"
    echo "  2. Move system SSH to a different port (recommended for security)"
    echo
    read -p "Change git SSH to port 2222? (y/n): " change_port
    if [ "$change_port" = "y" ]; then
        sed -i "s/^SSH_PORT=.*/SSH_PORT=2222/" .env
        echo -e "${GREEN}Changed SSH_PORT to 2222${NC}"
    fi
fi

# Start services
echo
echo "Starting services..."
docker compose up -d

echo
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  Setup Complete!                       ${NC}"
echo -e "${GREEN}========================================${NC}"
echo
echo "Next steps:"
echo
echo "1. Make sure DNS is configured:"
echo "   Add an A record: git.${DOMAIN} -> YOUR_SERVER_IP"
echo
echo "2. Wait for SSL certificate (may take a few minutes)"
echo "   Check status: docker compose logs traefik"
echo
echo "3. Access Forgejo at: https://${DOMAIN}"
echo "   Complete the web-based setup wizard"
echo
echo "4. For SSH git operations:"
source .env
if [ "${SSH_PORT:-22}" != "22" ]; then
    echo "   Add to your local ~/.ssh/config:"
    echo "   Host ${DOMAIN}"
    echo "       Port ${SSH_PORT}"
fi
echo
echo "Useful commands:"
echo "  docker compose logs -f        # View all logs"
echo "  docker compose logs forgejo   # View Forgejo logs"
echo "  docker compose down           # Stop all services"
echo "  docker compose up -d          # Start all services"
