

# tsugu-bangdream-bot 


*✨ BanG Dream！少女乐团派对 多功能 BOT ✨*



[![npm](https://img.shields.io/npm/v/koishi-plugin-tsugu-bangdream-bot?style=flat-square)](https://www.npmjs.com/package/koishi-plugin-tsugu-bangdream-bot) [![npm](https://img.shields.io/npm/l/koishi-plugin-tsugu-bangdream-bot?style=flat-square)](https://www.npmjs.com/package/koishi-plugin-tsugu-bangdream-bot) [![npm](https://img.shields.io/npm/dt/koishi-plugin-tsugu-bangdream-bot?style=flat-square)](https://www.npmjs.com/package/koishi-plugin-tsugu-bangdream-bot)

*此 Backend 为群 邦烤休闲小屋☆山吹町 Bot 所运行的版本。*



## 🚪 注意

> 本项目 config 文件夹（昵称相关）已移动到仓库 https://github.com/Kudryavka03/tsugu-bangdream-nickname 进行单独更新，以后当本仓库有代码变动时才会同步新的昵称（config）。

> 本项目合并了部分来自 https://github.com/yyf-0404/tsugu-bangdream-bot (Saaya) 的优化或特性。

> 本项目参考了部分来自 https://github.com/StarFreedomX/tsugu-bangdream-bot/tree/starfx-main (闪耀香澄汁) 的功能。

> 本项目预测线2的实现直接来源于 https://github.com/byydzh/MYCX_1000 (邦多利国服千线预测姬)。

> 本项目做了非常多关于可能可以缩短网络IO等待上的优化，旨在为了更快的出图速度。在部分情况下可能会因为Bestdori API接口限流导致无法出图，同时因为较为激进的缓存策略，对硬盘空间有一定需求，且可能会导致部分数据需要在第二次查询才会同步最新。

> 本项目针对群内Bot实际应用中出现的一些痛点进行了改进。如歌曲昵称的补全，平时水群看到都会补。

## 🚪 TO DO

暂时没有

## 🚪 IN PROGRESS

暂时没有


## 🏠 后端部署

> 不再需要Extra后端

> 如果您对本项目满意，别忘了点一个KiraKira DokiDoki的星标哦~

> 需要 `nodejs` 18+ 环境以及 `npm` 等包管理工具

  [![nodejs官网](https://img.shields.io/badge/nodejs官网-18.16.0+-green?style=flat-square)](https://nodejs.org/zh-cn/download/)

```bash
cd tsugu-bangdream-bot-backend
npm install -g ts-node
npm install -g pm2
npm install 
# 此时安装时间可能较长，并且需要可以完善编译 canvas 的环境
# 编译并启动后端
# 对于Windows环境，请使用NodeJS 16 + Python 3.10 执行npm install后再升级到NodeJS 18+ + Python 3.13
npx tsc && npx tsc-alias
```
根目录下建议先执行complier.bat再执行run_windows_complied.bat

teamBuilder中的Lib，如果不依靠TSM解释器，需要自行移入dist目录中。

> 对于预测线2，请安装Python 3.13+版本，然后进入MYCX_1000目录运行predictMain.bat脚本
## 📖 文章

> 相关文章: https://www.bilibili.com/read/cv24464090 


## 📖 性能监测 / Debug

```bash
npm run cpu
```




## 🐧 QQ 官方机器人
> 点击链接了解机器人详情 [🔗Tsugu](https://qun.qq.com/qunpro/robot/qunshare?robot_uin=3889000770&robot_appid=102076262&biz_type=0)


## 📚 后端 API 文档

> 详细文档请查看 [🔗文档](https://github.com/Yamamoto-2/tsugu-bangdream-bot/blob/master/docs/api.md)

`/searchCharacter` 的 `text` 支持角色 ID、关键词或生日，生日可写作 `10.27`、`1027`、`721`、`7.21`、`7月21日`、`7月21`。纯数字优先查询实际存在的角色 ID，不存在时再查生日；同日多名角色显示列表，只有一名时显示详情。

省略 `text` 或传入空白时，先查询可选参数 `mainServer` 对应时区今天生日的角色，没有匹配则查询日本时间的今天；均无匹配时返回查询用法，并显示距离主服务器今天最近的生日角色，前后相同距离优先未来。未传 `mainServer` 时使用 `displayedServerList` 的首项，再缺省则使用全局默认主服务器。生日结果包含日服作为展示兜底。

`查角色 +`、`查角色 ++`、`查角色 +1` 均查询今天之后下一个生日日期组，减号写法同理查询上一个；`+N`、`-N` 按生日日期组前后移动，同日多人一起显示，跨年循环。`+0`、`-0` 查询今天生日，今天无生日则显示最近生日。2 月 29 日按真实闰年生日计数。

`查卡 10.27` 查询 10 月 27 日生日角色的生日限定卡牌。查卡的生日日期必须包含点，纯数字仍查询卡牌 ID，空参仍查询当前活动卡牌。查角色和查卡的点分日期均支持可选补零，例如 `03.07`、`3.7`、`3.07`、`03.7`。

### 国服活动结榜图

`结榜图 [玩家ID] 排名 PT [自定义签名]` 在群内登记最近一期已收官的国服活动成绩。省略玩家 ID 时使用绑定的国服主 ID。登记期为结榜后 72 小时，重复登记可加 `--force` 覆盖，历史补录可加 `--event 活动ID --force`。`结榜图 [玩家ID] --remove` 移除记录，可加 `--event 活动ID` 指定往期。

`查结榜图` 默认查看本群最近一期，可加 `--event 活动ID` 查询往期，或加 `--group 群号` 查询指定群。同一条指令可以同时指定群和活动，跨平台群号使用 `平台:原群组 ID`。

首次查到玩家资料时，昵称、头像及特训状态、等级、称号、签名和 ID 公开状态会写入该群该期的成绩 JSON。后续出图使用这份快照，仅在资料标为公开时显示玩家 ID。快照缺少 ID 公开状态时，查询会尝试补齐。`结榜图 [玩家ID] --refresh --event 活动ID` 可从国服上游更新该期已登记玩家的资料。

后端将群记录保存在 `data/event-settlements/`，可通过 `EVENT_SETTLEMENT_DATA_DIR` 指定持久化目录。公开部署时，在后端设置 `EVENT_SETTLEMENT_TOKEN`，并在 Koishi 的 `eventSettlementToken` 配置中填入相同的值。自定义群标题使用 Koishi 的 `eventSettlementGroupTitles`，以 `平台:原群组 ID` 为键，填入要显示的完整标题。未配置时显示「群名称（群号）」。

## 📦 数据支持

| 项目 | 传送门 |
| --- | --- |
| 数据支持 | [🔗bestdori](https://bestdori.com/) |
| 车牌数据 | [🔗bandoristation](https://bandoristation.com) |


## Windows / Linux x86-64 部署（跨平台 fork）

本 fork 使用原 C++ 计算库（Windows `libcalc.dll` / Linux `libcalc.so`）及 Node-API 桥接层，保留 SIMD 计算，移除旧 ffi-napi/ref-napi 依赖。需要 x86-64 CPU，至少支持 SSSE3、SSE4.1 和 POPCNT（例如 Intel Xeon E5-2620 v2）。现代 CPU 自动使用 AVX2/BMI1/FMA/POPCNT 优化库，旧 CPU 自动加载 `libcalc_legacy.dll` / `libcalc_legacy.so`；可设置 `TEAM_BUILDER_BACKEND=sse41` 强制兼容模式进行调试。ARM64 暂不支持。Node.js 22 LTS、Python 3（node-gyp）、CMake、C++ 编译器必需。Windows 安装 Visual Studio 2022 C++ Build Tools；Linux 安装 GCC/G++、make、CMake、Python 3 及 fontconfig。

```bash
git clone --recurse-submodules https://github.com/prettycation/tsugu-bangdream-bot-backend.git
cd tsugu-bangdream-bot-backend
npm ci
npm run build
npm run test:native
```

复制 `.env.example` 到 `.env`，填写 MongoDB URI（组队计算需要 MongoDB），设置端口和功能开关，然后运行 `npm run start2`。Windows 使用 PowerShell 的 `Copy-Item .env.example .env`；Linux 使用 `cp .env.example .env`。无需手动复制 DLL/SO，构建脚本自动将本机产物及 .cjs 文件复制到 dist。调试仍可使用 `npm start`（先运行 `npm run build:native`）。不应把 Windows 的 DLL 与 Linux 的 SO 混用。原算法的候选队伍数量上限为 65536，超过时明确报错。

### Docker（Linux x86-64，包括 Windows Docker Desktop 的 Linux 容器）

```bash
git submodule update --init --recursive
docker compose up -d --build
docker compose logs -f backend
```

默认 API 地址为 http://127.0.0.1:3000，MongoDB 不发布端口；缓存、结榜图和数据库分别使用持久卷。若使用外部 MongoDB，可单独构建 `docker build -t tsugu-backend .` 并在平台配置 `MONGODB_URI`、端口 3000 和持久卷。不要直接公开未鉴权的计算或数据库接口；跨主机访问请配置受保护的反向代理或私有网络，并设置 EVENT_SETTLEMENT_TOKEN。Docker 默认不启动 Python 预测线 2 定时更新，仅提供仓库中的已有预测文件；需要实时预测时，请另外使用 Python 环境运行 MYCX_1000 中的预测脚本，确保工作目录及输出文件与后端一致。

### CI / 上游同步

GitHub Actions 在 Windows / Linux x64 自动构建并测试动态库和 Node-API 桥接，上传对应平台的 native artifact，另外在 Linux 构建并测试 Docker 镜像。成功后发布 `ghcr.io/prettycation/tsugu-bangdream-bot-backend:latest` 和提交 SHA 标签。Linux 产物依赖构建环境的 glibc/libstdc++，较旧发行版请在本机编译。测试用合成数据与暴力枚举对照，覆盖自动选择和强制 SSE4.1 模式；Linux CI 使用 QEMU Ivy Bridge CPU 验证旧 CPU 原生库。测试不替代真实游戏数据与 MongoDB 的端到端测试。

Sync upstream 工作流每天尝试从 Kudryavka03 的 main 合并；只有 Windows、Linux 和 Docker 检查均成功且 main 未被其他提交更新时才推送，不强制覆盖历史，不向上游发 PR。冲突或失败时查看 Actions 日志手动处理。若 GitHub fork 默认禁用了 Actions，先在 Actions 页面启用工作流；GHCR 包可按需要手动调整可见性。

### 渲染线程与健康检查

`skia-canvas` 3.0.8 在多个 Node Worker 加载时不能安全使用 `SKIA_CANVAS_THREADS`。应用在首次加载原生依赖之前清空该变量（包括旧 `.env` 或容器环境的配置），使用 Rayon 默认线程池。请勿在部署配置中设置该变量。Docker 镜像提供 `/healthz` HTTP 存活探针，返回 `{"status":"ok"}`；它不表示 MongoDB 或外部游戏 API 已就绪。CI 与镜像发布流程均验证主线程和多个 Worker 的 PNG 渲染，并使用临时 MongoDB 容器启动完整后端，检查健康状态及用户和车站接口；不依赖生产数据库凭据，也不替代真实游戏数据测试。
