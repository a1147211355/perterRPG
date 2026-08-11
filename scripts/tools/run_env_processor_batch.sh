#!/usr/bin/env bash
# Batch-run Asset Processor for the 17 TASK_ENV env GLBs (one contract per run).
# Usage: bash scripts/tools/run_env_processor_batch.sh
set -u
cd "$(dirname "$0")/../.."
GODOT="E:/godot/Godot_v4.7.1-stable_win64.exe"
BASE="res://data/asset_pipeline/contracts/TASK_ENV"
REPORT_ROOT="res://data/world_editor/asset_processor"
for name in bamboo_8jdk bed_39yf broadleaf_tree_natural_mj9x cracked_ground_fwwu \
  ferry_dock_htej mud_qgta plaza_vezg shrub_feru stone_paving_y87q wall_shum \
  waste_field_b4nh waste_grass_low_nvk6 waste_rock_a_t8bq water_vat_tuf8 \
  willow_tree_3y88 withered_tree_bjva withered_waste_mzh4; do
  asset="art.validation.environment.${name}"
  echo "=== PROCESS $name ==="
  "$GODOT" --headless --path . -s res://scripts/tools/asset_processor_batch_runner.gd -- \
    --source=res://Assets_RAW/Source_GLB/env \
    --output=res://Assets_Game \
    --require-asset-request=true \
    --asset-request="${BASE}/${asset}/asset_request.json" \
    --model-filter="$name" \
    --report="${REPORT_ROOT}/TASK_ENV_${name}_gate.json" 2>&1 | tail -5
  echo "=== DONE $name exit=$? ==="
done
echo "ALL_BATCH_DONE"
