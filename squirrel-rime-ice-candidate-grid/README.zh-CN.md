# 鼠须管 7 列 × 5 行候选展开原型

> 历史文档，保留下载包制作时的原始说明。最终构建、安装与实机验证记录见[项目首页](README.md)及[补丁核验](docs/source-verification.md)。

本包提供鼠须管的源码补丁和 Mac 构建脚本。目标交互是：平时每页显示 7 个候选；有候选时按 `=` 展开为最多 5 行，每行 7 个候选。

**交付状态：源码原型。制作本包的环境是 Linux，尚未在 macOS 上完成 Xcode 编译、签名验证和真实输入框测试。构建成功后，也应完成本文的实机验收再作为日常输入法使用。**

## 1. 文件与基线

| 文件 | 用途 |
|---|---|
| `candidate-grid.patch` | 相对于固定官方提交的修改 |
| `build-on-mac.sh` | 获取源码、应用补丁、生成本地 `.app` 和 `.pkg` |
| `README.zh-CN.md` | 构建、配置和验收说明 |
| `VALIDATION.json` | 已完成检查和仍需在 Mac 上执行的验证 |

上游仓库：<https://github.com/rime/squirrel>

固定提交：[`5304e300cf5c57eb25b0541440aaf3c9921168b6`](https://github.com/rime/squirrel/commit/5304e300cf5c57eb25b0541440aaf3c9921168b6)。请在此基线上应用补丁，不能保证直接应用于未来版本或旧版本。

使用现有 Rime 候选接口读取后续候选，并通过 Rime 的选词接口提交，因此继续使用现有输入方案、用户词库和正常组词流程。列数跟随输入方案的 `menu/page_size`，默认建议为 7；行数由本补丁新增配置控制。

## 2. 在 Mac 上构建

### 环境

- 在 **macOS 27.2.1 上建议安装完整的 Xcode 27.2**。Apple 列出的 Xcode 27.2 系统要求是 macOS 26.6 或更新版本。可以从 [Mac App Store](https://apps.apple.com/app/xcode/id497799835) 安装。
- 固定提交的官方 `INSTALL.md` 和 CI 使用 Xcode 26.5。修订后的脚本允许 Xcode 26.x 中的 26.5 及更新小版本，以及 Xcode 27.x；这是允许在本机尝试构建的版本范围，**并不代表本补丁已在这些版本中通过编译或运行验证**。
- 首次打开 Xcode，按提示完成许可确认和必要组件安装。需要 macOS SDK 和 Swift 编译器；本项目不需要额外的 iOS/watchOS 等模拟器。仅安装 Command Line Tools 不满足本项目使用 `xcodebuild` 构建的条件。
- 可以访问 GitHub 及其 release 下载地址。
- 预留源码、预编译依赖、构建输出所需磁盘空间。脚本使用官方预编译依赖路径，不主动安装 Homebrew 或修改系统软件。

上游运行部署目标是 macOS 13.0。**运行最低系统版本与用于构建的 Xcode/系统要求是两回事**；在较旧系统上的运行仍需实测。

官方依据：

- [固定提交的构建说明](https://github.com/rime/squirrel/blob/5304e300cf5c57eb25b0541440aaf3c9921168b6/INSTALL.md)
- [固定提交的 CI](https://github.com/rime/squirrel/blob/5304e300cf5c57eb25b0541440aaf3c9921168b6/.github/workflows/pull-request-ci.yml)
- [官方依赖下载脚本](https://github.com/rime/squirrel/blob/5304e300cf5c57eb25b0541440aaf3c9921168b6/action-install.sh)
- [Apple Xcode 27.2 发布说明与系统要求](https://developer.apple.com/documentation/xcode-release-notes/xcode-27_2-release-notes)
- [Apple 命令行工具选择说明](https://developer.apple.com/documentation/xcode/configuring-command-line-tools-settings)

### 执行

解压本包，确保补丁和脚本位于同一目录。在终端进入该目录。假设 Xcode 安装在默认位置 `/Applications/Xcode.app`，先检查：

```bash
env DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer" xcodebuild -version
```

若已安装 Xcode 27.2，输出首行应为 `Xcode 27.2`。然后运行：

```bash
env DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer" bash ./build-on-mac.sh
```

`DEVELOPER_DIR` 只为这次命令及其子进程选择 Xcode，不需要修改系统全局设置。如果应用使用了其他名称或安装位置，请替换上述路径。未指定 `DEVELOPER_DIR` 时，也可以直接运行 `bash ./build-on-mac.sh`；若系统仍选择 Command Line Tools，脚本会优先使用默认路径下已安装的完整 Xcode。

脚本先检查完整 Xcode、Swift 编译器和 macOS SDK，再建立新的 `squirrel-build.XXXXXX` 目录，取得固定提交后才应用补丁。它运行 `tests/run-grid-state-tests.sh` 验证候选网格状态逻辑，再沿用上游 `action-install.sh` 的预编译依赖并执行 `make package`。应用按当前 Mac 的架构构建：Apple 芯片使用 `arm64`，Intel 使用 `x86_64`；下载的上游依赖可能仍含两种架构。输出位置为：

```text
squirrel-build.XXXXXX/squirrel/build/Build/Products/Release/Squirrel.app
squirrel-build.XXXXXX/squirrel/package/Squirrel.pkg
squirrel-build.XXXXXX/build.log
```

脚本不会执行安装器、不会启动输入法、不会调用 `sudo`、不会修改 `~/Library/Rime`。生成安装包本身不会执行安装包里的安装脚本。

上游应用源码及主要二进制依赖版本固定：librime `1.17.0 / 33e7814`、Sparkle `2.6.2`。输入方案/语言模型的数据下载沿用上游 recipe，因此这不是逐字节可复现的离线构建。若网络下载或 Swift 编译失败，脚本保留源码与日志，便于在该目录继续排查。

脚本不会使用终端里可能残留的 `DEV_ID` 自动进行 Developer ID 签名或向 Apple 提交公证。本地构建产物的签名状态应另外检查；**本包不包含已签名、公证并通过运行验证的安装程序**。

### 本次构建脚本修订（2026-12-01）

取消了只接受 Xcode 26.5 的限制，加入 Xcode 27.x 的版本检测，补充完整 Xcode/SDK 缺失时的提示，并改为构建本机架构。候选网格源码补丁未改变。已在 Linux 上通过脚本语法和模拟预检场景检查；真正的 macOS 编译与输入法运行测试仍待执行。

## 3. 试装、备份和回退

### 安装前备份

先切换到系统的 ABC 或其他可用输入法，确认有可用的备用输入方式。用访达备份：

1. `~/Library/Rime` 整个文件夹，保留用户词库和 `.custom.yaml` 配置。
2. `/Library/Input Methods/Squirrel.app`，保存到另一个明确命名的备份位置。
3. 如果原来是通过 Homebrew 或其他渠道安装，也记下当前版本及原来的安装渠道。

本原型继续使用官方鼠须管的 bundle/input-source 标识。它适合经过备份后的替换测试，**不作为两个独立同名输入法同时安装运行**。构建目录里的 `.app` 也不是直接双击就能完成注册的普通应用。

### 安装

在 Mac 上先确认 Xcode 构建和所附检查均成功，再检查包和应用：

```bash
codesign --verify --deep --strict "/实际构建路径/Squirrel.app"
pkgutil --check-signature "/实际构建路径/Squirrel.pkg"
```

`pkgutil` 可能报告本地包未签名，这与本脚本未进行 Developer ID 签名的设计一致，不能把它记录成“已通过官方签名验证”。若系统阻止运行或安装，应先查看实际错误，并使用适当的开发签名/公证流程解决；本包不要求关闭 Gatekeeper、SIP，也不提供移除隔离标记的脚本。

签名和安装条件满足后，手动打开构建出的 `Squirrel.pkg` 按系统安装器步骤试装。安装器会替换同标识的鼠须管应用；必要时注销并重新登录，再选择鼠须管。首次运行仍会读取、部署既有 `~/Library/Rime`，因此应在此之前完成备份。

### 回退

切换到 ABC，通过原安装渠道重新安装原来的官方鼠须管版本，必要时注销并重新登录。若需要用备份的 `.app` 恢复，应在停止原输入法进程后由熟悉 macOS 输入法安装的人操作，并检查系统实际注册的路径。

新增配置关闭后，保留的普通候选显示应恢复：

```yaml
patch:
  "style/candidate_grid": false
```

更新到官方版本后，该自定义功能可能不再存在；应保留本包和备份，不把修改混入用户词库内容。本补丁和构建脚本不修改自动更新设置。

## 4. 配置

以下是**合并示例**，不要用示例覆盖已有文件。若文件已有 `patch:`，只把对应键加入原来的 `patch:` 下；每个文件只保留一个顶层 `patch:`。

在 `~/Library/Rime/default.custom.yaml` 中设置每页 7 个候选：

```yaml
patch:
  "menu/page_size": 7
```

在 `~/Library/Rime/squirrel.custom.yaml` 中启用原型：

```yaml
patch:
  "style/candidate_list_layout": linear
  "style/text_orientation": horizontal
  "style/candidate_grid": true
  "style/candidate_grid_rows": 5
```

保存后选择鼠须管菜单里的“重新部署”。候选不足 35 个时只显示实际候选，不会人为补足。如果当前输入方案或配色方案单独覆盖了布局，应检查最终生效配置，确保它是横排、水平书写。

`candidate_grid` 和 `candidate_grid_rows` 是**本补丁新增的键**；把它们写进未修改的官方鼠须管不会获得展开功能。

## 5. 交互约定

| 场景/按键 | 预期行为 |
|---|---|
| 正常输入 | 维持普通候选栏，当前页最多 7 项 |
| 有候选时首次按 `=` | 展开最多 5 行 × 7 列 |
| 展开后按 `=` / `-` | 下一块 / 上一块候选 |
| 方向键 | 在展开候选中移动选中位置 |
| `1`–`7` | 按当前行的数字标签选词；以方案实际选词键为准 |
| 鼠标点击 | 选择点击的候选 |
| 展开时按空格或 Enter | 确认当前选中候选，并交给 Rime 正常组词/上屏 |
| 收起时按 Enter | 保持原输入方案的回车行为，例如输出原始输入编码 |
| 首次 `Esc` | 收起候选网格 |
| 收起后再次 `Esc` | 按原输入方案取消输入 |
| 继续输入或删除拼音 | 返回普通候选流程，根据新输入更新候选 |
| 切换输入源、应用或方案 | 展开状态不应残留到下一次会话 |

特殊输入方案的 `when: paging` 自定义快捷键仍需单独验证；本原型使用绝对高亮接口，其标签行为与核心普通翻页不完全相同。辅助功能目前提供网格整体和当前候选信息，尚未实现逐单元格 VoiceOver 导航。

实际支持范围以补丁实现和 Mac 验收结果为准。横排、水平书写是本原型的主要目标；竖排和其他特殊输入方案应保留原有候选行为。

## 6. Mac 实机验收

先在“文本编辑”中测试，再到你日常使用的 Zed、浏览器和其他输入框测试。重点记录实际结果和异常复现步骤。

| 检查项 | 通过条件 |
|---|---|
| 收起与展开 | 普通页最多 7 项；`=` 展开后最多 5 行，每行最多 7 项 |
| 候选不足一行/一页 | 没有空候选、越界点击或旧候选残留 |
| 翻到最后一块 | 没有越界；翻页键不意外输入 `=` 或 `-` |
| 数字选词 | 首行及其他行的 `1`–`7` 均选中当前行对应词 |
| 组词 | 选择一个片段后还能继续选择后续片段，没有绕过 Rime 直接拼接文字 |
| 长词、注释和 emoji | 单元格不会挤成第 6 行；截断内容可查看；点击定位正确 |
| 光标与屏幕边缘 | 四边、不同分辨率和外接显示器上候选框可见，不遮挡关键内容 |
| 主题 | 浅色/深色模式、既有配色、字号显示正常 |
| 内嵌拼音 | `inline_preedit` 开关两种情况下都能看到必要输入信息 |
| 快捷键 | `Command+C/V/A/Z` 等应用快捷键不被吞掉 |
| 状态切换 | Shift/中英切换、切应用、切输入源、切方案后无悬空窗口或重复上屏 |
| 重新部署 | 部署前后的会话和候选状态均正常 |
| 普通模式 | 关闭网格功能后，原来的键盘/鼠标/滚轮翻页及竖排不回归 |

此表是需要在 Mac 上执行的验收清单，并不是已完成的测试记录。

## 7. 许可

修改基于 GPL-3.0 许可的 Squirrel 项目。本源码补丁沿用上游 GPL v3 许可；上游及依赖的原许可继续适用。分发修改后的二进制时应连同适用的源码、补丁、构建说明和许可履行相应义务。
