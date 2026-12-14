# 部署说明（OtterHub 对接版）

本仓库基于 [EverythingSuckz/TG-FileStreamBot](https://github.com/EverythingSuckz/TG-FileStreamBot)（AGPL-3.0），新增：

- `STREAM_SECRET`：开启 HMAC 签名链接 `/stream/<消息ID>?exp=<unix秒>&sig=<hex>`，其中 `sig = HMAC-SHA256(STREAM_SECRET, "<消息ID>:<exp>")`，供 OtterHub 调用；原有 `?hash=` 链接不受影响。
- 镜像以 `/data` 为工作目录和持久化目录。
- 推送到 main 分支后，GitHub Actions 自动构建 `ghcr.io/<用户名>/fsb:latest`（amd64 + arm64）。

## 部署（任何 Docker 环境）

```bash
mkdir fsb && cd fsb
curl -O https://raw.githubusercontent.com/<用户名>/fsb/main/docker-compose.yaml
curl -o fsb.env https://raw.githubusercontent.com/<用户名>/fsb/main/fsb.sample.env
# 编辑 fsb.env 填好必填项
# 如果仓库或镜像是私有的，需要先登录：
# echo <有 read:packages 权限的 PAT> | docker login ghcr.io -u <用户名> --password-stdin
docker compose up -d
docker compose logs -f
```

要迁移到其他环境，复制 `fsb.env` 和 `data/` 目录即可。

## 对接 OtterHub

在 OtterHub（Cloudflare）中添加环境变量：

- `FSB_URL`：FSB 的公网地址，例如 `https://xxx.instabox.sh`（末尾不带 `/`）
- `FSB_SECRET`：与上面的 `STREAM_SECRET` 相同

之后，发到频道（`TG_CHAT_ID`）里大于 20MB 的文件会自动登记，在 OtterHub 中播放或下载时由 FSB 以流式方式提供。

## 迁移到其他 VPS

镜像公开，支持 amd64 和 arm64，任何装了 Docker（含 compose 插件）的机器都能直接拉取。迁移的关键是把 `fsb.env` 和 `data/` 一起搬走，再把 OtterHub 的 `FSB_URL` 改成新地址。

1. **安装 Docker**：使用 Docker 官方的一键安装脚本，或系统自带的 docker.io 加 compose 插件。
2. **获取配置**
   ```bash
   mkdir -p /opt/fsb && cd /opt/fsb
   curl -O https://raw.githubusercontent.com/yunzhongying2003/fsb/main/docker-compose.yaml
   ```
3. **搬运旧配置**：从旧机器的部署目录（当前为 InstaBox 上的 `/data/fsb`）复制 `fsb.env` 和 `data/` 到 `/opt/fsb`。`fsb.env` 中含 api_hash、bot token 和 STREAM_SECRET，请用 scp 等私密方式传输，不要经过公开渠道。
4. **修正权限**：容器以 uid 65532 运行。
   ```bash
   chown -R 65532:65532 /opt/fsb/data
   ```
5. **修改地址**：把 `fsb.env` 中的 `HOST` 改成新的 HTTPS 公网地址，例如自己域名下的 `fsb` 子域名。
6. **配置 HTTPS**：以 Caddy 反向代理为例，Caddyfile 中加一段即可（Caddy 会自动申请证书）：
   ```
   <子域名> {
       reverse_proxy localhost:8080
   }
   ```
7. **先停旧实例，再启新实例**：同一个 bot 在两处同时运行会互相抢消息。
   ```bash
   # 旧机器
   cd /data/fsb && docker compose down
   # 新机器
   cd /opt/fsb && docker compose up -d && docker compose logs -f
   ```
8. **更新 OtterHub**：在 Cloudflare Pages 的 `drive` 项目中，把 `FSB_URL` 改为新地址（末尾不带 `/`），然后重新部署。`STREAM_SECRET` 原样搬过来时，`FSB_SECRET` 无需改动。
9. **验证**：在 OtterHub 中打开一个大于 20MB 的视频，确认能播放、能拖动。

### 日常维护

- 更新镜像：`docker compose pull && docker compose up -d`
- 查看日志：`docker compose logs -f --tail=100`
- 播放流量全部计入 FSB 所在机器的出站流量，按流量计费的 VPS 要留意账单。
- 机器离 Telegram 数据中心越近，取文件越快（欧洲、新加坡、美国东部都可以）。
- 免费的 InstaBox 机器闲置 30 分钟后会自动暂停，首次访问需要唤醒（OtterHub 会自动重试约 40 秒）；常驻 VPS 没有这个问题。
