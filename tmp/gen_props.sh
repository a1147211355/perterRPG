#!/bin/bash
gen() {
  local name="$1" prompt="$2"
  node "C:/Users/peter/.claude/skills/imagegen/imagegen.js" "$prompt" "E:/godot/project/peter-rpg/tmp/${name}.png" "1024*1024" 2>&1 | tail -1
  echo "DONE $name"
}
P3D="3D游戏实机画面截图风格：写实PBR材质，光影真实，游戏引擎渲染效果，浅灰纯色背景，均匀平光，单主体居中完整展示，无特效光效，无文字水印"
gen task_env_lantern "中国东汉村镇灯笼3D模型：木框架纸糊灯笼，红色灯罩带木骨架，顶部木环提手，底部木座，悬挂式灯笼完整单体，$P3D"
gen task_env_well "中国东汉村镇水井3D模型：石砌井圈圆形，井口木架辘轳，木桶吊绳，井台石板地面，$P3D"
gen task_env_bamboo_fence "中国东汉村镇竹篱笆3D模型：竹竿横竖编插的篱笆段，竹节分明，自然旧化竹色，独立段单体，$P3D"
gen task_env_clay_jar "中国东汉村镇陶罐3D模型：大肚陶罐，粗陶材质带釉面局部，罐口圆唇，罐身素色带裂纹纹理，$P3D"
gen task_env_handcart "中国东汉村镇独轮手推车3D模型：木制独轮车，单木轮，车架木板，两侧货框，木把手，$P3D"
gen task_env_grain_basket "中国东汉村镇粮筐3D模型：编竹大粮筐，圆形筐身，编织纹理清晰，筐内隐约粮食堆，$P3D"
gen task_env_mooring_post "中国东汉村镇栓船桩3D模型：河边木桩，粗木桩带缆绳缠绕，桩顶圆润，底部埋土，$P3D"
gen task_env_market_stall "中国东汉村镇市集棚3D模型：木架棚，棚顶草席或旧布（无字），木柜台，货架层板，支撑柱，$P3D"
gen task_env_brazier "中国东汉村镇香炉/火盆3D模型：三足青铜香炉，炉身浮雕纹样，炉口敞口，素面无字，$P3D"
