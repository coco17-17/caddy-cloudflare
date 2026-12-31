# 第三方组件与许可范围

本仓库根目录的 MIT License 适用于本项目自行编写的构建脚本、工作流、文档和示例。镜像中的第三方程序、依赖、基础系统和构建工具各自保留原许可及署名。本项目通过 xcaddy 将 Cloudflare DNS 模块编译进 Caddy，并用生成的二进制文件替换官方 Alpine 镜像中的 Caddy。构建脚本未直接修改这些上游项目的源码。

## 已核对的主要组件

| 组件 | 核对版本 | 许可证 | 用途 |
| --- | --- | --- | --- |
| [Caddy](https://github.com/caddyserver/caddy/blob/v2.11.9/LICENSE) | v2.11.9 | Apache-2.0 | Web 服务器 |
| [Cloudflare DNS](https://github.com/caddy-dns/cloudflare/blob/v0.2.4/LICENSE) | v0.2.4 | Apache-2.0 | Caddy DNS 模块 |
| [libdns/cloudflare](https://github.com/libdns/cloudflare/blob/v0.2.2/LICENSE) | v0.2.2 | MIT | Cloudflare DNS 接口 |
| [libdns](https://github.com/libdns/libdns/blob/v1.1.1/LICENSE) | v1.1.1 | MIT | DNS 接口定义 |
| [Caddy Docker](https://github.com/caddyserver/caddy-docker/blob/d322e6686bbce5622d98a04c84fadd43b5eb8c58/LICENSE) | 2.11 系列构建源码 | Apache-2.0 | 官方镜像构建文件 |
| [xcaddy](https://github.com/caddyserver/xcaddy/blob/v0.4.7/LICENSE) | v0.4.7 | Apache-2.0 | 构建工具 |

## 查看实际发行版

以上版本是本次核对的基线。自动升级后请以对应构建的模块清单和许可原文为准。构建期间从二进制读取 Go 模块版本，收集各模块根目录的许可及声明文件。镜像内的 `/usr/share/licenses/caddy-cloudflare/` 包含以下内容。

- `LICENSE` 和 `THIRD_PARTY.md` 说明本项目的许可与范围。
- `Go-LICENSE` 为 Go 工具链随附的许可原文。
- `modules.txt` 列出链接到 Caddy 的 Go 模块及版本，`modules/` 按路径和版本保留找到的许可与声明。
- 若存在 `review.txt`，其中列出未在模块根目录找到上述文件的依赖，需逐项核对原始仓库。

该清单只覆盖检测到的 Go 模块。模块内部的子目录、嵌入资源、基础镜像和 Alpine 软件包可能另有许可及分发要求。再分发前请核对实际使用的组件、版权声明、NOTICE 和相应源码提供义务。可用 `apk info -v` 核对基础系统软件包的版本。
