# Assets_Game

这里存放 Asset Processor 生成的 GameReady validation 输出，与 `Assets_RAW/` 分离。

每个资产输出目录可以包含：

- `*_game.glb` 或 `*_lod0.glb`
- `*_lod1.glb`
- `*_lod2.glb`
- `*_game.tscn`：LOD 与碰撞包装场景
- `*_collision.tres`：生成的碰撞形状
- `asset_metadata.json`
- `optimization_report.json`

输出默认保持 `validation` 或 `pending_godot_validation`。用户完成固定约 45° 镜头、比例、材质、接地、碰撞和动作检查后，才能进入正式运行时资源登记。
