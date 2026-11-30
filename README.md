# 订阅转换套件（前端 + SubConverter-Extended）

本项目把自定义的 [sub-web-modify](https://github.com/youshandefeiyang/sub-web-modify) Vue 前端与 [SubConverter-Extended](https://github.com/Aethersailor/SubConverter-Extended) 后端放进一套 Docker Compose。前端保留格式选项与规则列表；后端**仅继承上游 v1.11.12 镜像**，不修改其源码。前端沿用 MIT 许可，后端遵循上游 GPL-3.0。

> ⚠️ **域名必改**：仓库里的 `frontend.example.com`、`backend.example.com`、`short.example.com`、`upload.example.com` 是演示占位符，**不是你的真实域名**。在 `.env.deploy` 设置 `FRONTEND_DOMAIN`、`BACKEND_DOMAIN`。前端构建时写入后端网址，改域名后须重新构建镜像。
>
> ⚠️ **不要上传私有数据**：数据库、订阅链接、代理节点、密钥、证书、生产 `.env` 和生产 `pref.toml` 不属于仓库。预置前端 CI 镜像只使用演示域名，**真正部署须运行下方本机构建脚本**。

## 新手部署（已有 Docker + Compose 与两个域名）

1. 在 DNS 把你的**前端域名**和**后端域名**解析到服务器。给两个域名配置 HTTPS 反向代理（1Panel / Nginx / Caddy 均可）：
   - 前端 → `http://127.0.0.1:8080`
   - 后端 → `http://127.0.0.1:25500`
2. 在服务器运行：
   ```bash
   git clone https://github.com/fizzyob/sub-converter-stack.git
   cd sub-converter-stack
   cp .env.deploy.example .env.deploy
   nano .env.deploy
   ```
   **必改** `FRONTEND_DOMAIN`、`BACKEND_DOMAIN` 为真实且不同的域名（只填主机名，不加 `https://`）。公开仓库可以直接克隆；不要把令牌贴在命令或仓库里。
3. **首次安装**：
   ```bash
   bash scripts/deploy.sh
   ```
   脚本按域名生成 `backend/pref.toml`，构建两张本机镜像，启动前后端。**已有配置不会覆盖**。后端数据位于 `data/backend/db`，统计位于 `data/backend/stats`，不会提交 Git。
4. 配好 HTTPS 后验证：
   ```bash
   docker compose --env-file .env.deploy ps
   curl -f https://你的后端域名/healthz
   curl -I https://你的前端域名/
   ```
   打开前端输入无敏感信息的测试节点，选 Clash 或 Sing-Box，点击**生成订阅链接**，确认链接开头是你的后端域名。真实订阅生成的网址可能含 Token，**不要公开分享**。

> 此套件不包含 DNS、HTTPS 证书、短链或配置上传服务。端口默认只绑定 `127.0.0.1`，请用 1Panel/Nginx/Caddy 配 HTTPS。`short.example.com` 与 `upload.example.com` 功能默认不可用；未单独部署对应服务时不要点击这些按钮。

## 已有部署迁移与升级

- **不要直接把现有生产的 `/root/db` 挂载到本套件**：它可能与其他服务共用；先确认容器绑定、备份和迁移方案。新安装使用独立的 `./data/backend/db`。
- 修改域名后重新运行 `bash scripts/deploy.sh`，重新构建前端（Vue 静态文件无法仅靠容器环境变量热修改）。
- 升级后端：先备份 `data/backend/` 与 `backend/pref.toml`，再把 `backend/Dockerfile` 的 `FROM` 和工作流镜像标签更新到核对过的上游正式版，然后运行脚本。不要自动追逐 `latest`。
- 回滚：保留升级前镜像、数据和配置快照，恢复匹配版本后 `docker compose --env-file .env.deploy up -d --no-build`。数据结构可能不向下兼容。

## GHCR 镜像

`.github/workflows/docker-image.yml` 构建两张 GHCR 镜像，使用 GitHub Actions 自带的 `GITHUB_TOKEN` 发布，无需保存个人令牌。**前端 CI 镜像使用占位后端域名，只供验证可重复构建；必须用 `scripts/deploy.sh` 按自己的域名在部署机重新构建，不能直接用 CI 默认前端镜像上线。** 仓库和 GHCR 包是分别设置的：公开仓库不保证镜像也公开。若要允许匿名拉取镜像，还需在两个 GitHub Packages 的 Package settings 分别设置 Public，并验证匿名拉取。

前端来源：`youshandefeiyang/sub-web-modify`（MIT），仅做个人定制、域名参数化与容器化；后端来源：`Aethersailor/SubConverter-Extended`（GPL-3.0），本仓库仅在 `backend/Dockerfile` 继承其镜像，后端应用源码不在本仓库。外部规则与输入订阅可能访问第三方 URL，只使用你信任的来源。
