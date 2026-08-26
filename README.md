# custom-kanboard-docker

This is a custom docker-compose setup for [kanboard](https://kanboard.org/) with postgresql, caddy and database backups.

It is based on the file https://github.com/kanboard/kanboard/blob/v1.2.53/docker-compose.postgres.yml with adjustments.

## Usage

Clone the repo.

```
cd /opt
git clone https://github.com/bretton/custom-kanboard-docker.git
cd custom-kanboard-docker
```

Copy `sample.env` to `.env` and edit accordingly.

Set `DOMAIN_NAME` to the public hostname for Kanboard. The hostname must resolve to the Docker host, and inbound TCP ports 80 and 443 must be available so Caddy can obtain and renew its public certificate. UDP port 443 is also exposed for HTTP/3.

Run `docker compose up -d` to start.

Caddy terminates public HTTPS and proxies to Kanboard over HTTPS on the private Docker network. Certificate verification is disabled only for that internal connection because Kanboard generates a self-signed certificate.

## Database backups

The `db_backup` service creates one PostgreSQL custom-format backup per UTC day in `data/dbbackups`. Backups are written atomically and the service retains no more than seven backup files or seven days of history.

## Restoring a database

To restore a backup into a new environment, copy exactly one PostgreSQL backup into `data/importdb` before starting the stack. Custom-format `.dump` and `.backup` files are supported, including the `.dump` files created by this stack. Plain `.sql` files are also supported.

During startup, `db_restore` waits for PostgreSQL, imports the file, and renames it with an `.imported` suffix after a successful restore. Kanboard and the backup service start only after this check succeeds. If more than one supported import file is present, startup stops rather than choosing one automatically.

## First login

The default user is `admin` with password `admin`. You must change this password as soon as you login.