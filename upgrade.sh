docker compose down
tar -czf "hermes-backup-$(date +%Y%m%d-%H%M%S).tgz" data/hermes workspace .env
chmod 600 hermes-backup-*.tgz
docker compose pull ollama model-init
docker compose build --pull --no-cache hermes
docker compose up -d --force-recreate
