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
