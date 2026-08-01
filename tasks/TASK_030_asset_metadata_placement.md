# TASK_030：Asset Metadata 规则与智能摆放基础

状态：已完成；Dock 规则编辑、连接点 Gizmo 和运行时资源导入接入后置

## 一、任务目标

让建筑、树木、结构件、水体和装饰资产拥有稳定、可校验、可供生成器和编辑器使用的规则 metadata，并建立不依赖 UI/物理场景的智能摆放基础。

## 二、修改范围

新增：

- `addons/mmorpg_world_editor/asset_metadata/asset_metadata_registry.gd`
- `addons/mmorpg_world_editor/asset_metadata/placement_solver.gd`
- `scripts/tests/mmorpg_world_editor_asset_metadata_headless_test.gd`

同步：

- `PROJECT_STATUS.md`
- `tasks/TASK_027_world_editor_platform_expansion.md`

不修改正式村庄场景和已有 manifest 字段含义；`world_editor` 区块采用可选扩展。

## 三、规则模型

规范化记录至少包含：

- `asset_id`、资源路径、名称、kind/category。
- `dimensions_m`/占地 bounds。
- `suitable_zones`。
- surface、ground snap、最大坡度、地面偏移、占地间距、旋转/镜像规则。
- connectors：入口、道路、河岸、桥梁等连接点。
- LOD 引用和性能成本估算。

旧资源如果没有 `world_editor` 区块，使用现有 category/path/dimensions 推导兼容默认值，并在 registry warnings 中记录。

## 四、验收标准

- 空 ID、重复 ID、非法尺寸、非法连接点被拒绝。
- 现有 manifest/asset record 可以得到确定性规范化记录。
- 建筑、树木、装饰在合法区域和坡度下通过规则。
- 非法坡度、区域不匹配、占地重叠和地面偏差返回稳定错误码。
- 地面吸附不修改资产源数据，只返回候选变换。
- 连接点可以按类型、标签、距离和方向匹配。
- Godot 4.7.1 无界面测试和既有 World Editor 回归通过。

## 五、执行记录

2026-07-30：

- 已完成 registry 规范化、旧 manifest 兼容默认值、重复 ID 检查和规则成本字段。
- 已完成 placement solver 的地面吸附、坡度/区域/占地检查和连接点匹配。
- 已新增 Asset Metadata 无界面测试并通过。
- Dock 拖放规则接入、资产 metadata 编辑面板、连接点 Gizmo 和运行时 LOD 资源接入留给后续任务。

END
