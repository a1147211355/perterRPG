# TASK_057 - Fix Preview3D resource references

Status: Complete
Created: 2026-08-01

## Goal

Make the Pixal3D Preview3D nodes display generated GLB files reliably in the
current ComfyUI frontend, including files stored in nested source-image output
folders.

## Background and root cause

The generated GLB files are valid and the ComfyUI `/view` endpoint can read
them. The Preview3D frontend does not consume a prebuilt `api/view?...` string
from the node output. It expects a relative resource path with a ComfyUI
resource annotation such as `folder/model.glb [input]`, then constructs the
`/view` URL itself. Returning the query URL causes the frontend to treat the
whole query as a filename, so the preview remains an empty grid.

## Scope

- Update the installed Pixal3D custom-node preview-reference helper.
- Keep absolute filesystem paths available for export, package index, and
  metadata outputs.
- Return annotated relative references only for Preview3D-facing outputs.
- Keep the main and append workflows connected to the dedicated preview_ref
  outputs.
- Add contract coverage for the new reference format.

## Files

- `C:/Users/peter/AppData/Local/Comfy-Desktop/ComfyUI-Installs/ComfyUI/ComfyUI/custom_nodes/Pixal3D-ComfyUI/nodes.py`
- `scripts/tests/pixal3d_workflow_contract_test.py`
- `PROJECT_STATUS.md`

## Verification

- Run the project Pixal3D workflow contract test.
- Compile the installed custom node with the ComfyUI virtual environment.
- Resolve an existing generated GLB into an annotated reference and verify its
  `/view` resource is still HTTP 200.
- Restart the Comfy Desktop ComfyUI service on port 8189 only, then verify the
  node inventory and the corrected preview-reference behavior.

## Acceptance criteria

1. Preview3D outputs use `relative/path.glb [input|output|temp]`.
2. Existing generated GLBs remain readable and export paths remain absolute.
3. The actual ComfyUI service used by the desktop app loads the updated node.
4. Contract and syntax checks pass.
5. Re-running the current workflow makes the raw, textured, and GameReady
   Preview3D nodes display the model instead of an empty grid.

## Risks

- The existing completed workflow history contains the old reference strings;
  the workflow must be run once after the service restart to refresh those node
  outputs.
- Character assets intentionally have no collision preview; this task does not
  change collision policy.
