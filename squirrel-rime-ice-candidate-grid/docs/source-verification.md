# 最终补丁的来源与复核

2026 年 12 月 2 日在 macOS 27.2.1（26B131）、Apple 芯片 Mac 上复核。工具链为 Xcode 27.2（27B52）、macOS SDK 27.2、Apple Swift 6.4.2。构建脚本固定使用 Squirrel 提交 [5304e300cf5c57eb25b0541440aaf3c9921168b6](https://github.com/rime/squirrel/commit/5304e300cf5c57eb25b0541440aaf3c9921168b6)。

## 哪一版进了仓库

下载目录保留了同名 ZIP 和当时构建成功的 Squirrel 源码目录。压缩包的五个文件与本机解压副本逐字节一致。包中补丁的两个 Swift 测试辅助函数仍默认使用 `#filePath`。成功构建目录中，`check` 和 `equal` 都已采用 `file: StaticString = #file`。

归档时以下载包的补丁为底稿，根据成功构建的测试源码修正上述两行，并更新补丁中该文件的 Git 对象摘要。构建脚本与许可证沿用包中的原始字节。

| 文件 | SHA-256 |
| --- | --- |
| 本机下载的 `Squirrel_7x5_Candidate_Grid_Source.zip` | `dd18fbb4f8ad12ff405a3592611267dabc957e0de2648f7c7aac63adcfc28931` |
| 下载包中的旧补丁 | `213a5108fa494637b6285b850ed41b56e4780555b0b5b890eed97f3124d437e5` |
| 仓库最终版 `candidate-grid.patch` | `5475a8da8e4531bd11137a10305ecefa53cd26ff3f7e5105c29f3b40e66b5e51` |
| `build-on-mac.sh` | `462650c1d0d12a11cb91dc48213c46464043782e19ad805803a6b70654281725` |

## 源文件比对

在固定提交的干净副本上执行 `git apply --check`、`git apply --index` 和 `git diff --cached --check`，均通过。补丁共修改 9 个文件。

- `sources/` 中的五个 Swift 文件、`data/squirrel.yaml` 和 `tests/` 中的两个文件均与当时构建成功的对应文件逐字节一致，权限一致。
- `Squirrel.xcodeproj/project.pbxproj` 通过 `plutil -lint`。当时完成构建的工程文件另有 12 行引用，来自上游在复制 Plum 数据时加入的 `grammar.yaml`、`zh-hant-t-essay-bgc.gram` 和 `zh-hant-t-essay-bgw.gram`。成功日志逐项记录了这三个资源。扣除这些引用，两份工程文件完全一致。
- `build-on-mac.sh` 和补丁内的 `tests/run-grid-state-tests.sh` 均通过 `bash -n`。两个配置示例均通过 YAML 解析，值及类型与配置步骤相符。

## 复跑 Swift 测试

在仓库根目录打开终端。下列命令创建临时的上游源码目录，只获取 Squirrel 的固定版本，应用补丁并运行状态测试。

```bash
(
  set -eu
  archive_dir="$PWD"
  test_checkout="$(mktemp -d)"
  git -C "$test_checkout" init -q
  git -C "$test_checkout" fetch --depth 1 https://github.com/rime/squirrel.git 5304e300cf5c57eb25b0541440aaf3c9921168b6
  git -C "$test_checkout" checkout --detach FETCH_HEAD
  git -C "$test_checkout" apply --check "$archive_dir/candidate-grid.patch"
  git -C "$test_checkout" apply --index "$archive_dir/candidate-grid.patch"
  git -C "$test_checkout" diff --cached --check
  cd "$test_checkout"
  env DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer" bash tests/run-grid-state-tests.sh
)
```

本次从最终补丁复跑的结果与原构建日志首行相同。

```text
CandidateGridState: 167 assertions passed.
```

测试覆盖配置与默认值、候选数量、最后一行不足 7 项、跨块移动、候选快照失效及整数边界。原成功日志还记录了 `** BUILD SUCCEEDED **` 和 `productbuild: Wrote product to Squirrel.pkg`。保留的安装包为 56,093,892 字节，SHA-256 为 `168d050b623a112d518b155661aae25141a65f57cedff5bd467a09a73382da34`。这个值用于识别当时的产物，各次构建使用的 recipe 数据等条件可能变化。

原对话中用户已确认常规候选和展开网格可用。此次归档复跑了补丁和状态测试，完整应用编译与打包结果取自原成功日志。多显示器、VoiceOver 等扩展验收项目可查阅[原包说明](../README.zh-CN.md)。
