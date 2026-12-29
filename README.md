# DSH Go Lite

基于 [ccch1mneyyy/dsh-go](https://github.com/ccch1mneyyy/dsh-go)（上游提交 `8d197d8a9`）的精简分支：只保留 Android 本机使用的核心功能，移除附加功能与非 Android 平台，并把语音/ONNX 与部分引擎大包裁掉以控制体积。

- 应用名：**DSH Go Lite**
- 包名：`com.zglinus.dshgo.lite`
- 当前版本：`2.3.3.2`
- 平台：Android arm64-v8a，minSdk 26，targetSdk 28
- License：AGPL-3.0（见 `LICENSE`）；`sdk/` 与 `examples/` 为 MIT
- 发布签名：使用 `DSH Go Lite` release 证书；构建时由仓库 Secrets（`ANDROID_KEYSTORE_*`）签发

## 项目信息

- 主账号（维护者）：[ZGLinus](https://github.com/ZGLinus)
- 辅助账号（自动化）：[zglinus-for-agent](https://github.com/zglinus-for-agent)
- 项目仓库：[zglinus-for-agent/dsh-go-lite](https://github.com/zglinus-for-agent/dsh-go-lite)
- 原项目：基于 [ccch1mneyyy/dsh-go](https://github.com/ccch1mneyyy/dsh-go)（上游提交 `8d197d8a9`，原作者 `ccch1mneyyy`）
- 测试用例：已拆到独立公开仓库 [dsh-go-lite-tests](https://github.com/zglinus-for-agent/dsh-go-lite-tests)，主仓库只保留 `app/test` 子模块指针（`git submodule update --init --recursive`）；其他测试套件在该仓库的 `other-tests` 分支

## 下载

安装包发布在本仓库的 Releases 页面：

- 最新版：[/releases/latest](https://github.com/zglinus-for-agent/dsh-go-lite/releases/latest)
- 资产：`dsh-go-lite-2.3.3.2-arm64.apk`（约 186 MB）与 `SHA256SUMS`
- SHA256：`c76a74243d6924e55437878490943538edc52cf1fc58878e10853162d1d435a7`

下载后允许「安装未知来源应用」即可侧载；无需 Google Play，也不需要先安装 DSH 引擎——APK 内置了 Ubuntu rootfs、Node、Python 与 DSH 引擎。

> 手机操控、无障碍、Shizuku 与虚拟屏属于系统级能力，首次使用需按 App 内指引授权；本仓库未提供真机自动化验证。

## 功能范围

### 保留

- LLM 聊天（会话、模型/供应商、权限审批）
- LLM 调用工具（工作区/文件/终端/后台任务/Skills/MCP）
- 手机操控（无障碍/Shizuku/虚拟屏等）
- 插件安装（插件市场/清单/座位/SDK/Cordis/插件配置）
- 子智能体（子代理页与设置、Agent 预设）
- 个性化：主题与壁纸；设置›个性化（关于你/回答/工作方式）
- 本机 DSH 引擎与 Ubuntu rootfs（自带 git、Python/pip、Node）
- 更新、通知保活、多语言、诊断

### 体积裁剪

APK 约 186 MB，主要构成是内置 rootfs（约 136 MB 压缩后）。为控制体积已移除：

- Android 侧语音识别/TTS 模型（silero VAD、smart-turn）与 ONNX Runtime
- 引擎里未挂载的语音/朗读/voice-input 包、`sherpa-onnx` 与 `dsh-experimental-inspector`
- LibreOffice 原生转换引擎（约 231 MB 解压）；保留 Office JS 接口，但 Office 文档转换会报告不可用

### 已移除

门廊社交、酒馆、论坛、社区、创意工坊、求 Star 弹窗、首页与分享功能（分享卡/离线分享码/托管分享链接/会话导出/个人配置分享/对话回放/匿名统计）、蜂巢、Agent 团队、定时任务、DS Bot、桌宠、伙伴小屋、鲸屿 3D、特效与触感/特效层、外部 Agent 后端、语音输入/实时语音通话、推理翻译、内嵌官方 DSH Web 模式、精简模式，以及 iOS/鸿蒙/桌面端宿主与发布流程。

> 说明：远程传输与无障碍相关底层代码在部分状态层仍有保留以维持编译与兼容；远端/外部 Agent 的用户入口已移除。部分测试与工具脚本引用了已删功能，已随对应功能一起删除。

## 构建

GitHub Actions（`ubuntu-24.04` 托管 runner）自动构建 arm64 release APK：

- 工作流：`.github/workflows/build-apk.yml`
- 触发：push 到 `main`（仅文档改动不触发）或手动 Actions → *Build Lite APK* → Run workflow
- 产物：Run 的 Artifacts → `dsh-go-lite-<version>-arm64/`（含 APK 与 `SHA256SUMS`）
- 发布：构建成功后自动创建/更新 `v<version>` Release 并上传 APK 与 `SHA256SUMS`

本地构建（Linux x86_64）：

```bash
bash runtime/build-runtime.sh arm64-v8a
bash tooling/build-apk.sh -f arm64 --no-companion --no-star --build-name 2.3.3.2
```

签名需要 `app/android/key.properties`（storeFile / storePassword / keyAlias / keyPassword）；未配置时 Android 构建会回退到 debug 签名。

## 贡献

欢迎提交**有意义的 PR**：bug 修复、精简/去重、稳定性与性能改进、文档与构建完善、测试补充等。

- 提交前先读 [CONTRIBUTING.md](CONTRIBUTING.md)，一个 PR 聚焦一个可审阅的问题，说明原因、行为变化与实际验证结果。
- 不接受广告、无关格式化、批量替换、纯 AI 生成且未经验证的改动；低质量或偏离精简目标的 PR 可被直接关闭。
- 功能建议和问题也可在 [Issues](https://github.com/zglinus-for-agent/dsh-go-lite/issues) 提出。

## 来源与许可

- 原项目：https://github.com/ccch1mneyyy/dsh-go（原作者 `ccch1mneyyy`）
- 本分支按 AGPL-3.0 发布；修改版已更改应用名与包名，完整源码见本仓库
