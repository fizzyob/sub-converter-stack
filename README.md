# 订阅转换前后端｜按实际部署顺序操作

这个项目是 [肥羊 sub-web-modify](https://github.com/youshandefeiyang/sub-web-modify) 定制前端 + [SubConverter-Extended](https://github.com/Aethersailor/SubConverter-Extended) 官方后端。**无需部署肥羊的后端。**前端已加入 [Fizz 的 DNS-Prevent-Leakage 规则](https://github.com/fizzyob/DNS-Prevent-Leakage/blob/main/Fizzown_online.ini)。

**准备**：VPS 已装 Docker；如需自己的域名，先做好 DNS 解析，并可在 1Panel（或 Nginx/Caddy）配置 HTTPS 反向代理。下文先部署后端、反代出后端地址，再拉取前端源码、按需修改前端文件、构建并反代。

## 第一步：部署后端，获得后端地址

在 VPS 终端操作（后端直接拉取**公开的上游镜像**，不用登录 GitHub）：

```bash
git clone https://github.com/fizzyob/sub-converter-stack.git
cd sub-converter-stack
docker pull aethersailor/subconverter-extended:v1.11.13
mkdir -p data/backend/db data/backend/stats
cp backend/pref.example.toml backend/pref.toml
nano backend/pref.toml
```

在 `backend/pref.toml` 找到 `managed_config_prefix = "https://backend.example.com"`，把示例域名换成**你自己的后端域名**；保留 `https://` 和引号。nano 保存：`Ctrl+O`、回车、`Ctrl+X`。

```bash
docker run -d --name my-subbackend --restart unless-stopped \
  -p 127.0.0.1:25500:25500 \
  -v "$(pwd)/data/backend/db:/base/db" \
  -v "$(pwd)/data/backend/stats:/base/stats" \
  -v "$(pwd)/backend/pref.toml:/base/pref.toml:ro" \
  aethersailor/subconverter-extended:v1.11.13
curl -f http://127.0.0.1:25500/healthz
```

随后在 **1Panel → 网站 → 创建网站 → 反向代理** 中，将**你的后端域名**反代到 `http://127.0.0.1:25500`，启用 HTTPS。打开 `https://你的后端域名/healthz` 验证能访问。**记住这个完整的后端地址**，第二步要填入前端。

## 第二步：部署前端，修改需要的地址

前端源码已在第一步 `git clone` 时拉取。继续在 `sub-converter-stack` 目录操作：

```bash
nano src/views/Subconverter.vue
```

文件顶部 `<script>` 中有清晰的注释，找到：

```js
// 【后端地址】可改为自己在 1Panel 反代后的 HTTPS 地址；也可使用 Fizz 的公开后端。
const defaultBackend = process.env.VUE_APP_SUBCONVERTER_DEFAULT_BACKEND || 'https://subbackend.okok.pp.ua'
// 【短链地址】可改为自己的独立短链服务；短链不是转换后端自带的功能。
const shortUrlBase = process.env.VUE_APP_MYURLS_DEFAULT_BACKEND || 'https://s.skrskr.pp.ua'
```

- **后端**：推荐把 `https://subbackend.okok.pp.ua` 换成第一步得到的**自己的后端地址**；不改也可以使用 Fizz 的公开后端，但那样就**不会使用你刚部署的后端**。
- **短链**：若有自己的短链服务，将 `https://s.skrskr.pp.ua` 换成自己的短链服务**根地址**（不要附加 `/short`，前端会自动加）。也可保留 Fizz 的地址；它是**独立服务，非本项目的一部分，不保证长期可用或允许他人使用**。没有短链服务时不要点击“自建短链”。
- **个人规则（可选）**：在同一个文件中搜索 `DNS-Prevent-Leakage`，可把其下 `value:` 后的 URL 换成**你自己的公开原始规则文件 URL**（如 GitHub 的 `raw.githubusercontent.com/.../你的规则.ini`）。不改则沿用 Fizz 的公开规则。

编辑后按 `Ctrl+O`、回车、`Ctrl+X` 保存。然后在当前目录**构建并启动前端**（不要直接使用旧的预构建镜像，文件修改需要编译）：

```bash
docker build -t my-subfrontend:local .
docker run -d --name my-subfrontend --restart unless-stopped \
  -p 127.0.0.1:8080:80 my-subfrontend:local
curl -I http://127.0.0.1:8080/
```

在 1Panel 再创建**你的前端域名**的反向代理，目标为 `http://127.0.0.1:8080`，启用 HTTPS。打开前端页面，检查“我的自建后端”指向你想用的地址；用**不含隐私**的测试节点生成链接，确认返回的是后端转换结果。真实订阅链接可能含 Token，不要贴到公开 Issue。

> **修改后如何生效？** 重建镜像和前端容器：`docker build -t my-subfrontend:local .` → `docker stop my-subfrontend && docker rm my-subfrontend` → 重新执行上面的前端 `docker run`。只重启旧容器不会更新编译好的页面。若改了 Docker 构建参数，它们会优先于文件中的默认地址。

## 注意

- 默认仅监听 VPS 本机 `127.0.0.1`，两个域名分别反代两个端口。如端口被占用，改 `-p` 中间的宿主端口，反代目标也要同步改；**不要覆盖已有站点**。
- 数据保存在 `data/backend/db`、`data/backend/stats`，配置在 `backend/pref.toml`。升级前备份；不要提交到 GitHub，也不要直接把已有服务共用的 `/root/db` 挂进新容器。
- 本仓库的 GHCR 镜像尚不能匿名拉取；以上步骤用公开的**上游后端镜像**，前端由本机源码构建，无须登录 GitHub。仓库另外保留 Compose/脚本方式，不要和本教程在同一端口同时启动。
- 前端来源 `youshandefeiyang/sub-web-modify`（MIT，见 `LICENSE`），后端来源 `Aethersailor/SubConverter-Extended`（GPL-3.0，源码和许可见上游）；本仓库没有重写后端。
