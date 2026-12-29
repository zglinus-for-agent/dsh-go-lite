# DSH Go Lite

基于 [ccch1mneyyy/dsh-go](https://github.com/ccch1mneyyy/dsh-go)（上游提交 `8d197d8a9`）的精简分支：只保留 Android 本机使用的核心功能，并移除了大量附加功能与非 Android 平台。

- 应用名：**DSH Go Lite**
- 包名：`com.zglinus.dshgo.lite`
- 包名与发布签名：见 `app/android/app/build.gradle.kts` 与仓库 Secrets（`ANDROID_KEYSTORE_*`）
- License：AGPL-3.0（见 `LICENSE`）、`sdk/` 与 `examples/` 为 MIT

## 保留

- LLM 聊天（会话、模型/供应商、权限审批）
- LLM 调用工具（工作区/文件/终端/后台任务/Skills/MCP）
- 手机操控（无障碍/Shizuku/虚拟屏等）
- 插件安装（插件市场/清单/座位/SDK/Cordis/插件配置）
- 子智能体（子代理页与设置、Agent 预设）
- 个性化：主题与壁纸；设置›个性化（关于你/回答/工作方式）
- 本机 DSH 引擎与 Ubuntu rootfs（自带 git、Python/pip、Node）
- 更新、通知保活、多语言、诊断

APK 约 186 MB；为控制体积，已移除语音识别/TTS 的 Android 模型与 ONNX Runtime，并在内置引擎中裁掉未挂载的语音/朗读/inspector 包以及 LibreOffice 原生转换引擎（Office 文档转换会报告不可用，Office JS 接口保留）。

## 已移除

门廊社交、酒馆、论坛、社区、创意工坊、求 Star 弹窗、首页与分享功能（分享卡/离线分享码/托管分享链接/会话导出/个人配置分享/对话回放/匿名统计）、蜂巢、Agent 团队、定时任务、DS Bot、桌宠、伙伴小屋、鲸屿 3D、特效与触感/特效层、外部 Agent 后端、语音输入/实时语音通话、推理翻译、内嵌官方 DSH Web 模式、精简模式，以及 iOS/鸿蒙/桌面端宿主与发布流程。

> 说明：远程传输与无障碍相关底层代码在部分状态层仍有保留以维持编译与兼容；远端/外部 Agent 的用户入口已移除。部分测试与工具脚本引用了已删功能，已随对应功能一起删除。

## 构建

GitHub Actions（`ubuntu-24.04` 托管 runner）自动构建 arm64 release APK：

- 工作流：`.github/workflows/build-apk.yml`
- 手动触发：Actions → *Build Lite APK* → Run workflow
- 产物：Run 的 Artifacts → `dsh-go-lite-<version>-arm64/`（含 APK 与 `SHA256SUMS`）

本地构建（Linux x86_64）：

```bash
bash runtime/build-runtime.sh arm64-v8a
bash tooling/build-apk.sh -f arm64 --no-companion --no-star
```

签名需要 `app/android/key.properties`（storeFile / storePassword / keyAlias / keyPassword）；未配置时 Android 构建会回退到 debug 签名。
