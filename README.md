# 订阅转换：先后端，再前端

这套项目是 **[肥羊 sub-web-modify](https://github.com/youshandefeiyang/sub-web-modify) 的定制前端 + [SubConverter-Extended](https://github.com/Aethersailor/SubConverter-Extended) 的官方后端**。不需要另外安装肥羊的后端。前端已加入 [Fizz 的 DNS-Prevent-Leakage 规则](https://github.com/fizzyob/DNS-Prevent-Leakage/blob/main/Fizzown_online.ini)。

> **准备**：VPS 已装 Docker，拥有两个已解析到 VPS 的域名，且能在 1Panel（或 Nginx/Caddy）配置 HTTPS 反向代理。本文示例 `backend.example.com`、`frontend.example.com` 必须换成自己的域名。以下两步直接拉取**公开的上游后端镜像**；前端要填入自己的地址，所以在 VPS 本地构建，不依赖需要登录的 GHCR 镜像。

## 第一步：拉取并部署后端

在 VPS 终端运行：

```bash
git clone https://github.com/fizzyob/sub-converter-stack.git
cd sub-converter-stack
docker pull aethersailor/subconverter-extended:v1.11.12
mkdir -p data/backend/db data/backend/stats
cp backend/pref.example.toml backend/pref.toml
nano backend/pref.toml
```

在打开的 `backend/pref.toml` 中查找 **`managed_config_prefix = "https://backend.example.com"`**，将 `backend.example.com` 换成**你的后端域名**（保留 `https://` 和引号）。保存并退出 nano：`Ctrl+O`、回车、`Ctrl+X`。

然后启动（容器名、端口如已被占用，请先调整；**不要覆盖正在运行的旧容器**）：

```bash
docker run -d --name my-subbackend --restart unless-stopped \
  -p 127.0.0.1:25500:25500 \
  -v "$(pwd)/data/backend/db:/base/db" \
  -v "$(pwd)/data/backend/stats:/base/stats" \
  -v "$(pwd)/backend/pref.toml:/base/pref.toml:ro" \
  aethersailor/subconverter-extended:v1.11.12
curl -f http://127.0.0.1:25500/healthz
```

在 **1Panel → 网站 → 创建网站 → 反向代理** 建立后端站点：**你的后端域名** → `http://127.0.0.1:25500`，启用 HTTPS 证书。也可以用 Nginx/Caddy 做同样的反代。用 `curl -f https://你的后端域名/healthz` 检查；确认外网后端地址可访问，再开始前端。

## 第二步：改地址，构建并部署前端

继续在刚才的 `sub-converter-stack` 目录里操作。把下面命令中的 `https://backend.example.com` 改成**第一步刚反代好的后端地址**，然后运行：

```bash
docker build -t my-subfrontend:local \
  --build-arg VUE_APP_SUBCONVERTER_DEFAULT_BACKEND=https://backend.example.com \
  .
docker run -d --name my-subfrontend --restart unless-stopped \
  -p 127.0.0.1:8080:80 my-subfrontend:local
curl -I http://127.0.0.1:8080/
```

在 1Panel 再建立前端站点：**你的前端域名** → `http://127.0.0.1:8080`，启用 HTTPS 证书。浏览器访问你的前端网址，选择“我的自建后端”，用**不含隐私**的测试节点生成链接，确认链接指向你的后端地址。真实订阅链接可能含 Token，别贴到公开 Issue。

> **短链地址（可选）**：若已经有独立的短链服务，把上面的构建命令换成下面这段（把两个网址都改成自己的）；没部署短链就保持原命令，不要点击前端的自建短链按钮。配置上传功能同样需要另建服务，本项目未包含。
>
> ```bash
> docker build -t my-subfrontend:local \
>   --build-arg VUE_APP_SUBCONVERTER_DEFAULT_BACKEND=https://backend.example.com \
>   --build-arg VUE_APP_MYURLS_DEFAULT_BACKEND=https://short.example.com \
>   .
> ```
>
> **个人规则（可选）**：前端目前已有 Fizz 的规则。如果想换为自己的规则，先用 `nano src/views/Subconverter.vue` 打开文件，查找 `DNS-Prevent-Leakage`，把对应的 `value:` URL 换成你可公开访问的原始规则文件 URL（如 GitHub 的 `raw.githubusercontent.com/.../你的规则.ini`），再执行上面的 `docker build`。若前端容器已经启动，先 `docker stop my-subfrontend && docker rm my-subfrontend`，再执行第二步中的 `docker run` 启动新镜像。后端地址或短链地址改变时也照此操作；**只重启旧容器不会生效**。

## 数据和进阶用法

- 后端数据在本项目的 `data/backend/db` 和 `data/backend/stats`，配置在 `backend/pref.toml`。升级前备份它们；不要提交 Git。不要把已有生产站点共用的 `/root/db` 随意挂进新容器。
- 默认仅监听本机 `127.0.0.1`，域名的公网 HTTPS 要由反向代理提供。两个域名分别指向两个端口，别反代反了。如果 `25500` 或 `8080` 已占用，改 `-p` 的**中间宿主端口**，并同步修改反代目标。
- 仓库还保留 `compose.yaml` / `scripts/deploy.sh` 作为可选的整套部署方式；**本文主流程不用它们，也不依赖本仓库的 GHCR 镜像**。不要在同一台机器上同时运行两种方式而占用相同端口。
- 来源及许可：前端来自 `youshandefeiyang/sub-web-modify`（MIT，见 `LICENSE`）；后端镜像来自 `Aethersailor/SubConverter-Extended`（GPL-3.0，源码和许可见上游）。这里没有重写后端。
