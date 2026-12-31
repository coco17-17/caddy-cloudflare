# Caddy Cloudflare

[![Publish](https://github.com/coco17-17/caddy-cloudflare/actions/workflows/publish.yml/badge.svg)](https://github.com/coco17-17/caddy-cloudflare/actions/workflows/publish.yml)
[镜像](https://github.com/users/coco17-17/packages/container/package/caddy-cloudflare) · [发布记录](https://github.com/coco17-17/caddy-cloudflare/releases) · [构建日志](https://github.com/coco17-17/caddy-cloudflare/actions/workflows/publish.yml)

基于 [Caddy 官方 Alpine 镜像](https://hub.docker.com/_/caddy) 构建，加入 [Cloudflare DNS 模块](https://github.com/caddy-dns/cloudflare)，用于通过 DNS-01 自动申请和续期 HTTPS 证书。支持 Linux AMD64 和 ARM64。此镜像由社区维护。

## 拉取与验证

```sh
docker pull ghcr.io/coco17-17/caddy-cloudflare:latest
docker run --rm ghcr.io/coco17-17/caddy-cloudflare:latest caddy version
docker run --rm ghcr.io/coco17-17/caddy-cloudflare:latest caddy list-modules --versions | grep dns.providers.cloudflare
```

已有 Caddy 用户可保留现有端口、数据卷、密钥注入方式和站点配置。删除 Compose 服务中的 `build` 段，将镜像改为以下地址。

```yaml
image: ghcr.io/coco17-17/caddy-cloudflare:latest
```

替换包含额外插件的镜像前，请核对现有配置所需的模块。本项目仅额外安装 Cloudflare DNS 模块。

### 国内网络拉取

国内网络访问 `ghcr.io` 较慢或连接失败时，可通过第三方镜像加速服务 `ghcr.1ms.run` 拉取并验证镜像。

```sh
docker pull ghcr.1ms.run/coco17-17/caddy-cloudflare:latest
docker run --rm ghcr.1ms.run/coco17-17/caddy-cloudflare:latest caddy list-modules --versions | grep dns.providers.cloudflare
```

使用 Docker Compose 时，将 [compose.yaml](compose.yaml) 中的 `services.caddy.image` 改为以下值，其他配置保持不变。

```yaml
image: ghcr.1ms.run/coco17-17/caddy-cloudflare:latest
```

## 首次部署

仓库中的 [compose.yaml](compose.yaml) 使用 8443/TCP，适合无法开放 80 和 443 的环境。

1. 复制示例配置并把 `demo.example.com` 改成自己的域名。客户端需要能把域名解析到服务器。
2. 在 [Cloudflare](https://dash.cloudflare.com/profile/api-tokens) 创建只限目标区域的 API Token，授予 Zone Read 和 DNS Edit 权限。
3. 在部署主机的 Bash 中执行以下命令。Token 仅在运行时读取，勿放入公开仓库、镜像、构建参数或工作流日志。

```bash
cp -n Caddyfile.example Caddyfile
# 编辑 Caddyfile，替换示例域名
umask 077
read -rsp 'Cloudflare API Token: ' token
echo
printf '%s' "$token" > cf_api_token.txt
unset token
chmod 600 cf_api_token.txt
docker compose config --quiet
docker compose up -d
docker compose logs -f caddy
```

更新时运行 `docker compose pull caddy && docker compose up -d caddy`。保留 `/data` 持久卷以复用证书。镜像发布不会自动重启已部署的容器。

## 选择镜像标签

| 标签示例 | 含义 |
| --- | --- |
| `latest`、`2` | 当前通过构建验证的 Caddy 2 镜像 |
| `2.11`、`2.11.9` | 同一 Caddy 版本线的镜像，插件或基础镜像更新后可能变化 |
| 每次 Release 中的唯一标签 | 包含 Caddy 和插件版本、构建输入摘要及运行编号 |
| `@sha256:…` | 锁定具体构建内容，可从对应的 Release 复制完整拉取命令 |

## 自动发布与维护

- 北京时间每天 06:17（UTC 22:17）检查两个 Go 模块的最新稳定版和 Docker Hub 上对应的官方镜像。GitHub 的实际调度时间可能稍晚。
- Caddy、插件、官方基础镜像摘要或构建文件变化时触发构建。仅改文档不会重建。手动进入 Actions → Publish Caddy Cloudflare → Run workflow，选择 main 可强制重建。
- Buildx 使用原生 Go 工具链交叉编译，在目标平台运行 Caddy 检查版本和插件。先上传唯一标签并核对双架构清单，再更新滚动标签和创建 GitHub Release。
- 构建使用 GitHub 提供的临时令牌，要求工作流有 `contents: write` 和 `packages: write`。构建不需要 Cloudflare 账号。首次发布后请确认 GHCR 软件包可见性。
- 如果新版 Caddy 对应的官方 Alpine 镜像尚未上线，检查会失败，下一次定时运行会重试。若上游插件有不兼容变更，可在 [release.sh](release.sh) 的版本检查处固定已验证的版本。
- 公开仓库长期无活动时，GitHub 可能在 60 天后停用定时任务。可在 Actions 中重新启用。参见 [GitHub 定时任务说明](https://docs.github.com/en/actions/reference/workflows-and-actions/events-that-trigger-workflows#schedule)。
- GitHub Actions 依赖按提交固定，Dependabot 每月检查更新。合并更新前请审查改动。

## 本地构建

```sh
docker build --pull -t caddy-cloudflare:local .
docker run --rm caddy-cloudflare:local caddy list-modules --versions | grep dns.providers.cloudflare
```

本地默认使用官方 Caddy 2 和 Dockerfile 中的插件版本。自动发布会单独解析并锁定两者。若自行维护副本，请更新示例和徽标中的仓库地址。工作流默认跳过 GitHub Fork，镜像名取当前仓库的全小写名称。

## 许可证

Copyright (c) 2026 coco17-17

本项目原创的构建脚本、工作流、示例和文档采用 [MIT License](LICENSE)。Caddy 和 Cloudflare DNS 插件沿用 Apache-2.0，其他依赖各自保留原许可证。详见[第三方组件说明](THIRD_PARTY.md)。

查看镜像中随附的模块版本和许可文件可运行以下命令。

```sh
docker run --rm ghcr.io/coco17-17/caddy-cloudflare:latest sh -c 'cd /usr/share/licenses/caddy-cloudflare && ls && cat modules.txt'
```
