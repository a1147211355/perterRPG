# TASK_058 - Repair the active Pixal3D workflow Preview3D links

Status: In progress
Created: 2026-08-01

## Goal

Make the workflow currently loaded by Comfy Desktop feed Preview3D from the
dedicated managed-resource reference outputs instead of absolute export paths.

## Finding

The desktop application is currently running ComfyUI on port 8190. Its loaded
workflow is the older saved copy under ComfyUI user workflows. The active graph
connects:

- geometry `preview_glb` to the raw Preview3D node;
- export `glb_path` to the textured Preview3D node;
- GameReady `game_glb` and `collision_glb` to their Preview3D nodes.

Those outputs intentionally remain absolute filesystem paths for export and
package consumers. Preview3D needs `preview_ref` or
`game_preview_ref`/`collision_preview_ref`, which are annotated relative
references such as `folder/model.glb [input]`.

## Scope

- Synchronize the active saved workflow with the project workflow's preview
  output links.
- Preserve the absolute path outputs for GameReady, package index, and export
  tools.
- Reload the corrected workflow in the actual 8190 desktop session.
- Verify the new output slots and the final Preview3D request path.

## Acceptance criteria

1. Raw Preview3D uses ImageToGeometry output slot 2 (`preview_ref`).
2. Textured Preview3D uses ExportGLB output slot 1 (`preview_ref`).
3. GameReady Preview3D nodes use output slots 4 and 5.
4. The 8190 session receives annotated references after the next run.
5. The Preview3D panes show the existing generated model rather than only the
   grid or a path error.

## Risk

The currently running older workflow may finish with the old connections. It
does not change the corrected workflow; one fresh run is required after the
workflow is reloaded.
