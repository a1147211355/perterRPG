#!/bin/bash
gen() {
  local name="$1" prompt="$2"
  node "C:/Users/peter/.claude/skills/imagegen/imagegen.js" "$prompt" "E:/godot/project/peter-rpg/tmp/${name}_v3.png" "1024*1024" 2>&1 | tail -1
  echo "DONE $name"
}
P3D="3D游戏实机画面截图风格：写实PBR材质贴图（木纹、土墙质感、瓦片层次），光影真实，游戏引擎渲染效果，浅灰纯色背景，均匀平光，3/4透视完整展示正面与侧面，单主体居中，无文字水印"
gen task_env_tea_house "中国东汉末年集镇茶馆3D模型，木质棚架结构，灰瓦顶，敞开式店面，旧旗布幌子无文字，木柜台长条凳，土墙基座柱础石，尘土木色旧布色调，民生痕迹，$P3D"
gen task_env_grain_warehouse "中国东汉末年集镇粮仓3D模型，夯土厚墙木架支撑，灰瓦仓顶，仓门木门，仓外堆麻袋粮筐，墙面补土痕迹，粮食色土黄色调，灾年储粮感，$P3D"
gen task_env_guesthouse "中国东汉末年集镇客舍3D模型，两层木构，上层木栏阳台，灰瓦双坡顶，下层土墙木门，门口石阶，旧布帘无文字，尘土木色色调，$P3D"
