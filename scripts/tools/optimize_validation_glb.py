"""Create conservative validation GLBs from very dense single-mesh sources.

This is a geometry/material validation pass. It keeps the source GLB untouched
and preserves embedded material images. Contract-bound authored LOD reduction
is delegated to the formal Blender QEM adapter; the legacy cluster reducer is
blocked for those assets.
"""

from __future__ import annotations

import argparse
import copy
import hashlib
import io
import json
import math
import pathlib
import struct
from dataclasses import dataclass

import numpy as np
from PIL import Image


GLB_MAGIC = b"glTF"
JSON_CHUNK = 0x4E4F534A
BIN_CHUNK = 0x004E4942

TYPE_COMPONENTS = {
    "SCALAR": 1,
    "VEC2": 2,
    "VEC3": 3,
    "VEC4": 4,
    "MAT2": 4,
    "MAT3": 9,
    "MAT4": 16,
}
COMPONENT_DTYPES = {
    5120: np.dtype("<i1"),
    5121: np.dtype("<u1"),
    5122: np.dtype("<i2"),
    5123: np.dtype("<u2"),
    5125: np.dtype("<u4"),
    5126: np.dtype("<f4"),
}


@dataclass
class SourceGlb:
    document: dict
    binary: bytes


TARGET_TRIANGLES = {
    "building": 60_000,
    "bridge": 40_000,
    "prop": 30_000,
    "vegetation": 30_000,
    "water": 24_000,
}


def read_glb(path: pathlib.Path) -> SourceGlb:
    raw = path.read_bytes()
    magic, version, declared_length = struct.unpack_from("<4sII", raw, 0)
    if magic != GLB_MAGIC or version != 2 or declared_length > len(raw):
        raise ValueError(f"invalid GLB header: {path.name}")
    cursor = 12
    document = None
    binary = b""
    while cursor + 8 <= len(raw):
        size, chunk_type = struct.unpack_from("<II", raw, cursor)
        cursor += 8
        chunk = raw[cursor : cursor + size]
        # GLB chunks are padded to 4-byte boundaries; skip the padding so the
        # next chunk header is read at the correct offset.
        cursor += size
        cursor = (cursor + 3) & ~3
        if chunk_type == JSON_CHUNK:
            document = json.loads(chunk.rstrip(b" \t\r\n\x00").decode("utf-8"))
        elif chunk_type == BIN_CHUNK:
            binary = chunk
    if not isinstance(document, dict):
        raise ValueError(f"missing JSON chunk: {path.name}")
    return SourceGlb(document, binary)


def accessor_array(source: SourceGlb, accessor_index: int) -> np.ndarray:
    accessor = source.document["accessors"][accessor_index]
    view = source.document["bufferViews"][accessor["bufferView"]]
    component_count = TYPE_COMPONENTS[accessor["type"]]
    dtype = COMPONENT_DTYPES[accessor["componentType"]]
    count = int(accessor["count"])
    item_bytes = dtype.itemsize * component_count
    stride = int(view.get("byteStride", item_bytes))
    offset = int(view.get("byteOffset", 0)) + int(accessor.get("byteOffset", 0))
    if stride == item_bytes:
        values = np.frombuffer(
            source.binary,
            dtype=dtype,
            count=count * component_count,
            offset=offset,
        )
        return values.reshape((count, component_count)).copy()
    values = np.ndarray(
        shape=(count, component_count),
        dtype=dtype,
        buffer=source.binary,
        offset=offset,
        strides=(stride, dtype.itemsize),
    )
    return values.copy()


def align4(size: int) -> int:
    return (size + 3) & ~3


def category_for(path: pathlib.Path) -> str:
    return path.name.split("_", 1)[0].lower()


