# Pomi: Two Views

独立的 Godot 4.6 可玩原型。2D 横向上下分屏。上屏是人所见的雨夜车站，下屏是 Pomi 眼中的像素车站。两个视图共享坐标和机关状态。

## 在 Mac 上玩

双击 `Play-Pomi.command`。启动器使用本机安装的 Godot。也可以在 Godot 项目管理器导入 `project.godot`，打开后按 F6 运行当前场景或 F5 运行整个项目。

| 操作 | 键盘 | 手柄 |
| --- | --- | --- |
| 移动 | A / D 或方向键 | 左摇杆 / 十字键 |
| 攀爬 | W / S，也可用左右键 | 左摇杆 / 十字键 |
| 交互 | E | X（西键） |
| Pomi 跳跃 | Space | A（南键） |
| 切换角色 | Tab | 右肩键 |
| 重置房间 | R | Back |
| 过关后继续 | Enter | Start |

第一间先用 Pomi 爬到藤尖，再让人放下梯子。第二间需要操作中转滑车，由 Pomi 解开中段的轨道锁。每间房都要求人和猫抵达出口。

## 工程

- `scripts/game.gd` 管理人猫操作、机关状态、移动和过关。
- `scripts/station_view.gd` 用两个视口绘制同一状态。梯子和藤蔓引用同一个转轴和角度。
- `assets/` 包含概念图、移除可动物体后的车站底图和角色精灵图。
- `tests/playthrough.gd` 走通两间房并验证旋转抓附、轨道锁、落点和重置。可用 `godot --headless --path . --script tests/playthrough.gd` 运行。

当前是本地可玩原型，地图提示为英文。
