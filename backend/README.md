# 后端来源与许可

本目录不含私有订阅、不含自写后端源码。`Dockerfile` 固定继承 [Aethersailor/SubConverter-Extended v1.11.14](https://github.com/Aethersailor/SubConverter-Extended/releases/tag/v1.11.14) 官方 Docker 镜像；后端遵循其 GPL-3.0 许可证，获取源码、原始许可和构建方式请访问 [上游仓库](https://github.com/Aethersailor/SubConverter-Extended)。

`pref.example.toml` 来自上游对应标签的示例配置，只把 `managed_config_prefix` 改成占位域名；`pref.toml` 由部署脚本本地生成，**不要提交**。后端持久数据在仓库之外的 `data/backend/`，也**不要提交**。
