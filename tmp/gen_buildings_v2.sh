#!/bin/bash
gen() {
  local name="$1" prompt="$2"
  node "C:/Users/peter/.claude/skills/imagegen/imagegen.js" "$prompt" "E:/godot/project/peter-rpg/tmp/${name}_v2.png" "1024*1024" 2>&1 | tail -1
  echo "DONE $name"
}
P_THICK="游戏美术概念设定图，WOW式厚涂3D渲染风格：无描边无线条轮廓，纯色块厚涂笔触表现材质光影，体积感强，写实光影，明快饱和色彩，清晰剪影，浅灰纯色背景，均匀平光，单主体居中，无特效光效，无文字水印"
gen task_env_residence "中国元素东汉末年集镇民居建筑，单层木构房屋，灰瓦顶微倾，夯土墙配木梁柱，旧布门帘，木门木窗，墙根修补痕迹，门前石阶，尘土木色旧布色调，灾年民生痕迹，$P_THICK"
gen task_env_tea_house "中国元素东汉末年集镇茶馆建筑，木质棚架结构，灰瓦顶，敞开式店面，旧旗布幌子无文字，木柜台长条凳，土墙基座柱础石，尘土木色旧布色调，民生痕迹，$P_THICK"
gen task_env_grain_warehouse "中国元素东汉末年集镇粮仓建筑，夯土厚墙木架支撑，灰瓦仓顶，仓门木门，仓外堆麻袋粮筐，墙面补土痕迹，粮食色土黄色调，灾年储粮感，$P_THICK"
gen task_env_guesthouse "中国元素东汉末年集镇客舍建筑，两层木构，上层木栏阳台，灰瓦双坡顶，下层土墙木门，门口石阶，旧布帘无文字，尘土木色色调，$P_THICK"
