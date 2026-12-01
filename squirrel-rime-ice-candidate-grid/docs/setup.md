# 安装、配置与回退

网格由修改版鼠须管绘制，雾凇拼音继续提供候选和选词逻辑。普通页的候选数同时决定网格列数。要得到 **5 行 × 7 列**，需同时设置方案的每页候选数为 7、鼠须管的展开行数为 5。

## 安装修改版鼠须管

1. 若本机已安装本次构建的修改版，直接进入下一节。首次替换前，在输入法菜单切换到 ABC，保存正在编辑的文字。
2. 在访达按 ⌘⇧G，进入 `~/Library/`，将已有的 `Rime` 文件夹完整复制到带日期的本地备份目录。再备份已有的 `/Library/Input Methods/Squirrel.app`，记下原来的安装版本和渠道。全新机器可跳过不存在的项目。
3. 构建脚本结束时会打印安装包的路径。在访达打开这次生成的 `squirrel-build.XXXXXX/squirrel/package/Squirrel.pkg`，按安装器提示授权并完成安装。`XXXXXX` 代表本次构建目录的实际后缀。安装器会将鼠须管安装到系统输入法目录并注册输入源。
4. 如安装器提示注销，先保存工作，再注销并登录。通过输入法菜单选择鼠须管。若菜单中没有它，在「系统设置 → 键盘 → 文本输入 → 编辑」添加鼠须管。

## 选择雾凇拼音方案

**已在使用雾凇拼音的 Mac** 可直接沿用原有的方案和词库。在文本编辑中切换到鼠须管，按 `F4`（部分键盘需 `fn`+`F4`），确认可选「雾凇拼音」，选择它后继续配置。

**首次安装雾凇拼音的 Mac** 可使用上游的 plum 工具安装全拼方案。从任一工作目录执行以下命令。若已有 plum，可在其目录中只执行最后一行。配方安装后，在鼠须管菜单选择「重新部署」，再按 `F4` 选择「雾凇拼音」。其方案 ID 为 `rime_ice`。[雾凇拼音官方安装说明](https://github.com/iDvel/rime-ice/blob/main/README.md)

```bash
git clone --depth 1 https://github.com/rime/plum.git plum
cd plum
bash rime-install iDvel/rime-ice
```

## 合并两个配置文件

在访达按 ⌘⇧G，打开 `~/Library/Rime/`。以下是两个独立文件的最小示例。文件不存在时可新建为纯文本。文件已有 `patch:` 时，在同一层级加入或更新对应键，保留其他设置；每个文件只保留一个顶层 `patch:`。同一键已有值时修改原值，缩进使用空格。

**`default.custom.yaml`** 设置常规页大小。

```yaml
patch:
  "menu/page_size": 7
```

**`squirrel.custom.yaml`** 设置鼠须管的候选窗口。

```yaml
patch:
  "style/candidate_list_layout": linear
  "style/text_orientation": horizontal
  "style/candidate_grid": true
  "style/candidate_grid_rows": 5
```

保存后，在鼠须管菜单中选择「重新部署」，等待完成。可用 macOS 自带命令查看部署结果。

```bash
cd "$HOME/Library/Rime/build"
/usr/bin/grep -E '^[[:space:]]*page_size:' default.yaml rime_ice.schema.yaml
/usr/bin/sed -n '/^style:/,/^[^[:space:]]/p' squirrel.yaml | /usr/bin/grep -E '^[[:space:]]+(candidate_grid|candidate_grid_rows|candidate_list_layout|text_orientation):'
```

前两份编译配置的 `page_size` 应为 `7`，`style` 下四项应对应上面示例。若 `default.yaml` 已为 7，而 `rime_ice.schema.yaml` 仍为其他值，检查方案独立设置，并按同样方式在 `~/Library/Rime/rime_ice.custom.yaml` 的 `patch:` 下设置 `"menu/page_size": 7`，再次部署。直接编辑 `build/` 中的文件会在下次部署时被覆盖。

**本次归档时的实机快照（2026-12-02）**：已安装的鼠须管主程序与本次 Release 构建的主程序哈希一致。全局和雾凇拼音的已部署 `page_size` 都是 `6`，网格开关为 `true`、行数为 `5`，布局为水平横排。按源码计算，该快照的网格上限为 5 行 × 6 列。要在这台机器得到 7 列，将已有的 `"menu/page_size": 6` 改为 `7`，重新部署并按下表验收。归档操作只读取了这些设置。

## 用文本编辑验收

打开新文档，选择鼠须管和雾凇拼音，切到中文模式。下表给出按键与预期结果，供每次重装或升级后复测。

| 操作 | 应观察到的结果 |
| --- | --- |
| 输入 `shi`，保持拼音未上屏 | 候选充足时，普通候选栏一行出现 7 项。 |
| 在候选出现时单按 `=` | 窗口展开为最多 5 行，每行最多 7 项；候选充足时可数到 35 项，末行只显示余下的候选。 |
| 按 ↓ 再按 →，随后按空格或回车 | 高亮随方向移动；所选候选交回 Rime 正常组词或上屏。 |
| 重新展开，按 `=` 或 Page Down，再按 `-` 或 Page Up | 存在后续候选时切换下一块，再返回上一块。到达边界时不插入符号。 |
| 展开后移到另一行，按该行候选的标签，或直接点击候选 | 默认数字标签为 `1`–`7`；按键遵循当前方案的选词键。所选词应与该行标签或点击位置一致。 |
| 展开后按一次 Esc，再继续输入或按 Esc | 首次 Esc 收起网格并保留组合串；收起后的编辑和取消沿用方案行为。 |

若单按 `=` 仍只翻普通页，优先核对三处：已安装的应用是否来自这次生成的包；上面读出的部署值是否符合目标；当前浅色或深色配色方案是否另行覆盖横排布局、水平书写或网格开关。源码只在存在候选且正在组字时处理无修饰键的 `=`。

## 回退

- **仅关闭展开功能**：在 `squirrel.custom.yaml` 的原有 `patch:` 下将 `"style/candidate_grid"` 设为 `false`，重新部署。普通页可继续保留 7 项。
- **恢复原候选数量和外观**：按安装前的备份恢复本次修改的配置键，再重新部署。按键逐项恢复可以保留期间新增的词条和其他调整。
- **恢复原版程序**：先切换到 ABC，使用安装前记录的渠道重新安装原版本的鼠须管，按提示注销并登录。若还需要恢复旧用户数据，先另存当前 `~/Library/Rime`，再恢复备份并重新部署，避免丢失试用期间新增的词条。
