#!/bin/bash
gen() {
  local name="$1" prompt="$2"
  node "C:/Users/peter/.claude/skills/imagegen/imagegen.js" "$prompt" "E:/godot/project/peter-rpg/tmp/${name}.png" "1024*1024" 2>&1 | tail -1
  echo "DONE $name"
}
P3D="3D游戏实机画面截图风格：写实PBR材质贴图（树皮纹理、叶片层次、土壤质感），光影真实，游戏引擎渲染效果，浅灰纯色背景，均匀平光，完整展示树冠与树干结构，单主体居中，无特效光效，无文字水印"
gen task_env_broadleaf "中国东汉村镇阔叶树3D模型：树干粗壮带树皮纹理，阔叶树冠茂密层次分明（树叶可辨认），树根接地，普通村镇行道树，自然生长形态，$P3D"
gen task_env_willow "中国东汉村镇柳树3D模型：主干倾斜，垂柳枝条自然下垂带柳叶，树皮粗糙纹理，树根接地，水边柳树形态，$P3D"
gen task_env_withered "中国灾年枯树3D模型：枯蝗荒原枯树，干枯扭曲枝干无叶，树皮开裂剥落，树枝折断痕迹，灾荒感强烈，$P3D"
gen task_env_bamboo "中国东汉村镇竹丛3D模型：竹节分明多根竹竿成丛，竹叶稀疏层叠，竹竿浅绿黄绿，根部竹笋，$P3D"
