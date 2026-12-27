# BambooTrace on an existing Azure VM

Terraform runs an OpenSSH command on the existing Linux VM. It deploys the
latest pushed origin/main in the VM checkout. It does not create Azure resources,
upload local edits, install Terraform on the VM, or store application secrets in state.

## Before the first apply

1. Back up the current database and uploads. Keep the same VM checkout directory
   and Compose project name so Docker reuses postgres-data and backend-uploads.
   If existing data lives in Azure Flexible Server, **stop here** until you have
   migrated and verified it. This stack targets PostgreSQL 16 in Docker.
   It rejects a managed DATABASE_URL and does not copy existing managed data.
2. Use an Ubuntu VM with Docker Compose v2 supporting up --wait, Git, Python 3,
   flock, curl and Nginx. The SSH user needs Docker access and a clean main
   checkout at ~/Bamboo_Trace with noninteractive pull access to origin.
   For a new VM, scripts/azure_vm_setup.sh installs Docker and Nginx.
   Log in again after joining the Docker group.
3. Keep existing TLS and reverse proxy settings. For a dedicated VM behind a
   TLS terminator, install nginx.azure.conf once as the active Nginx site
   instead of the default site. Run sudo nginx -t before reloading Nginx.
   The host should route / to 127.0.0.1:8080 and /api/ to 127.0.0.1:8000
   with /api stripped. Keep both ports private. Alternatively route everything
   to 8080, where the frontend Nginx also handles /api/.
4. Configure the VM checkout's private .env (mode 600) through your normal
   secret management process. The old managed-server example is unsuitable.
   Set POSTGRES_PASSWORD to the actual database password and use its URL-encoded
   form in DATABASE_URL. Use the existing password for an initialized volume.
   Set JWT_SECRET_KEY to a strong random value of at least 32 characters.
   Azure Compose overrides the legacy ALLOWED_ORIGINS with PUBLIC_ORIGIN,
   defaulting to https://bambootrace.indiasouthcentral.cloudapp.azure.com.
   Use exactly one HTTPS origin without a path and leave ALLOWED_ORIGIN_REGEX
   empty. The following shows the format only.

~~~dotenv
DATABASE_URL=postgresql+psycopg2://bambootrace_user:<encoded-password>@db:5432/bambootrace
POSTGRES_PASSWORD=<raw-password>
JWT_SECRET_KEY=<existing-secret>
PUBLIC_ORIGIN=https://app.example.com
ALLOWED_ORIGIN_REGEX=
~~~

## Deploy from your workstation

Push the reviewed changes to main first. Verify the VM's SSH host fingerprint
independently and configure key authentication in OpenSSH. Replace bamboo-vm
with the verified SSH alias or user@host. Terraform 1.4+ is required.

~~~sh
terraform -chdir=terraform init
terraform -chdir=terraform plan -var="ssh_target=bamboo-vm"
terraform -chdir=terraform apply -var="ssh_target=bamboo-vm"
~~~

For a different checkout under the user's home, also pass -var="repo_dir=apps/Bamboo_Trace".
For a non-default identity use -var="ssh_key_path=~/.ssh/BambooTrace_key.pem".

### Low-memory VM

Before applying, build the exact pushed revision locally from a clean frontend
checkout and stage the release under the SSH user's private home. The following
commands use Bash and an SSH alias. The server checks the archive checksum
and selects it by commit ID. Without this archive it builds Flutter on the VM.

~~~sh
rev=$(git rev-parse HEAD)
(cd frontend && flutter build web --release --dart-define=API_BASE_URL=/api)
stage=$(mktemp -d)
tar -czf "$stage/$rev.tar.gz" -C frontend/build web
(cd "$stage" && sha256sum "$rev.tar.gz" > "$rev.tar.gz.sha256")
ssh bamboo-vm 'mkdir -p -m 700 ~/bambootrace-releases'
scp "$stage/$rev.tar.gz" "$stage/$rev.tar.gz.sha256" bamboo-vm:bambootrace-releases/
~~~

A plan does not contact the VM. Every apply acquires a remote lock, fast-forwards
main, builds the application images and checks database access before replacing
the containers. Empty databases receive the existing application tables.
Partial schemas fail deployment. Existing tables are never migrated automatically.
PostgreSQL uses the locally cached postgres:16 image if present. Review and pull
database image updates separately. Expect brief downtime during replacement.
Destroying Terraform state does not remove the running stack or its volumes.

## Verification and recovery

Use https://bambootrace.indiasouthcentral.cloudapp.azure.com/ on the current VM.
The TLS certificate covers the hostname only. An HTTPS request to the numeric
IP can fail certificate verification before Nginx can redirect it.
Check https://your-domain/api/ready for an OK status and test login, catalog,
and image upload. The readiness probe checks read access to the users table.
The /api/health route only checks API liveness. Web builds resolve /api against
the browser origin. Both web images give the Flutter loader and main script
content-based filenames so browsers cannot reuse a previous API target.
Run `sh frontend/test/version_web_test.sh` to check this behavior.

On the VM, use docker compose -f docker-compose.azure.yml ps and inspect service
logs privately if an apply fails. There is no automatic rollback. Revert the
faulty release on main and apply again, or run bash scripts/deploy.sh in a
reviewed known-good checkout using the same project and compatible database.
Never remove volumes during a redeploy.
