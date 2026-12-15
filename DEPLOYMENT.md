# Tsugu Docker 部署

本部署使用两个容器：Node.js Backend 负责 Bestdori 数据、MongoDB、HTTP API 和绘图；Rust Team Server 负责组队计算。两个容器通过 Compose 私有网络通信，Rust 的 3100 端口不发布到宿主机。

## 前置条件

- Docker Engine 与 Docker Compose v2
- MongoDB Atlas 或其他可从 VPS 访问的 MongoDB
- VPS 公网出口 IP 已加入 MongoDB Atlas Network Access
- Git 与 Git LFS（仅在从源码克隆时需要）

## 配置

从仓库根目录开始：

    git submodule update --init --recursive
    cp .env.example .env
    nvim .env

在 .env 中至少配置：

- MONGODB_URI：MongoDB Atlas 连接字符串，密码中的特殊字符须 URL 编码
- MONGODB_DATABASE_NAME：生产数据库名称
- TEAM_SERVER_TOKEN：Rust 与 Node 两个容器共享的随机令牌

生成令牌：

    openssl rand -hex 32

将输出填入 .env 的 TEAM_SERVER_TOKEN。不要把令牌提交到 Git。TEAM_SERVER_TOKEN 是两个内部容器之间的令牌；TEAM_BUILDER_TOKEN 是 Koishi 调用组队 API 的另一把可选令牌，两者不要混用。

可按需要调整 ARTICLE、USE_BANDORISTATION、TEAM_SERVER_CONCURRENCY、BACKEND_HOST_PORT 和 LEGACY_HOST_PORT。

## 启动

使用 GHCR 已发布镜像：

    docker compose pull
    docker compose up -d
    docker compose ps

从源码构建：

    docker compose up -d --build

查看日志：

    docker compose logs -f backend team-server

## 网络与端口

- Backend 主 API：宿主机默认 127.0.0.1:3000
- Legacy API：宿主机默认 127.0.0.1:3001
- Rust Team Server：只在 Compose 网络内的 team-server:3100 提供服务，不发布到宿主机
- 反向代理应指向 http://127.0.0.1:3000
- 同一 Compose 网络中的 Koishi 可使用 http://backend:3001（Legacy API）或 http://backend:3000

默认只绑定宿主机回环地址，适合由 1Panel、Caddy 或 Nginx 反向代理。若确实需要直接从外部访问，可在 .env 中设置 BACKEND_HOST_BIND=0.0.0.0；不要公开 Rust 的 3100 端口。

## 更新与持久化

更新镜像：

    docker compose pull
    docker compose up -d

Compose 使用命名卷保存 cache、event-settlements 和 logs。MongoDB 数据由外部 MongoDB 服务管理。执行 docker compose down 不会删除命名卷；不要使用 docker compose down -v，除非明确要删除这些持久化数据。

镜像由 GitHub Actions 构建并发布到同一个 GHCR 包：

- latest：Node.js Backend
- team-server-latest：Rust Team Server
- SHA 标签：对应提交的 Backend 镜像
- team-server-SHA 标签：对应提交的 Rust 镜像

每次上游同步先把部署层提交 rebase 到最新上游，再运行 Windows、Linux、Docker 和端到端 smoke tests。只有验证通过后才更新 main；同步工作流直接调用 GHCR 发布。遇到冲突时同步工作流停止，不会自动选择 ours 或 theirs。
