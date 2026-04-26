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
- **Forgejo**: Git server (Gitea fork), default image tag `${FORGEJO_VERSION:-15.0}`
- **PostgreSQL**: Database

## Backup

Run the backup script:

```bash
./scripts/backup.sh
```

## Upgrade Forgejo

This repo defaults to Forgejo `15.0`, the current LTS line as of April 2026. The upstream `15.0` container tag tracks the latest `15.0.Y` patch release.

Before upgrading a real instance, make a backup:

```bash
./scripts/backup.sh
```

Then update `.env` if needed:

```bash
FORGEJO_VERSION=15.0
```

Apply the upgrade:

```bash
docker compose pull forgejo
docker compose up -d forgejo
docker compose logs -f forgejo
```

If you want a smaller jump first, set `FORGEJO_VERSION=11.0` instead. Forgejo 11.x is the previous LTS line and is supported until 2026-07-16, but new deployments should prefer `15.0`.

## Performance Tuning

The Forgejo service enables two low-risk optimizations by default:

- `FORGEJO__cache__ADAPTER=twoqueue`: uses a bounded LRU-style cache so frequently used objects stay hot without allowing unbounded memory growth.
- `FORGEJO__server__ENABLE_GZIP=true`: compresses runtime-generated HTTP responses.

After applying changes, restart Forgejo and refresh the target page a few times before comparing footer timings:

```bash
docker compose up -d forgejo
docker compose logs -f forgejo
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
./scripts/backup.sh
docker compose pull forgejo
docker compose up -d forgejo
```
