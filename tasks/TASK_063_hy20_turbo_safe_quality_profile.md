# TASK_063: Hunyuan3D 2.0 Turbo Safe Quality Profile

## Goal

Raise the Hunyuan3D 2.0 Turbo quality controls while keeping the local RTX 3060 12 GB workflow within the memory profile already proven to run successfully.

## Scope

- Stored workflow: `C:/Users/peter/AppData/Roaming/3DGenStudio/data/assets/workflows/gen_mesh_only_with_hy20_1785572505402_997361171.json`
- Model: `hunyuan3d-dit-v2-0-turbo-fp16.safetensors`
- Standard Turbo mode: `is_mini_turbo: false`

## Final parameters

- `steps`: `100`
- `guidance_scale`: `7.5`
- Scheduler: `ConsistencyFlowMatchEulerDiscreteScheduler`
- Generation `force_offload`: `true`
- VAE decode `force_offload`: `true`
- `octree_resolution`: `512`
- `num_chunks`: `256000`
- `max_facenum`: `1000000`

## Memory rationale

The recent standard Turbo run on the RTX 3060 12 GB reported a PyTorch peak allocated value of about 4.69 GB with no out-of-memory error. Increasing steps changes runtime much more than peak activation memory; Guidance 7.5 is retained as a higher-quality setting without increasing geometry resolution or decode chunk size. The existing offload and chunking safeguards remain enabled.

## Persistence and acceptance

- The values are written to the stored workflow JSON, not only to a temporary UI state.
- The application startup path reads existing workflow files and does not overwrite them during normal startup.
- The workflow JSON parses successfully and contains the expected Turbo model, 100 steps, Guidance 7.5, and memory safeguards.
