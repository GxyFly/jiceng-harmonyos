# 集层 · Jiceng for HarmonyOS

集层是一款离线可用的卡片式个人记录 App。你可以把月度工资、全年收入趋势和旅行照片放在同一个首页，也可以切换模块，单独浏览明细和统计。

<img src="docs/travel-gallery.png" width="360" alt="游记画廊的模拟器截图，中心卡展示暮色京都，两侧卡片向后倾斜，底部箭头可翻页">

## 可以记录什么

| 模块 | 记录内容 | 查看方式 |
| --- | --- | --- |
| 工资 | 月薪、年终奖、个税、社保和实发金额 | 滑动查看不同月份或年份，比较年度收入，浏览全年折线图与柱状图，导入或导出 CSV |
| 游记 | 旅行名称、地点、起止日期、备注和封面照片 | 浏览 3D 照片画廊，按年份筛选明细，查看每月出行次数，导出 CSV |
| 自定义模块 | 标题、日期和备注 | 将最近记录或统计卡片添加到首页 |

首次打开时，在「总览」左上角选择「游记」，点「＋ 记一笔」添加旅行。空画廊展示四张 AI 生成的示例封面。保存第一条游记后，画廊改为展示你的记录。画廊始终铺满五个卡位，数量不足时循环排列。慢拖时两张照片在重叠处连续淡入淡出，快速松手可惯性翻页。点中央卡片可编辑这次旅行。

在「首页 → 管理卡片」可以混排不同模块的卡片。「总览」「明细」「统计」共用同一个模块选择。

## 数据存储

记录保存在设备上的加密 ArkData 关系型数据库中。选作封面的照片会缩放为 JPEG，保存到 App 私有目录。工资和游记的 CSV 导出包含记录字段，照片单独保存。「记录台选项」中的「线上记录台」通过系统浏览器打开，使用独立的云端账本。

## 从源码运行

项目面向 HarmonyOS 手机，工程配置的目标和兼容 SDK 均为 **HarmonyOS 26.0.1（API 26）**。

1. 克隆仓库并进入工程目录。

   ```sh
   git clone https://github.com/GxyFly/jiceng-harmonyos.git
   cd jiceng-harmonyos
   ```

2. 使用 DevEco Studio 打开仓库根目录。安装匹配的 HarmonyOS SDK，完成工程同步和依赖安装。
3. 选择 `entry` 模块及手机模拟器，点击 **Run**。在真机上运行时，请在本机配置自己的调试签名。

也可以在已配置 DevEco Studio 工具链的终端运行以下命令。`ohpm` 和 `hvigorw` 使用 IDE 自带版本。

```sh
ohpm install
hvigorw --mode module -p module=entry@default -p product=default -p buildMode=debug assembleHap
```

默认未签名调试包输出到 `entry/build/default/outputs/default/entry-default-unsigned.hap`。

## 源码导航

工程使用 Stage 模型、ArkTS 和 ArkUI V2。游记画廊使用原生 `Stack`、`Image` 和 `Text` 绘制照片卡片。横向手势驱动卡片移动，两种叠放顺序按进度交叉混合。松手后按速度计算落点，再逐帧减速停稳。

页面将用户操作交给 `WorkspaceViewModel`。保存记录时，视图模型调用领域规则校验输入，再交给数据层写入设备。展示卡片时，`LedgerDashboard` 根据工作区数据和选中的周期计算统计结果。这样可以用同一份记录验证年终奖是否计入全年收入，以及缺少工资记录的月份如何显示。

| 目录 | 内容 |
| --- | --- |
| [pages](entry/src/main/ets/pages/) / [views](entry/src/main/ets/views/) | 页面入口、导航、卡片、图表和记录编辑器 |
| [viewmodel](entry/src/main/ets/viewmodel/) | 模块选择、周期切换、记录编辑状态和统计数据 |
| [domain](entry/src/main/ets/domain/) | 工资规则、游记字段和工作区数据模型 |
| [data](entry/src/main/ets/data/) | 数据库、照片读写和 CSV 导入导出 |
| [TravelGallery](entry/src/main/ets/views/TravelGallery.ets) / [TravelGalleryStage](entry/src/main/ets/views/TravelGalleryStage.ets) | 翻页、手势、照片透视和交叉渐变 |
| [GalleryMotion](entry/src/main/ets/viewmodel/GalleryMotion.ets) | 五卡循环、投影所需的卡位参数和惯性动画计算 |

本地单元测试覆盖工资 CSV、游记日期校验、卡片统计，以及画廊的循环排列、重叠渐变和惯性翻页。在 DevEco Studio 中运行，或在配置好工具链的终端执行下列命令。[查看测试用例](entry/src/test/)

```sh
hvigorw test -p module=entry -p coverage=false
```

## 许可证

本项目采用 [MIT 许可证](LICENSE)。
