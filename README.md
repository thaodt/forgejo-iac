# Self-Hosted Git Server (Forgejo)

Minimal setup Infrastructure as Code for deploying Forgejo with Traefik and PostgreSQL on a Hetzner server.

## Prerequisites

- A Hetzner dedicated server with Ubuntu/Debian
- A domain name (configured for git.mydomain.com)
- SSH access to the server

## Quick Start

1. Clone this repo to the server:

   ```bash
   git clone <this-repo> ~/self-hosted-git
   cd ~/self-hosted-git
   ```

2. Copy and edit the environment file:

   ```bash
   cp .env.example .env
   nano .env  # Edit with the values
   ```

3. Run the setup script:

   ```bash
   chmod +x setup.sh
   ./setup.sh
   ```

4. Access Forgejo at `https://git.mydomain.com`

## DNS Setup

Add an A record pointing to the server IP:

```text
Type: A
Name: git
Value: the_SERVER_IP
TTL: 3600
```

## Directory Structure

```bash
.
├── docker-compose.yml    # Main compose file
├── .env.example          # Environment template
├── setup.sh              # Initial setup script
├── traefik/
│   ├── traefik.yml       # Traefik static config
│   └── acme.json         # SSL certificates (auto-generated)
└── forgejo/
    └── (data stored here)
```

## Services

- **Traefik**: Reverse proxy with automatic HTTPS (Let's Encrypt)
- **Forgejo**: Git server (Gitea fork)
- **PostgreSQL**: Database

## Backup

Run the backup script:

```bash
./scripts/backup.sh
```

## Useful Commands

```bash
# View logs
docker compose logs -f forgejo

# Restart services
docker compose restart

# Stop everything
docker compose down

# Update Forgejo
docker compose pull forgejo
docker compose up -d forgejo
```
