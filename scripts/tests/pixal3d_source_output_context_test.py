"""Runtime checks for Pixal3D source-image path recovery and version allocation."""

from __future__ import annotations

import importlib.util
import pathlib
import sys
import tempfile


CUSTOM_NODE_DIR = pathlib.Path(
    r"C:\Users\peter\AppData\Local\Comfy-Desktop\ComfyUI-Installs\ComfyUI\ComfyUI\custom_nodes\Pixal3D-ComfyUI"
)
COMFY_ROOT = CUSTOM_NODE_DIR.parents[1]
if str(COMFY_ROOT) not in sys.path:
    sys.path.insert(0, str(COMFY_ROOT))


def load_nodes_module():
    package_name = "pixal3d_source_output_test"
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
    prompt = {
        "4": {
            "class_type": "Pixal3DGameInput",
            "inputs": {"source_image": ["2", 0]},
        },
        "2": {
            "class_type": "LoadImage",
            "inputs": {"image": "hero (1).png"},
        },
    }
    with tempfile.TemporaryDirectory(prefix="pixal3d_source_context_") as temporary:
        root = pathlib.Path(temporary)
        source = root / "hero.png"
        source.write_bytes(b"source-image")
        first = nodes._allocate_source_output_context(prompt, "4", str(root))
        second = nodes._allocate_source_output_context(prompt, "4", str(root))
        assert first["source_image_path"] == str(source.resolve())
        assert first["version_label"] == "hero"
        assert second["version_label"] == "hero_v2"
        assert pathlib.Path(first["output_directory"]).is_dir()
        assert pathlib.Path(second["output_directory"]).is_dir()
    print("PIXAL3D_SOURCE_OUTPUT_CONTEXT_TEST_PASS versions=hero,hero_v2")


if __name__ == "__main__":
    main()
