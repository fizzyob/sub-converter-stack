# 订阅转换前后端｜小白部署

这个项目就是两样东西组合起来，并没有重新发明后端：

- **前端**：基于 [肥羊的 sub-web-modify](https://github.com/youshandefeiyang/sub-web-modify) 改了默认后端、部分格式选项，并在规则下拉框加入 [Fizz 的 DNS-Prevent-Leakage 规则](https://github.com/fizzyob/DNS-Prevent-Leakage/blob/main/Fizzown_online.ini)。**不需要另外部署肥羊的后端或 sub-web-api**；短链、配置上传等功能则需另外的服务，未部署时不要使用。
- **后端**：直接使用 [SubConverter-Extended](https://github.com/Aethersailor/SubConverter-Extended) 固定版本 `v1.11.12`。`backend/Dockerfile` 只是继承官方镜像，并非本项目重写的后端。

> **必填：你的自定义域名**。先按下文命令将项目里的 `.env.deploy.example` 复制为 **项目根目录的 `.env.deploy`**，然后用 `nano .env.deploy` 修改其中的 `FRONTEND_DOMAIN=frontend.example.com` 和 `BACKEND_DOMAIN=backend.example.com`，分别填入自己的前端、后端域名（只填域名，不加 `https://`）。**只改本机 `.env.deploy`，不必修改源码或 Dockerfile**；部署脚本会读取它并在构建时写入前端。仓库不含现有站点的真实域名、数据库、订阅或密钥。不要把这些数据提交到 GitHub。

## 最省事的部署方式（Docker + 1Panel）

**准备**：一台安装了 Docker Engine、Docker Compose 插件和 1Panel 的服务器，以及两个解析到该服务器的域名。已用 Nginx/Caddy 的话也可以照后面的本地端口配置反向代理。

1. 在服务器执行：

   ```bash
   git clone https://github.com/fizzyob/sub-converter-stack.git
   cd sub-converter-stack
   cp .env.deploy.example .env.deploy
   nano .env.deploy
   ```

   只需先把 `FRONTEND_DOMAIN=frontend.example.com`、`BACKEND_DOMAIN=backend.example.com` 改成自己的两个域名（**不要写 `https://`**）。其余选项可以不动。注意现有端口若已被占用，改 `.env.deploy` 里的 `FRONTEND_PORT` / `BACKEND_PORT`。

2. 启动：

   ```bash
   bash scripts/deploy.sh
   ```

   脚本自动构建前端、准备上游后端及其示例配置，然后用 Compose 启动。默认绑定本机 `127.0.0.1:8080`（前端）和 `127.0.0.1:25500`（后端），不会把明文端口直接开放到公网。

3. 在 **1Panel → 网站 → 创建网站 → 反向代理** 分别建立两个网站，并为两者申请/启用 HTTPS 证书：

   - 你的**前端域名** → `http://127.0.0.1:8080`
   - 你的**后端域名** → `http://127.0.0.1:25500`

   不使用 1Panel 时，在 Nginx/Caddy 设置同样的两个反向代理与 HTTPS 即可。**别把前端代理到后端，也别把后端代理到前端。**

4. 浏览器打开你的前端域名：默认后端选“我的自建后端”（应显示你的后端域名），规则下拉框有“Fizz 自用规则（DNS-Prevent-Leakage）”。用不涉及隐私的测试节点生成链接；链接应指向你的后端域名。也可在服务器检查：

   ```bash
   docker compose --env-file .env.deploy ps
   curl -f https://你的后端域名/healthz
   ```

> **与现有生产站点分开**：此教程是新部署，不会迁移或覆盖已有前后端。新数据保存在 `data/backend/db`、`data/backend/stats`；本机 `backend/pref.toml` 和 `.env.deploy` 不提交 Git。不要将现有 `/root/db` 直接挂到此项目，先备份并确认其用途。真实订阅链接可能包含 Token，别发到公开 Issue 或日志。

## 镜像与更新（用到时再看）

- GitHub Actions 构建的前端 GHCR 镜像内只写入**示例后端域名**，所以部署时使用 `bash scripts/deploy.sh` 按你自己的域名**本机重新构建**；不要直接拿 CI 镜像上线。GHCR 包的公开权限和仓库权限是分开的，当前不依赖从 GHCR 拉取这两张镜像。
- 规则文件引用公开仓库 `fizzyob/DNS-Prevent-Leakage` 的 `main` 分支；该仓库规则变化后，转换结果可能变化。选中该规则会让后端请求此公开地址。
- 域名改变后修改 `.env.deploy` 并重新运行脚本，前端需要重新构建。升级后端前备份 `data/backend/` 和 `backend/pref.toml`，核对上游正式版后修改 `backend/Dockerfile` 的固定版本；不要无备份直接升级。

**来源与许可**：前端来源 `youshandefeiyang/sub-web-modify`（MIT，许可证见 `LICENSE`）；后端应用来源 `Aethersailor/SubConverter-Extended`（GPL-3.0，源码和许可见上游仓库）。本仓库保留原项目署名，不声称独立原创后端。
