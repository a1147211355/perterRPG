# TASK_064: Hunyuan3D 2.0 Turbo Steps 20

## Goal

Use a faster quality/speed compromise for the local Hunyuan3D 2.0 standard Turbo workflow.

## Change

- Stored workflow: `C:/Users/peter/AppData/Roaming/3DGenStudio/data/assets/workflows/gen_mesh_only_with_hy20_1785572505402_997361171.json`
- `steps`: changed from `100` to `20`
- `guidance_scale`: remains `7.5`
- Standard Turbo model, scheduler, offload, octree, and decode chunking remain unchanged.

## Acceptance

- The workflow JSON parses successfully.
- The saved Hunyuan workflow contains 20 steps and Guidance 7.5.
- The change applies to the next Hunyuan workflow execution; already-submitted prompts are not modified.
