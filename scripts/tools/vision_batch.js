#!/usr/bin/env node
/* TASK_111 temporary batch vision judge (mirrors skills/vision/vision.js but
 * disables reasoning and raises max_tokens so the verdict text is not cut). */
const fs = require("fs");
const path = require("path");
const https = require("https");

const BASE_URL = process.env.DASHSCOPE_BASE_URL || "https://token-plan.cn-beijing.maas.aliyuncs.com/apps/anthropic";
const API_KEY = process.env.DASHSCOPE_API_KEY || "sk-sp-H.ELMYY.vVdG.MEUCIQDORPh6nfCSmorL73WHGKVC7xI3GIpFpSQRmwVP9RE6cgIgC_eCjCPVL3wnm5iHBVGorsx12Cx5fuqinCk6IsXOh9I";
const MODEL = process.env.VISION_MODEL || "qwen3.8-max";

const PROMPT = "看图直接回答，只输出4行，每行格式「检查项: 结论」：入画居中: 是/否+一句；接地: 是/否+一句（脚底贴地或悬浮）；姿态自然: 是/否+一句；穿模异常: 无/有+一句。不要思考过程。";

function judge(imagePath) {
  const resolved = path.resolve(imagePath);
  const ext = path.extname(resolved).toLowerCase().replace(".", "");
  const mimeMap = { jpg: "jpeg", jpeg: "jpeg", png: "png", webp: "webp" };
  const payload = {
    model: MODEL,
    max_tokens: 1500,
    thinking: { type: "disabled" },
    messages: [{ role: "user", content: [
      { type: "image", source: { type: "base64", media_type: `image/${mimeMap[ext] || "jpeg"}`, data: fs.readFileSync(resolved).toString("base64") } },
      { type: "text", text: PROMPT },
    ]}],
  };
  return new Promise((resolve, reject) => {
    const url = new URL(BASE_URL.replace(/\/+$/, "") + "/v1/messages");
    const body = JSON.stringify(payload);
    const req = https.request(url, { method: "POST", headers: {
      "x-api-key": API_KEY, "anthropic-version": "2023-06-01",
      "Content-Type": "application/json", "Content-Length": Buffer.byteLength(body),
    }}, (res) => {
      let data = "";
      res.on("data", (c) => data += c);
      res.on("end", () => {
        if (res.statusCode >= 400) return reject(new Error(`API ${res.statusCode}: ${data.slice(0, 200)}`));
        try {
          const parsed = JSON.parse(data);
          const text = parsed?.content?.map((b) => b.text).filter(Boolean).join("\n");
          resolve(text || data);
        } catch { resolve(data); }
      });
    });
    req.on("error", reject);
    req.write(body);
    req.end();
  });
}

async function main() {
  const slugs = ["zhenyue", "pojun", "wulei", "xuanzhao", "ciyou", "zhenjie"];
  const shots = ["exploration_idle_45deg.png", "battle_attack_45deg.png", "battle_down_45deg.png", "mount_points_45deg.png"];
  const root = process.argv[2] || "data/world_editor/asset_processor/visual/TASK_111";
  const out = [];
  for (const slug of slugs) {
    for (const shot of shots) {
      const p = path.join(root, slug, shot);
      if (!fs.existsSync(p)) { console.log(`MISSING ${p}`); continue; }
      try {
        const verdict = await judge(p);
        console.log(`=== ${slug}/${shot} ===`);
        console.log(verdict.trim().split("\n").map((l) => l.trim()).filter(Boolean).slice(0, 6).join("\n"));
        out.push({ asset: slug, shot, verdict });
      } catch (e) {
        console.log(`=== ${slug}/${shot} ERROR: ${e.message}`);
      }
    }
  }
  fs.writeFileSync(path.join(root, "..", "task111_vision_verdicts.json"), JSON.stringify(out, null, 1));
}
main();
