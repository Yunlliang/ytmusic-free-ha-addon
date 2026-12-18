# YouTube Music Free — Home Assistant Add-on

> **来源与署名 / Attribution**
>
> 音乐源由 **[sproft](https://github.com/sproft)** 开发，原始项目：[sproft/ytmusic-free-provider](https://github.com/sproft/ytmusic-free-provider)，采用 **MIT License**。
>
> 本仓库由 Yunlliang 独立维护，只提供 Home Assistant 加载项安装器与容器重建后的恢复、可选更新功能。**不是 GitHub Fork，不是原作者的官方发布，也不声称拥有音乐源代码。** 插件代码在运行时直接从原作者仓库下载。

## 功能支持（原作者音乐源）

下表整理自上游音乐源的功能说明。**未授权**指不连接 YouTube Music 账户；**已授权**指在 Music Assistant 音乐源配置中完成支持的账户授权。这些能力由 [sproft/ytmusic-free-provider](https://github.com/sproft/ytmusic-free-provider) 提供，并非本加载项独立开发；具体可用性以实际安装的上游版本及 YouTube 服务状态为准。

| 特征 | 未经授权 | 已授权 |
| --- | :---: | :---: |
| 搜索（歌曲、专辑、艺术家、播放列表、播客） | ✅ | ✅ |
| 添加方式：粘贴 YouTube / YTM 链接 | ✅ | ✅ |
| `@start-end` 剪辑带有时间戳的视频 | ✅ | ✅ |
| 音频流 | ✅ | ✅ |
| 艺人热门歌曲/专辑 | ✅ | ✅ |
| 相似歌曲（歌曲电台） | ✅ | ✅ |
| 专辑/播放列表曲目 | ✅ | ✅ |
| 资料库同步（歌曲、专辑、播放列表） | ❌ | ✅ |
| 资料库艺术家（订阅与点赞） | ❌ | ✅ |
| 个性化推荐 | ❌ | ✅ |
| 资料库编辑（添加/删除） | ❌ | ✅ |
| 多个账户并排显示 | ✅ | ✅ |
| 播客：搜索、浏览节目、播放剧集 | ✅ | ✅ |
| 播客库同步（已订阅节目） | ❌ | ✅ |

## 安装

1. 在 Home Assistant **设置 → 加载项商店 → ⋮ → 仓库** 添加 `https://github.com/Yunlliang/ytmusic-free-ha-addon`。
2. 安装 **YouTube Music Free Provider**。
3. 在加载项信息页关闭 **保护模式**，启动并查看日志。
4. 在 Music Assistant **设置 → 音乐源** 添加 **YouTube Music (Free)**。

## 使用方法（免登录与 Cookie 授权）

- **免登录**：在 Music Assistant 添加 **YouTube Music (Free)** 音乐源，不填写 Cookie 即可尝试公开搜索和播放。
- **授权同步**：在电脑浏览器登录 [YouTube Music](https://music.youtube.com)，按 `F12` → **Network → Fetch/XHR**，刷新页面，点击已完成的 `account_menu` 或 `browse` 请求，在 **Headers → Request Headers** 找到 `cookie`，复制完整值（不包含 `Cookie:`）。
- 在 Music Assistant 音乐源配置中选择 **Authentication: Browser cookie**，粘贴到 **Cookie header**；普通账户 **Brand account ID** 留空，**Account index** 保持 `0`，然后保存。
- 在 **同步/导入选项** 中勾选要同步的资料库项目，之后检查歌曲、播放列表、推荐和播客。保存后不一定有成功弹窗。
- **安全**：Cookie 是敏感登录凭证，切勿分享到聊天、截图或 GitHub。

**[查看完整中文使用教程（含截图操作位置、配置说明与故障排查）](ytmusic_free/DOCS.md)**

## 跟随上游更新

- 默认 `auto_update: true`：加载项启动时以及每 **24 小时** 检查原作者 `main` 分支的提交 SHA；只有发生变化才下载新代码、重新安装并重启 Music Assistant；网络异常时自动回退到缓存版本或固定版本（当前 `c790dd5`，2026-12-07）。
- 手动关闭 `auto_update: false` 后：使用本加载项固定的上游版本（当前 `c790dd5`，2026-12-07）；Music Assistant 容器重建后自动恢复缓存版本。
- 检查更新的单位是 **上游 Git 提交**，不保证每次提交都是稳定发行版；若更新失败，可关闭自动更新并从备份恢复。
- **自动更新可能打断播放，且上游变化可能导致兼容性问题。** 建议先保持关闭，确认运行稳定后再启用。
- 自动更新只针对上游音乐源代码；加载项本身仍需通过 Home Assistant 更新。

## 切歌加速

默认开启 `fast_skip`：在原作者代码上应用本仓库的补丁（播放地址缓存、提前解析后两首、跳过 HLS 清单）。补丁不兼容时自动回退到原版。详见[中文说明](ytmusic_free/DOCS.md)。

## 安全与独立性

需要 Docker API 与关闭保护模式，具有较高宿主机权限。请确认信任本仓库及上游代码后再启用。

LXServer（Subsonic）是另一独立音乐源，本加载项不会修改 LXServer 设置。

详细操作：[中文说明](ytmusic_free/DOCS.md)。
