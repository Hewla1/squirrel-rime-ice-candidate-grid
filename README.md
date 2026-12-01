# 鼠须管与雾凇拼音的 5 × 7 候选网格

平时用一行显示最多 **7 个候选**。在雾凇拼音中输入 `shi`，保持候选栏可见，单按 `=` 即可展开 **5 行 × 7 列**，最多显示 35 项。候选较少时按实际数量显示。方向键移动高亮，空格或回车选词，Esc 收起网格。

这份归档保存了 macOS 27.2.1（Apple 芯片）、Xcode 27.2 上成功构建的鼠须管修改。网格由鼠须管绘制，候选顺序和选词仍由雾凇拼音与 Rime 处理。补丁基于鼠须管提交 [`5304e30`](https://github.com/rime/squirrel/commit/5304e300cf5c57eb25b0541440aaf3c9921168b6)。

## 构建与安装

1. 安装并首次打开完整 Xcode，完成组件初始化。在本仓库根目录执行以下命令。构建会联网获取固定版本的上游源码、依赖和输入法数据，并在新目录中运行 Swift 测试和 Release 打包。

   ```bash
   env DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer bash ./build-on-mac.sh
   ```

2. 等到终端打印 `Built package:` 和路径。先切到 ABC，备份已有的 `~/Library/Rime` 和鼠须管应用，再打开该路径下的 `Squirrel.pkg` 安装。根据安装器提示注销并重新登录。

3. 选择雾凇拼音，将 [普通候选配置](config/default.custom.yaml) 和 [鼠须管网格配置](config/squirrel.custom.yaml) 分别合并到同名用户配置的 `patch:` 下，再从鼠须管菜单选择「重新部署」。完整步骤、按键验收和回退方法见[安装与配置指南](docs/setup.md)。

## 如何核验

只测试候选数量、导航和边界逻辑时，可直接在仓库根目录运行以下命令。脚本从最终补丁提取状态机及配套测试，在临时目录编译运行，全程可离线完成。

```bash
env DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer bash tests/run.sh
```

本次复测结果为 `CandidateGridState: 167 assertions passed.`。原构建日志也记录了这 167 项断言通过、`BUILD SUCCEEDED` 和成功生成安装包。已安装的鼠须管主程序与留存的 Release 主程序摘要相同。[构建与排错记录](docs/build-record.md) · [补丁来源与复核](docs/source-verification.md)

原会话中用户确认展开功能可用。归档时检查本机部署，雾凇拼音的实际页大小是 **6**，展开行数是 **5**。本仓库示例将页大小设为 **7**。重新部署后，可先确认 `build/rime_ice.schema.yaml` 的 `page_size` 为 `7`，再用 `shi` 检查普通栏和展开窗口。[配置核对方法](docs/setup.md)

## 文件

| 路径                                 | 用途                                                      |
| ------------------------------------ | --------------------------------------------------------- |
| `candidate-grid.patch`               | 最终补丁，含候选网格、输入控制、布局、状态机及 Swift 测试 |
| `build-on-mac.sh`                    | 获取上游、应用补丁、运行测试并生成本机架构的应用及安装包  |
| `tests/run.sh`                       | 单独运行补丁中的状态测试                                  |
| `config/`                            | 两个最小 YAML 合并示例                                    |
| `docs/setup.md`                      | 安装雾凇拼音、配置、重新部署、按键验收与回退              |
| `docs/build-record.md`               | 原构建环境、日志摘要、Swift 修复与中断续建命令            |
| `docs/source-verification.md`        | 源码包来源、最终补丁摘要、逐文件比对和复测结果            |
| `README.zh-CN.md`、`VALIDATION.json` | 下载包早期的说明和 Linux 预检记录                         |
| `LICENSE.txt`                        | 上游 GPL v3 许可文本                                      |
