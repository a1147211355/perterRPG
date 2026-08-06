extends SceneTree

const TEXTURE_PROCESSOR_SCRIPT := preload("res://addons/mmorpg_world_editor/asset_processor/asset_texture_processor.gd")

var failures: Array[String] = []
var test_root := "user://task105_texture_semantics_headless"

func _init() -> void:
	_run()

func _run() -> void:
	_remove_tree(test_root)
	var source_directory := test_root.path_join("source")
	var output_directory := test_root.path_join("output")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(source_directory))
	var processor: RefCounted = TEXTURE_PROCESSOR_SCRIPT.new()
	var normal_path := _make_fixture(source_directory, "fixture_normal.png", Color(0.5, 0.5, 1.0, 1.0))
	var base_color_path := _make_fixture(source_directory, "fixture_base_color.png", Color(0.8, 0.32, 0.12, 1.0))
	var contract_path := _make_fixture(source_directory, "fixture_contract.png", Color(0.2, 0.7, 0.36, 1.0))
	var unknown_path := _make_fixture(source_directory, "fixture_mystery.png", Color(0.4, 0.4, 0.4, 1.0))

	var normal_result: Dictionary = processor.process_file(normal_path, output_directory, "prop", 64, "webp", {
		"semantic_role": "normal",
		"role_source": "contract",
		"role_confidence": "explicit",
	})
	_expect(bool(normal_result.get("ok", false)), "normal fixture did not process")
	_expect(str(normal_result.get("role", "")) == "normal", "normal role was not preserved")
	_expect(str(normal_result.get("format_after", "")) == "image/png", "normal WebP request was not blocked to PNG")
	_expect(not bool(normal_result.get("lossy", true)), "normal texture was marked lossy")
	_expect(str(normal_result.get("color_space", "")) == "linear", "normal texture color space is not linear")

	var base_result: Dictionary = processor.process_file(base_color_path, output_directory, "prop", 64, "webp", {
		"semantic_role": "base_color",
		"role_source": "contract",
		"role_confidence": "explicit",
	})
	_expect(bool(base_result.get("ok", false)), "base color fixture did not process")
	_expect(str(base_result.get("format_after", "")) == "image/webp", "explicit Base Color WebP request was not honored")
	_expect(bool(base_result.get("lossy", false)), "Base Color WebP was not marked lossy")
	_expect(str(base_result.get("status", "")) == "review_required", "Base Color WebP did not require visual review")
	_expect(str(base_result.get("color_space", "")) == "srgb", "Base Color color space is not sRGB")

	var contract_batch: Dictionary = processor.process_files([{
		"path": contract_path,
		"name": "fixture_contract",
		"relative_path": "fixture_contract.png",
		"role": "unknown",
	}], output_directory, "prop", 64, {
		"texture_semantics": [{"path": "fixture_contract.png", "role": "roughness"}],
	})
	_expect(bool(contract_batch.get("ok", false)), "contract semantic batch failed: %s" % str(contract_batch.get("errors", [])))
	var contract_records: Array = contract_batch.get("records", [])
	_expect(contract_records.size() == 1, "contract semantic batch record count mismatch")
	if contract_records.size() == 1:
		var contract_record: Dictionary = contract_records[0]
		_expect(str(contract_record.get("role", "")) == "roughness", "contract role did not override filename fallback")
		_expect(str(contract_record.get("format_after", "")) == "image/png", "roughness contract output is not PNG")
		_expect(str(contract_record.get("role_source", "")) == "contract", "contract role source was not recorded")

	var unknown_result: Dictionary = processor.process_file(unknown_path, output_directory, "prop")
	_expect(bool(unknown_result.get("ok", false)), "unknown fixture should emit a reviewable lossless copy")
	_expect(str(unknown_result.get("status", "")) == "review_required", "unknown semantic did not require review")
	_expect(str(unknown_result.get("format_after", "")) == "image/png", "unknown semantic did not use lossless PNG")
	_expect(not bool(unknown_result.get("lossy", true)), "unknown semantic was marked lossy")

	print("asset_processor_texture_semantics_headless_test normal=%s base=%s contract=%s unknown=%s failures=%d" % [
		str(normal_result.get("format_after", "")),
		str(base_result.get("format_after", "")),
		str(contract_records[0].get("role", "")) if contract_records.size() == 1 else "missing",
		str(unknown_result.get("status", "")),
		failures.size(),
	])
	for failure in failures:
		push_error(failure)
	_remove_tree(test_root)
	quit(1 if not failures.is_empty() else 0)

func _make_fixture(directory: String, file_name: String, color: Color) -> String:
	var path := directory.path_join(file_name)
	var image := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	image.fill(color)
	var error := image.save_png(ProjectSettings.globalize_path(path))
	_expect(error == OK, "unable to write fixture: %s" % path)
	return path

func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _remove_tree(path: String) -> void:
	var global_path := ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(global_path):
		return
	var directory := DirAccess.open(global_path)
	if directory == null:
		return
	directory.list_dir_begin()
	var entry := directory.get_next()
	while entry != "":
		if not entry.begins_with("."):
			var child := global_path.path_join(entry)
			if directory.current_is_dir():
				_remove_tree(path.path_join(entry))
			else:
				DirAccess.remove_absolute(child)
		entry = directory.get_next()
	directory.list_dir_end()
	DirAccess.remove_absolute(global_path)
