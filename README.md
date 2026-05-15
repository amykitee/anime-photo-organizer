# 次元相册

<p align="center">
  <img src="./docs/cover.svg" alt="次元相册封面" width="100%" />
</p>

<p align="center">
  <strong>一个带动漫风界面的本地图片整理原型。</strong>
</p>

<p align="center">
  按格式整理、按内容整理、按星级筛选，并通过本地样本持续学习迭代。
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.x-4F8CFF?style=for-the-badge&logo=flutter&logoColor=white">
  <img alt="Riverpod" src="https://img.shields.io/badge/Riverpod-State-FF78A9?style=for-the-badge">
  <img alt="SQLite" src="https://img.shields.io/badge/SQLite-Offline-79D6FF?style=for-the-badge">
  <img alt="Status" src="https://img.shields.io/badge/Status-Prototype-FFC766?style=for-the-badge">
</p>

## 项目是什么

`次元相册` 是一个以“轻量、离线、本地优先”为核心的 Flutter 相册整理项目。

它现在还不是完整产品，但已经能展示一条很清晰的方向：

- 扫描系统相册
- 把 `JPG / JPEG` 和其他格式先做基础分组
- 按图片内容做轻量分类：`人物 / 风景 / 其他`
- 给照片打 `1~5 星`
- 把历史样本写入本地数据库，后续新图片会参考旧样本做学习修正
- 用偏动漫海报感的 UI 把结果展示出来

如果你喜欢“相册工具 + 本地 AI + 高颜值界面”的组合，这个项目会很适合继续孵化。

## 当前可展示功能

- `格式整理`：JPG / JPEG 一组，其他格式一组
- `内容整理`：人物、风景、其他
- `星级整理`：1 星到 5 星的照片质量展示
- `全部照片`：按时间查看全部扫描结果
- `本地学习`：基于历史样本的近邻参考，让新图分类逐渐更稳
- `离线缓存`：使用 SQLite 保存分析结果和学习特征
- `动漫风界面`：糖果色、渐变、圆角、星标徽章的展示风格

## 为什么它值得继续做

- 不是单纯图库壳子，已经有“分类 + 评分 + 学习”的雏形
- 不依赖云端 API，适合做本地优先产品
- Flutter 技术栈适合快速迭代 Android / iOS / Desktop
- 方向足够具体，后续可以继续长成功能完整的智能相册应用

## 架构概览

```mermaid
flowchart LR
    A["photo_manager 扫描系统相册"] --> B["特征提取"]
    B --> C["规则分类"]
    B --> D["历史样本近邻学习"]
    C --> E["内容分类 / 星级评分"]
    D --> E
    E --> F["SQLite 本地缓存"]
    F --> G["动漫风展示界面"]
```

## 技术栈

- Flutter
- Riverpod
- photo_manager
- sqflite / sqflite_common_ffi
- 本地启发式分类 + 轻量样本学习

## 本地运行

```bash
flutter pub get
flutter run
```

测试：

```bash
flutter test
```

## 当前阶段说明

这是一个 **可运行、可展示方向、适合继续打磨的原型项目**。

它现在更像：

- 一个漂亮的 demo
- 一个值得继续扩展的开源起点
- 一个可以吸引喜欢相册工具 / 本地 AI / Flutter UI 的人点进来的项目

它还不是：

- 最终可商用版本
- 真正意义上的大模型识别系统
- 完整的相册管理产品

## Roadmap

详细路线图见 [ROADMAP.md](./ROADMAP.md)

下一阶段优先事项：

1. 增加手动修正分类和星级的能力
2. 让“学习迭代”从自动样本扩展到用户反馈驱动
3. 增加更真实的截图、演示视频和对比样例
4. 接入更强的本地图像特征或轻量模型
5. 补完空状态、首次引导和真实相册权限体验

## 适合谁来点星标

如果你对下面这些方向有兴趣，这个项目大概率会持续长：

- Flutter 创意工具应用
- 本地优先 / 离线优先产品
- 图片整理 / 相册管理
- 轻量 AI 分类与推荐
- 高识别度 UI 设计实验

## 参与方式

欢迎提 Issue、提 PR、给功能建议。

可以先看：

- [CONTRIBUTING.md](./CONTRIBUTING.md)
- [ROADMAP.md](./ROADMAP.md)

## License

[MIT](./LICENSE)
