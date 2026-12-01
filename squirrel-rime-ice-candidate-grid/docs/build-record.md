# macOS 27.2.1 构建与排错记录

2026 年 12 月 1 日至 2 日，第一次构建在 Swift 状态测试编译阶段停止。在同一份鼠须管源码中修复两个测试辅助函数后，167 项断言通过，Xcode 完成 Release 构建，打包工具生成了 `Squirrel.pkg`。随后，用户在原会话中确认常规候选和按 `=` 展开的交互已可用。

## 本次运行的证据

| 项目 | 结果 | 核对依据 |
| --- | --- | --- |
| 系统 | macOS 27.2.1，系统构建号 `26B131` | 用户报告的系统版本与本机 `sw_vers` 核对一致 |
| 工具与架构 | Xcode 27.2，macOS SDK 27.2，`arm64` | 首次构建日志；留存的 Release 主程序经 `lipo -archs` 核对为 `arm64` |
| 鼠须管源码 | 上游提交 `5304e300cf5c57eb25b0541440aaf3c9921168b6` | 构建日志和保留目录的 `git rev-parse HEAD` |
| 依赖 | librime 1.17.0（`33e7814`）、Sparkle 2.6.2 | 固定提交中的 `action-install.sh` |
| 首次失败时的补丁 | SHA-256 `213a5108fa494637b6285b850ed41b56e4780555b0b5b890eed97f3124d437e5` | 首次构建日志；该值仅用来辨认含 `#filePath` 的旧版 |
| 成功打包的文件 | `Squirrel.pkg`，56,093,892 字节，SHA-256 `168d050b623a112d518b155661aae25141a65f57cedff5bd467a09a73382da34` | 留存产物的字节数和摘要；每次重新构建的摘要可能不同 |
| 安装包签名 | `Status: no signature` | 对留存的 `.pkg` 执行 `pkgutil --check-signature` |

成功续建的 `build-resume.log` 保留了以下输出。最后一行只展示相对位置。

```text
CandidateGridState: 167 assertions passed.
** BUILD SUCCEEDED **
productbuild: Wrote product to Squirrel.pkg
Built package: …/squirrel/package/Squirrel.pkg
```

这 167 项断言覆盖候选数 0、1、7、8、34、35、36，检查残缺末行、跨块导航、候选快照失效和整数边界。界面体验的依据是用户对核心交互的实机确认。当前记录没有逐项验收多显示器、全部主题或全部宿主应用。

## 当时遇到的问题

### 1. 完整 Xcode 的下载与选择

用户报告 App Store 显示“未能找到使用指定主机名的服务器”。会话给出的备用路径是登录 Apple Developer 下载完整 Xcode 27.2，解压 `.xip`，将 Xcode 放入“应用程序”，首次打开并完成组件安装。现有记录无法判断最终采用了哪个下载入口。[Apple Developer 下载页](https://developer.apple.com/download/all/?q=Xcode%2027.2)

早期脚本只接受 Xcode 26.5，修订版放宽到 Xcode 26.x（26.5 起）和 27.x。这次通过构建的具体组合见上表。若当前开发者目录指向 `/Library/Developer/CommandLineTools`，可以用以下命令为本次构建选择完整 Xcode，并检查 SDK 与 Swift 编译器。Xcode 安装在其他路径时，相应替换 `DEVELOPER_DIR`。

```bash
env DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcodebuild -version
env DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun --sdk macosx --show-sdk-version
env DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun --sdk macosx --find swiftc
```

### 2. Swift 将 `#filePath` 与 `#file` 不匹配报告为错误

首次构建的 `build.log` 报告：

```text
tests/CandidateGridStateTests.swift:9:40: error: parameter 'file' with default argument '#filePath' passed to parameter 'file', whose default argument is '#file'
```

测试脚本以 `-warnings-as-errors` 编译。旧版 `TestHarness.check` 和 `TestHarness.equal` 将默认文件参数声明为 `#filePath`，随后传给使用 `#file` 的 `assert`。成功构建的源码将两处都改为 `file: StaticString = #file`，保留了原来的编译检查。仓库补丁已经包含此项修复；首次使用的读者从 [README](../README.md) 的完整构建步骤开始即可。

**已有失败目录时的续建方法。** 限于已成功取得上述固定提交、子模块及旧补丁，且首个错误与上面一致的情况。在终端进入失败日志列出的构建目录下的 `squirrel` 子目录，整段执行：

```bash
env DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer bash <<'BASH'
set -euo pipefail
test "$(git rev-parse HEAD)" = 5304e300cf5c57eb25b0541440aaf3c9921168b6
test -f tests/CandidateGridStateTests.swift
sed -i '' 's/file: StaticString = #filePath/file: StaticString = #file/g' \
  tests/CandidateGridStateTests.swift

unset DEV_ID no_download BUILD_UNIVERSAL
grid_build_arch=$(uname -m)
if [[ "$(sysctl -n hw.optional.arm64 2>/dev/null || true)" == 1 ]]; then
  grid_build_arch=arm64
fi
case "$grid_build_arch" in
  arm64|x86_64) ;;
  *) echo "Unsupported architecture: $grid_build_arch" >&2; exit 1 ;;
esac
export ARCHS="$grid_build_arch"
export SQUIRREL_BUNDLED_RECIPES='lotem/rime-octagram-data lotem/rime-octagram-data@hant'

(
  bash tests/run-grid-state-tests.sh
  bash ./action-install.sh
  make package
  test -d build/Build/Products/Release/Squirrel.app
  test -s package/Squirrel.pkg
  printf 'Built package: %s/package/Squirrel.pkg\n' "$PWD"
) 2>&1 | tee "../build-resume-$(date +%Y%m%d-%H%M%S).log"
BASH
```

运行后先核对状态测试和 `.pkg` 两条输出。仅有 `BUILD SUCCEEDED` 表示 Xcode 已完成编译，之后仍要等 `productbuild` 写完安装包。实际安装、合并现有雾凇拼音配置、重新部署及回退按 [README](../README.md) 操作。

### 3. 安装后 `=` 仍翻页时的核对方法

这是后续复现时的排查方法。确认会话已加载刚安装的鼠须管，在雾凇拼音中文模式下输入 `shi`，保持候选栏可见再按 `=`。核对常规每页是否为 7，鼠须管布局是否为 `linear`、文字方向是否为 `horizontal`、`candidate_grid` 是否为 `true`、`candidate_grid_rows` 是否为 5。合并同一顶层 `patch:` 后，从菜单重新部署。若方案单独覆盖每页数，在当前方案的 `.custom.yaml` 中核对 `menu/page_size`。
