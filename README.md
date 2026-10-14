# Hermes + Ollama + .NET 10 development

CLI-first Docker Engine / Compose stack for a Fedora 44 NVIDIA host.
Hermes and Ollama use `latest`; SDK uses the newest available `10.0` image.
.NET SDK, Node/npm, Python/uv, gh, tree, htop and build/debug tools live in Hermes.

## Host prerequisites

Use Docker Engine with the Compose v2 plugin, a working NVIDIA driver and
NVIDIA Container Toolkit. This file targets Docker, not rootless Podman Compose.
Check `nvidia-smi` on the host. If the toolkit is not configured for Docker:
```sh
sudo nvidia-ctk runtime configure --runtime=docker
sudo systemctl restart docker
```
Toolkit installation: [official guide](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html).

## First start

Run from the extracted directory as your normal user:
```sh
cp .env.example .env
sed -i "s/^HERMES_UID=.*/HERMES_UID=$(id -u)/;s/^HERMES_GID=.*/HERMES_GID=$(id -g)/" .env
mkdir -p data/hermes/home data/ollama workspace
cp -n config.yaml data/hermes/config.yaml
chmod 700 data/hermes data/hermes/home
chmod 600 .env

# Edit .env if desired; GH_TOKEN is optional.

docker compose config --quiet
docker compose build --pull hermes
docker compose up -d

# model-init downloads weights; inspect progress:

docker compose logs -f model-init
```
`model-init` must finish successfully before Hermes starts. Ctrl+C exits log follow.
Default model: `qwen3:4b-instruct`, served as `hermes-local` with 65,536 context.
This is a conservative starting choice, not a guarantee of fit or tool reliability.
One loaded model, one parallel request, flash attention and q8_0 KV cache are set.
If you change context, update BOTH `.env` and `model.context_length` in the active config.

## Chat, shell and verification

```sh
docker compose exec hermes hermes
docker compose exec --user hermes hermes bash
docker compose exec --user hermes hermes verify-hermes-env
docker compose exec ollama ollama ps
docker compose exec ollama nvidia-smi
```
Also ask Hermes: `Use the terminal tool to run verify-hermes-env and report failures.`
That checks the agent terminal path, not just an unrelated Docker shell.
In Hermes: `dotnet new console -o /workspace/Hello && dotnet run --project /workspace/Hello`.
For web apps bind to `0.0.0.0:8080`; only host loopback port 8080 is published.

## Environment and persistence

Compose `env_file: .env` injects variables into the process; `environment:` wins.
`terminal.backend: local` runs commands in THIS container with the installed SDK.
`terminal.env_passthrough` explicitly forwards the listed development variables.
Hermes intentionally filters provider/internal secrets; no blanket bypass is used.
To add a dev variable, add it to `.env` and the active passthrough list, then recreate.
Never print tokens. GH_TOKEN is intentionally available to agent-run GitHub commands.
Without GH_TOKEN, use `docker compose exec --user hermes hermes gh auth login`.
`./data/hermes` -> `/opt/data`: config, sessions, skills, memory, logs, auth and home.
Tool HOME is `/opt/data/home`; gh/git/SSH/npm/.NET/NuGet user state persists there.
`./workspace` -> `/workspace`: source code; `./data/ollama`: model storage.
The active config is `data/hermes/config.yaml`; root `config.yaml` is only a seed.
For custom host paths in `.env`, create them and seed their Hermes config yourself.

## Status, logs, stop

```sh
docker compose ps -a
docker compose logs --tail=100 hermes ollama model-init
docker compose logs -f ollama
find data/hermes/logs -type f

# CLI output appears in your exec terminal; Hermes files are under the path above.

docker compose stop
docker compose start
docker compose down
```

## Upgrade / apply .env changes

Exit all interactive Hermes sessions first; do not run `hermes update` in the image.
```sh
docker compose down
tar -czf "hermes-backup-$(date +%Y%m%d-%H%M%S).tgz" data/hermes workspace .env
chmod 600 hermes-backup-*.tgz
docker compose pull ollama model-init
docker compose build --pull --no-cache hermes
docker compose up -d --force-recreate
docker compose exec --user hermes hermes verify-hermes-env
```
Recreating model-init pulls the selected model again and refreshes the context alias.
Backups contain credentials. Protect them. `down` does not delete bind-mounted data.

## Security and limits

`label=disable` disables SELinux label confinement for these containers only.
Host SELinux stays enforcing; no privileged mode, Docker socket, or seccomp bypass.
Only workspace/state are writable host mounts. The agent can modify/delete them.
No dashboard, gateway or Ollama API is published. Hermes idles until you start chat.
`asound.conf` is headless/null audio, not real speaker or microphone integration.
12 GB VRAM does not imply a 12 GB model fits: context and runtime buffers also count.
Check `ollama ps` after inference for GPU/CPU placement; reduce context if needed.
Files were statically checked; no Docker build or NVIDIA runtime test was possible here.

## References

[Hermes Docker](https://hermes-agent.nousresearch.com/docs/user-guide/docker) |
[Hermes config](https://hermes-agent.nousresearch.com/docs/user-guide/configuration) |
[Ollama Docker](https://docs.ollama.com/docker) |
[Ollama memory settings](https://docs.ollama.com/faq) |
[Model](https://ollama.com/library/qwen3:4b-instruct) |
[SDK images](https://mcr.microsoft.com/en-us/artifact/mar/dotnet/sdk/tags).