def triangle_count(indices: np.ndarray, mode: int) -> int:
    if mode == 4:
        return int(indices.size // 3)
    if mode in (5, 6):
        return max(0, int(indices.size) - 2)
    return 0


def choose_cell_size(positions: np.ndarray, target_triangles: int) -> float:
    extents = np.ptp(positions, axis=0).astype(np.float64)
    extents = np.maximum(extents, 1e-6)
    target_vertices = max(256, target_triangles // 2)
    largest = float(np.max(extents))
    sorted_extents = np.sort(extents)
    if sorted_extents[0] / largest < 0.12:
        area = float(sorted_extents[1] * sorted_extents[2])
        return max(1e-6, math.sqrt(area / target_vertices))
    volume = float(extents[0] * extents[1] * extents[2])
    return max(1e-6, (volume / target_vertices) ** (1.0 / 3.0))


def cluster_mesh(
    positions: np.ndarray,
    normals: np.ndarray | None,
    uvs: np.ndarray | None,
    indices: np.ndarray,
    target_triangles: int,
) -> tuple[np.ndarray, np.ndarray | None, np.ndarray | None, np.ndarray, float]:
    minimum = positions.min(axis=0).astype(np.float64)
    maximum = positions.max(axis=0).astype(np.float64)
    largest = max(float(np.max(maximum - minimum)), 1e-6)
    cell_size = choose_cell_size(positions, target_triangles)

    best = None
    for _ in range(8):
        quantized = np.floor((positions.astype(np.float64) - minimum) / cell_size).astype(np.int64)
        base = int(np.max(quantized)) + 1
        ids = quantized[:, 0] + base * (quantized[:, 1] + base * quantized[:, 2])
        _, representatives, inverse = np.unique(ids, return_inverse=True, return_index=True)
        remapped = inverse[indices.reshape((-1, 3))]
        valid = (
            (remapped[:, 0] != remapped[:, 1])
            & (remapped[:, 0] != remapped[:, 2])
            & (remapped[:, 1] != remapped[:, 2])
        )
        remapped = remapped[valid]
        result = (
            int(remapped.shape[0]),
            positions,
            normals,
            uvs,
            remapped,
            inverse,
            representatives,
        )
        if best is None or abs(result[0] - target_triangles) < abs(best[0] - target_triangles):
            best = result
        if result[0] > target_triangles:
            cell_size *= 1.22
        elif result[0] < target_triangles * 0.55:
            cell_size /= 1.12
        else:
            break
        cell_size = min(max(cell_size, largest / 10000.0), largest)

    assert best is not None
    _, _, _, _, remapped, inverse, representatives = best
    counts = np.bincount(inverse, minlength=int(representatives.size)).astype(np.float64)
    reduced_positions = np.column_stack(
        [
            np.bincount(inverse, weights=positions[:, axis], minlength=representatives.size)
            / counts
            for axis in range(3)
        ]
    ).astype(np.float32)
    reduced_normals = None
    if normals is not None:
        reduced_normals = np.column_stack(
            [
                np.bincount(inverse, weights=normals[:, axis], minlength=representatives.size)
                / counts
                for axis in range(3)
            ]
        ).astype(np.float32)
        lengths = np.linalg.norm(reduced_normals, axis=1, keepdims=True)
        reduced_normals = reduced_normals / np.maximum(lengths, 1e-8)
    reduced_uvs = uvs[representatives].astype(np.float32) if uvs is not None else None
    return reduced_positions, reduced_normals, reduced_uvs, remapped.astype(np.uint32), cell_size


def make_buffer_view(payload: bytearray, data: bytes, target: int | None = None) -> int:
    while len(payload) % 4:
        payload.append(0)
    offset = len(payload)
    payload.extend(data)
    view = {"buffer": 0, "byteOffset": offset, "byteLength": len(data)}
    if target is not None:
        view["target"] = target
    return offset, view


def accessor_metadata(values: np.ndarray, buffer_view_index: int, component_type: int, kind: str) -> dict:
    record = {
        "bufferView": buffer_view_index,
        "componentType": component_type,
        "count": int(values.shape[0]),
        "type": kind,
    }
    if kind in ("VEC2", "VEC3", "VEC4"):
        record["min"] = values.min(axis=0).astype(float).tolist()
        record["max"] = values.max(axis=0).astype(float).tolist()
    return record


def build_glb(
    source: SourceGlb,
    positions,
    normals,
    uvs,
    indices,
    source_primitive,
    image_payloads: dict[int, tuple[bytes, str]] | None = None,
) -> bytes:
    payload = bytearray()
    buffer_views: list[dict] = []
    accessors: list[dict] = []

    def add_array(values: np.ndarray, component_type: int, kind: str, target: int) -> int:
        data = values.astype(COMPONENT_DTYPES[component_type], copy=False).tobytes(order="C")
        _, view = make_buffer_view(payload, data, target)
        buffer_views.append(view)
        index = len(accessors)
        accessors.append(accessor_metadata(values, len(buffer_views) - 1, component_type, kind))
        return index

    position_accessor = add_array(positions, 5126, "VEC3", 34962)
    normal_accessor = add_array(normals, 5126, "VEC3", 34962) if normals is not None else None
    uv_accessor = add_array(uvs, 5126, "VEC2", 34962) if uvs is not None else None
    index_accessor = add_array(indices.reshape(-1), 5125, "SCALAR", 34963)

    image_buffer_view_remap: dict[int, int] = {}
    image_payloads = image_payloads or {}
    for image_index, image in enumerate(source.document.get("images", [])):
        if "bufferView" not in image:
            continue
        old_view_index = int(image["bufferView"])
        old_view = source.document["bufferViews"][old_view_index]
        replacement = image_payloads.get(image_index)
        if replacement is None:
            start = int(old_view.get("byteOffset", 0))
            end = start + int(old_view["byteLength"])
            image_data = source.binary[start:end]
            mime_type = image.get("mimeType", "application/octet-stream")
        else:
            image_data, mime_type = replacement
        _, new_view = make_buffer_view(payload, image_data)
        new_view["mimeType"] = mime_type
        buffer_views.append(new_view)
        image_buffer_view_remap[old_view_index] = len(buffer_views) - 1

    primitive = {
        "attributes": {"POSITION": position_accessor},
        "indices": index_accessor,
        "mode": int(source_primitive.get("mode", 4)),
    }
    if normal_accessor is not None:
        primitive["attributes"]["NORMAL"] = normal_accessor
    if uv_accessor is not None:
        primitive["attributes"]["TEXCOORD_0"] = uv_accessor
    if "material" in source_primitive:
        primitive["material"] = int(source_primitive["material"])

    source_mesh = source.document.get("meshes", [{}])[0]
    source_node = source.document.get("nodes", [{}])[0]
    node = {key: copy.deepcopy(value) for key, value in source_node.items() if key != "mesh"}
    node["mesh"] = 0
    document = {
        "asset": {
            "version": "2.0",
            "generator": "Codex validation GLB material/LOD adapter",
        },
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [node],
        "meshes": [{"name": source_mesh.get("name", "GameReadyMesh"), "primitives": [primitive]}],
        "accessors": accessors,
        "bufferViews": buffer_views,
        "buffers": [{"byteLength": len(payload)}],
    }
    for key in ("materials", "textures", "samplers", "extensionsUsed", "extensionsRequired"):
        if key in source.document:
            document[key] = copy.deepcopy(source.document[key])
    if "images" in source.document:
        document["images"] = copy.deepcopy(source.document["images"])
        for image_index, image in enumerate(document["images"]):
            old = image.get("bufferView")
            if old is not None and int(old) in image_buffer_view_remap:
                image["bufferView"] = image_buffer_view_remap[int(old)]
            if image_index in image_payloads:
                image["mimeType"] = image_payloads[image_index][1]
    json_bytes = json.dumps(document, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    while len(json_bytes) % 4:
        json_bytes += b" "
    binary_bytes = bytes(payload)
    total_length = 12 + 8 + len(json_bytes) + 8 + len(binary_bytes)
    return b"".join(
        [
            struct.pack("<4sII", GLB_MAGIC, 2, total_length),
            struct.pack("<II", len(json_bytes), JSON_CHUNK),
            json_bytes,
            struct.pack("<II", len(binary_bytes), BIN_CHUNK),
            binary_bytes,
        ]
    )


def rewrite_glb_preserving_document(
    source: SourceGlb,
    image_payloads: dict[int, tuple[bytes, str]] | None = None,
) -> bytes:
    """Rewrite embedded images without rebuilding a rigged glTF document.

    The static validation writer intentionally rebuilds only a mesh primitive,
    which would drop skins, joint/weight accessors and animation channels.
    Character masters use this conservative path instead: every JSON object,
    accessor, skin, node and animation remains intact while buffer views are
    repacked and only explicitly resized embedded images are replaced.
    """
    document = copy.deepcopy(source.document)
    original_views = source.document.get("bufferViews", [])
    replacements: dict[int, tuple[bytes, str]] = {}
    for image_index, image in enumerate(source.document.get("images", [])):
        if image_index not in (image_payloads or {}) or "bufferView" not in image:
            continue
        replacements[int(image["bufferView"])] = (image_payloads[image_index][0], image_payloads[image_index][1])

    payload = bytearray()
    rewritten_views = document.get("bufferViews", [])
    for view_index, original_view in enumerate(original_views):
        while len(payload) % 4:
            payload.append(0)
        old_offset = int(original_view.get("byteOffset", 0))
        old_length = int(original_view.get("byteLength", 0))
        replacement = replacements.get(view_index)
        data = replacement[0] if replacement is not None else source.binary[old_offset : old_offset + old_length]
        rewritten_view = rewritten_views[view_index]
        rewritten_view["byteOffset"] = len(payload)
        rewritten_view["byteLength"] = len(data)
        payload.extend(data)

    for image_index, image in enumerate(document.get("images", [])):
        replacement = (image_payloads or {}).get(image_index)
        if replacement is not None:
            image["mimeType"] = replacement[1]
    buffers = document.get("buffers", [])
    if not buffers:
        document["buffers"] = [{"byteLength": len(payload)}]
    else:
        buffers[0]["byteLength"] = len(payload)

    json_bytes = json.dumps(document, separators=(",", ":"), ensure_ascii=False).encode("utf-8")
    while len(json_bytes) % 4:
        json_bytes += b" "
    binary_bytes = bytes(payload)
    total_length = 12 + 8 + len(json_bytes) + 8 + len(binary_bytes)
    return b"".join(
        [
            struct.pack("<4sII", GLB_MAGIC, 2, total_length),
            struct.pack("<II", len(json_bytes), JSON_CHUNK),
            json_bytes,
            struct.pack("<II", len(binary_bytes), BIN_CHUNK),
            binary_bytes,
        ]
    )


def optimize_one(
    input_path: pathlib.Path,
    output_path: pathlib.Path,
    target_triangles: int | None = None,
    image_payloads: dict[int, tuple[bytes, str]] | None = None,
    preserve_geometry: bool = False,
    material_policy: dict | None = None,
) -> dict:
    source = read_glb(input_path)
    material_gate = apply_material_policy(source, material_policy or {})
    meshes = source.document.get("meshes", [])
    if len(meshes) != 1 or len(meshes[0].get("primitives", [])) != 1:
        raise ValueError("only one-mesh/one-primitive sources are accepted in this pass")
    primitive = meshes[0]["primitives"][0]
    mode = int(primitive.get("mode", 4))
    if mode not in (4, 5, 6):
        raise ValueError(f"unsupported primitive mode {mode}")
    positions = accessor_array(source, int(primitive["attributes"]["POSITION"])).astype(np.float32)
    normals = None
    if "NORMAL" in primitive.get("attributes", {}):
        normals = accessor_array(source, int(primitive["attributes"]["NORMAL"])).astype(np.float32)
    uvs = None
    if "TEXCOORD_0" in primitive.get("attributes", {}):
        uvs = accessor_array(source, int(primitive["attributes"]["TEXCOORD_0"])).astype(np.float32)
    indices = accessor_array(source, int(primitive["indices"])).reshape(-1).astype(np.uint32)
    source_triangles = triangle_count(indices, mode)
    category = category_for(input_path)
    target = int(target_triangles) if target_triangles is not None else TARGET_TRIANGLES.get(category, 30_000)
    # A hero LOD0 may opt out of reduction entirely. This is intentionally an
    # explicit processor option, not a default: LOD0 visual fidelity must be
    # chosen per asset after review, while lower LODs still reduce independently.
    if preserve_geometry and mode == 4:
        reduced_positions = positions.copy()
        reduced_normals = normals.copy() if normals is not None else None
        reduced_uvs = uvs.copy() if uvs is not None else None
        reduced_indices = indices.reshape((-1, 3)).copy()
        cell_size = 0.0
        geometry_mode = "preserved_source_geometry"
    # Contract-bound non-metal assets must be simplified by the formal
    # topology-preserving Blender QEM adapter before this writer is called.
    # Never fall back to triangle sampling or vertex clustering for them.
    elif mode == 4 and material_policy and (bool(material_policy.get("non_metal", False)) or str(material_policy.get("metallic_policy", "")).lower() == "forced_zero") and target < source_triangles:
        raise ValueError("contract-bound LOD reduction requires blender_decimate_collapse_qem; destructive triangle/vertex selection is forbidden")
    elif mode == 4 and source_triangles <= 10_000:
        reduced_positions = positions.copy()
        reduced_normals = normals.copy() if normals is not None else None
        reduced_uvs = uvs.copy() if uvs is not None else None
        reduced_indices = indices.reshape((-1, 3)).copy()
        cell_size = 0.0
        geometry_mode = "preserved_small_static_mesh"
    else:
        # Compatibility reducer for legacy, uncontracted callers only. The
        # contract-bound path above rejects this branch and requires Blender
        # QEM, so TASK_094 never emits this geometry mode.
        reduced_positions, reduced_normals, reduced_uvs, reduced_indices, cell_size = cluster_mesh(
            positions, normals, uvs, indices, target
        )
        geometry_mode = "legacy_vertex_cluster_uncontracted"
    output_bytes = build_glb(
        source,
        reduced_positions,
        reduced_normals,
        reduced_uvs,
        reduced_indices,
        primitive,
        image_payloads=image_payloads,
    )
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_bytes(output_bytes)
    return {
        "input": input_path.name,
        "output": output_path.name,
        "category": category,
        "source_bytes": input_path.stat().st_size,
        "output_bytes": len(output_bytes),
        "source_sha256": hashlib.sha256(input_path.read_bytes()).hexdigest(),
        "output_sha256": hashlib.sha256(output_bytes).hexdigest(),
        "source_triangles": source_triangles,
        "output_triangles": int(reduced_indices.shape[0]),
        "source_vertices": int(positions.shape[0]),
        "output_vertices": int(reduced_positions.shape[0]),
        "target_triangles": target,
        "cluster_cell_size": cell_size,
        "geometry_mode": geometry_mode,
        "material_gate": material_gate,
        "status": "review_required" if category in ("vegetation", "water") else "pending_godot_validation",
    }


def texture_role(image: dict) -> str:
    text = f"{image.get('name', '')} {image.get('uri', '')}".lower()
    if any(token in text for token in ("metallic_roughness", "metallicroughness", "roughness_metallic", "_orm", "_rma")):
        return "orm" if any(token in text for token in ("_orm", "occlusion_roughness_metallic")) else ("rma" if "_rma" in text else "metallic_roughness")
    if any(token in text for token in ("emission", "emissive", "glow")):
        return "emission"
    if any(token in text for token in ("normal", "nrm", "bump")):
        return "normal"
    if any(token in text for token in ("height", "displacement")):
        return "height"
    if any(token in text for token in ("opacity", "alpha", "cutout", "transparent")):
        return "transparent_cutout" if any(token in text for token in ("cutout", "transparent")) else "opacity"
    if any(token in text for token in ("mask", "idmask", "material_mask")):
        return "mask"
    if any(token in text for token in ("rough", "gloss")):
        return "roughness"
    if any(token in text for token in ("metallic", "metal")):
        return "metallic"
    if any(token in text for token in ("ao", "occlusion")):
        return "ao"
    if any(token in text for token in ("basecolor", "base_color", "albedo", "diffuse", "color")):
        return "base_color"
    return "unknown"


def material_texture_bindings(document: dict) -> dict[int, set[str]]:
    """Resolve texture roles from glTF material bindings, never from filenames."""
    bindings: dict[int, set[str]] = {}
    textures = document.get("textures", [])
    for material in document.get("materials", []):
        pbr = material.get("pbrMetallicRoughness", {})
        for key, role in (("baseColorTexture", "base_color"), ("metallicRoughnessTexture", "metallic_roughness"), ("emissiveTexture", "emission"), ("occlusionTexture", "ao"),):
            texture = pbr.get(key)
            if not isinstance(texture, dict) or "index" not in texture:
                continue
            texture_index = int(texture["index"])
            if texture_index < 0 or texture_index >= len(textures):
                continue
            image_index = textures[texture_index].get("source")
            if image_index is not None:
                bindings.setdefault(int(image_index), set()).add(role)
        normal_texture = material.get("normalTexture")
        if isinstance(normal_texture, dict) and "index" in normal_texture:
            texture_index = int(normal_texture["index"])
            if 0 <= texture_index < len(textures):
                image_index = textures[texture_index].get("source")
                if image_index is not None:
                    bindings.setdefault(int(image_index), set()).add("normal")
    return bindings


def _clamp_float(value: float, lower: float = 0.0, upper: float = 1.0) -> float:
    return min(max(float(value), lower), upper)


def apply_material_policy(source: SourceGlb, material_policy: dict) -> dict:
    """Apply contract material semantics and return an auditable gate result."""
    if not material_policy:
        return {"status": "not_requested", "violations": [], "corrections": [], "materials": []}
    non_metal = bool(material_policy.get("non_metal", False)) or str(material_policy.get("metallic_policy", "")).lower() == "forced_zero"
    roughness_range = material_policy.get("roughness_range", [0.65, 0.9])
    specular_range = material_policy.get("specular_range", [0.0, 1.0])
    roughness_min = float(roughness_range[0]) if isinstance(roughness_range, list) and len(roughness_range) == 2 else 0.65
    roughness_max = float(roughness_range[1]) if isinstance(roughness_range, list) and len(roughness_range) == 2 else 0.9
    specular_min = float(specular_range[0]) if isinstance(specular_range, list) and len(specular_range) == 2 else 0.0
    specular_max = float(specular_range[1]) if isinstance(specular_range, list) and len(specular_range) == 2 else 1.0
    gate = {"status": "passed", "violations": [], "corrections": [], "materials": [], "policy": material_policy}
    for index, material in enumerate(source.document.get("materials", [])):
        pbr = material.setdefault("pbrMetallicRoughness", {})
        original_metallic = pbr.get("metallicFactor")
        original_roughness = pbr.get("roughnessFactor")
        extensions = material.setdefault("extensions", {})
        specular = extensions.setdefault("KHR_materials_specular", {})
        original_specular_factor = specular.get("specularFactor")
        original_specular_color = specular.get("specularColorFactor")
        material_record = {"material_index": index, "name": material.get("name", ""), "original": {"metallicFactor": original_metallic, "roughnessFactor": original_roughness, "specularFactor": original_specular_factor, "specularColorFactor": original_specular_color}}
        if non_metal:
            if original_metallic is None or float(original_metallic) != 0.0:
                gate["violations"].append({"code": "NONMETAL_METALLIC_FACTOR_INVALID", "material_index": index, "value": original_metallic})
            pbr["metallicFactor"] = 0.0
            if original_roughness is None or not (roughness_min <= float(original_roughness) <= roughness_max):
                gate["violations"].append({"code": "STONE_ROUGHNESS_FACTOR_INVALID", "material_index": index, "value": original_roughness})
            # Keep the scalar neutral so the packed G channel carries the
            # contract's effective roughness range.
            pbr["roughnessFactor"] = 1.0
            legal_specular = _clamp_float(0.35, specular_min, specular_max)
            color = original_specular_color if isinstance(original_specular_color, list) else [0.5, 0.5, 0.5]
            if not isinstance(color, list) or len(color) != 3 or any(float(value) < 0.0 or float(value) > 1.0 for value in color):
                gate["violations"].append({"code": "SPECULAR_COLOR_OUT_OF_RANGE", "material_index": index, "value": original_specular_color})
            specular["specularFactor"] = legal_specular
            specular["specularColorFactor"] = [0.5, 0.5, 0.5]
            gate["corrections"].append({"material_index": index, "metallicFactor": 0.0, "roughnessFactor": 1.0, "specularFactor": legal_specular, "specularColorFactor": [0.5, 0.5, 0.5]})
        material_record["corrected"] = {"metallicFactor": pbr.get("metallicFactor"), "roughnessFactor": pbr.get("roughnessFactor"), "specularFactor": specular.get("specularFactor"), "specularColorFactor": specular.get("specularColorFactor")}
        gate["materials"].append(material_record)
    if gate["violations"]:
        gate["status"] = "review_required"
    return gate


def optimize_embedded_images(
    source: SourceGlb,
    max_texture_size: int,
    quality: float,
    material_policy: dict | None = None,
) -> tuple[dict[int, tuple[bytes, str]], list[dict], list[dict]]:
    """Resize embedded images and keep PBR payloads Godot-compatible.

    Godot's glTF importer is reliable for embedded PNG PBR textures across the
    supported validation assets. Lossy WebP re-encoding can leave the imported
    StandardMaterial3D without albedo/normal/roughness textures, so processed
    GLBs keep embedded images as PNG instead of converting them to WebP.
    """
    payloads: dict[int, tuple[bytes, str]] = {}
    records: list[dict] = []
    warnings: list[dict] = []
    bindings = material_texture_bindings(source.document)
    non_metal = bool((material_policy or {}).get("non_metal", False)) or str((material_policy or {}).get("metallic_policy", "")).lower() == "forced_zero"
    roughness_range = (material_policy or {}).get("roughness_range", [0.65, 0.9])
    roughness_min = float(roughness_range[0]) if isinstance(roughness_range, list) and len(roughness_range) == 2 else 0.65
    roughness_max = float(roughness_range[1]) if isinstance(roughness_range, list) and len(roughness_range) == 2 else 0.9
    for image_index, image in enumerate(source.document.get("images", [])):
        if "bufferView" not in image:
            warnings.append({"image": image_index, "warning": "external_or_uri_image_not_reencoded"})
            continue
        view = source.document.get("bufferViews", [])[int(image["bufferView"])]
        start = int(view.get("byteOffset", 0))
        end = start + int(view["byteLength"])
        source_bytes = source.binary[start:end]
        try:
            source_image = Image.open(io.BytesIO(source_bytes))
            source_image.load()
        except Exception as exc:
            warnings.append({"image": image_index, "warning": "image_decode_failed", "message": repr(exc)})
            continue
        source_size = tuple(int(value) for value in source_image.size)
        target_image = source_image.copy()
        if max_texture_size > 0 and max(source_size) > max_texture_size:
            ratio = float(max_texture_size) / float(max(source_size))
            target_size = (
                max(1, int(round(source_size[0] * ratio))),
                max(1, int(round(source_size[1] * ratio))),
            )
            target_image = target_image.resize(target_size, Image.Resampling.LANCZOS)
        has_alpha = "A" in target_image.getbands()
        if has_alpha:
            target_image = target_image.convert("RGBA")
        elif target_image.mode not in ("RGB", "RGBA"):
            target_image = target_image.convert("RGB")
        bound_roles = bindings.get(image_index, set())
        role = "metallic_roughness" if "metallic_roughness" in bound_roles else (sorted(bound_roles)[0] if bound_roles else texture_role(image))
        role_source = "material_binding" if bound_roles else ("filename_suggestion" if role != "unknown" else "unknown")
        semantic_status = "resolved" if bound_roles else ("suggestion" if role != "unknown" else "review_required")
        channel_report = None
        if "metallic_roughness" in bound_roles:
            array = np.array(target_image.convert("RGBA" if has_alpha else "RGB"), dtype=np.uint8)
            before_roughness = array[:, :, 1].copy()
            before_metallic = array[:, :, 2].copy()
            if non_metal:
                roughness_min_byte = int(math.ceil(roughness_min * 255.0))
                roughness_max_byte = int(math.floor(roughness_max * 255.0))
                if roughness_max_byte < roughness_min_byte:
                    roughness_max_byte = roughness_min_byte
                array[:, :, 1] = np.clip(array[:, :, 1], roughness_min_byte, roughness_max_byte)
                array[:, :, 2] = 0
                target_image = Image.fromarray(array, mode="RGBA" if has_alpha else "RGB")
            channel_report = {
                "packing": {"roughness": "G", "metallic": "B"},
                "roughness_before": {"min": int(before_roughness.min()), "max": int(before_roughness.max()), "mean": float(before_roughness.mean()) / 255.0},
                "metallic_before": {"min": int(before_metallic.min()), "max": int(before_metallic.max()), "mean": float(before_metallic.mean()) / 255.0},
                "roughness_after": {"min": int(np.array(target_image)[:, :, 1].min()), "max": int(np.array(target_image)[:, :, 1].max()), "mean": float(np.array(target_image)[:, :, 1].mean()) / 255.0},
                "metallic_after": {"min": int(np.array(target_image)[:, :, 2].min()), "max": int(np.array(target_image)[:, :, 2].max()), "mean": float(np.array(target_image)[:, :, 2].mean()) / 255.0},
            }
            if non_metal and np.any(before_metallic > 0):
                warnings.append({"code": "NONMETAL_TEXTURE_METALLIC_CHANNEL_NONZERO", "image_index": image_index, "severity": "review_required", "message": "B channel contains metallic values; forced_zero policy corrected it"})
        encoded_stream = io.BytesIO()
        target_image.save(encoded_stream, format="PNG", optimize=True)
        encoded = encoded_stream.getvalue()
        source_mime = image.get("mimeType", "unknown")
        changed = source_mime != "image/png" or len(encoded) != len(source_bytes) or target_image.size != source_size
        if changed:
            payloads[image_index] = (encoded, "image/png")
        record = {
            "image_index": image_index,
            "name": image.get("name", "image_%d" % image_index),
            "role": role,
            "semantic_role": role,
            "role_source": role_source,
            "semantic_status": semantic_status,
            "color_space": "srgb" if role in ("base_color", "emission") else ("unknown" if role == "unknown" else "linear"),
            "normal_convention": "tangent_space_open_gl" if role == "normal" else "",
            "requires_lossless": role not in ("base_color", "emission"),
            "source_size": list(source_size),
            "output_size": list(target_image.size),
            "source_bytes": len(source_bytes),
            "output_bytes": len(encoded) if changed else len(source_bytes),
            "format_before": source_mime,
            "format_after": "image/png" if changed else source_mime,
            "changed": changed,
            "has_alpha": has_alpha,
        }
        if channel_report is not None:
            record["channel_packing"] = channel_report
        records.append(record)
        if semantic_status == "review_required":
            warnings.append({
                "code": "TEXTURE_ROLE_REVIEW_REQUIRED",
                "image_index": image_index,
                "severity": "review",
                "message": "embedded texture has no material binding and no registered semantic role",
            })
    return payloads, records, warnings


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input-dir", type=pathlib.Path, required=True)
    parser.add_argument("--output-dir", type=pathlib.Path, required=True)
    parser.add_argument("--report", type=pathlib.Path, required=True)
    parser.add_argument("--max-texture-size", type=int, default=0)
    parser.add_argument("--texture-quality", type=float, default=0.82)
    parser.add_argument("--skip-textures", action="store_true")
    args = parser.parse_args()
    records = []
    errors = []
    for input_path in sorted(args.input_dir.glob("*.glb")):
        output_path = args.output_dir / f"{input_path.stem}_game_ready_lod0.glb"
        try:
            print(f"OPTIMIZE {input_path.name}", flush=True)
            source = read_glb(input_path)
            image_payloads = {}
            texture_records = []
            texture_warnings = []
            if not args.skip_textures:
                image_payloads, texture_records, texture_warnings = optimize_embedded_images(
                    source,
                    args.max_texture_size,
                    args.texture_quality,
                )
            result = optimize_one(input_path, output_path, image_payloads=image_payloads)
            result["texture_records"] = texture_records
            result["texture_warnings"] = texture_warnings
            records.append(result)
            print(f"DONE {output_path.name} triangles={records[-1]['output_triangles']}", flush=True)
        except Exception as exc:  # keep the batch report actionable
            errors.append({"input": input_path.name, "error": repr(exc)})
            print(f"ERROR {input_path.name}: {exc}", flush=True)
    report = {
        "tool": "scripts/tools/optimize_validation_glb.py",
        "status": "completed" if not errors else "completed_with_errors",
        "input_dir": str(args.input_dir).replace("\\", "/"),
        "output_dir": str(args.output_dir).replace("\\", "/"),
        "max_texture_size": args.max_texture_size,
        "texture_quality": args.texture_quality,
        "records": records,
        "errors": errors,
        "notes": [
            "Source GLBs were read-only inputs and were not overwritten.",
            "Vegetation outputs are geometry-only reduction previews; they still require trunk/foliage split review.",
            "Water outputs are geometry-only reduction previews; runtime water surface, flow material, foam and collision remain separate work.",
        ],
    }
    args.report.parent.mkdir(parents=True, exist_ok=True)
    args.report.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"REPORT {args.report}", flush=True)


if __name__ == "__main__":
    main()
