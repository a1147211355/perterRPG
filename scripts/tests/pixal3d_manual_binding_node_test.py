"""Smoke test for the manual binding checkpoint behavior."""

from __future__ import annotations

import importlib.util
import pathlib
import sys


CUSTOM_NODE_DIR = pathlib.Path(
    r"C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Installs\ComfyUI\ComfyUI\custom_nodes\Pixal3D-ComfyUI"
)
COMFY_ROOT = CUSTOM_NODE_DIR.parents[1]
if str(COMFY_ROOT) not in sys.path:
    sys.path.insert(0, str(COMFY_ROOT))


def load_nodes_module():
    package_name = "pixal3d_manual_binding_test"
    spec = importlib.util.spec_from_file_location(
        package_name,
        CUSTOM_NODE_DIR / "__init__.py",
        submodule_search_locations=[str(CUSTOM_NODE_DIR)],
    )
    if spec is None or spec.loader is None:
        raise RuntimeError("Unable to load the Pixal3D custom node package")
    package = importlib.util.module_from_spec(spec)
    sys.modules[package_name] = package
    spec.loader.exec_module(package)
    return sys.modules[f"{package_name}.nodes"]


def main() -> None:
    nodes = load_nodes_module()
    result = nodes.Pixal3DManualBindingFinalize().finalize("", "通用 GLB", "")
    assert result["result"] == ("", "", "", "", "", "")
    assert "等待手动绑定" in result["ui"]["text"][0]
    print("PIXAL3D_MANUAL_BINDING_NODE_TEST_PASS checkpoint_only=True")


if __name__ == "__main__":
    main()
