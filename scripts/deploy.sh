#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ ! -f .env.deploy ]]; then cp .env.deploy.example .env.deploy; chmod 600 .env.deploy; fi
set -a
# shellcheck disable=SC1091
source .env.deploy
set +a
if [[ "$FRONTEND_DOMAIN" == *example.com* || "$BACKEND_DOMAIN" == *example.com* || "$FRONTEND_DOMAIN" == "$BACKEND_DOMAIN" ]]; then
  printf '请先修改 .env.deploy 中的 FRONTEND_DOMAIN / BACKEND_DOMAIN 为真实且不同的域名。\n' >&2
  exit 1
fi
if ! command -v docker >/dev/null; then echo '请先安装 Docker Engine 和 Docker Compose 插件。' >&2; exit 1; fi
if [[ ! -f backend/pref.toml ]]; then
  sed "s#managed_config_prefix = \"https://backend.example.com\"#managed_config_prefix = \"https://${BACKEND_DOMAIN}\"#" backend/pref.example.toml > backend/pref.toml
  chmod 600 backend/pref.toml
fi
printf '前端域名：%s；后端域名：%s\n' "$FRONTEND_DOMAIN" "$BACKEND_DOMAIN"
export VUE_APP_SUBCONVERTER_DEFAULT_BACKEND="https://${BACKEND_DOMAIN}"
export VUE_APP_MYURLS_DEFAULT_BACKEND="https://${SHORT_DOMAIN:-short.example.com}"
export VUE_APP_CONFIG_UPLOAD_BACKEND="https://${UPLOAD_DOMAIN:-upload.example.com}"
# 前端将公开后端域名编译进静态文件；切换域名后须重新构建。
docker compose --env-file .env.deploy build frontend
# 后端镜像直接继承固定上游正式版，不包含私有数据。
docker compose --env-file .env.deploy build backend
docker compose --env-file .env.deploy up -d --no-build
printf '本机检查：前端 http://127.0.0.1:%s/  后端 http://127.0.0.1:%s/healthz\n' "${FRONTEND_PORT:-8080}" "${BACKEND_PORT:-25500}"
