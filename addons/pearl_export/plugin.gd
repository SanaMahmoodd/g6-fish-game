@tool
extends EditorPlugin

class OceanModelExport extends EditorExportPlugin:
	const MODEL := "res://ai/models/Qwen_Qwen3-1.7B-Q4_K_M.gguf"

	func _get_name() -> String:
		return "PearlQuestOceanModel"

	func _export_begin(features: PackedStringArray, _debug: bool, _path: String, _flags: int) -> void:
		if not ("windows" in features or "macos" in features or "linux" in features):
			return
		var model := FileAccess.open(MODEL, FileAccess.READ)
		if model == null or model.get_buffer(4).get_string_from_ascii() != "GGUF":
			push_error("Ocean Guide export error. Missing or invalid GGUF file at " + MODEL)
			return
		model.close()
		# Native inference needs a regular file. Copy it before Godot signs and zips the app.
		var target := "Contents/Resources/ai/models" if "macos" in features else "ai/models"
		add_shared_object(MODEL, PackedStringArray(), target)

var ocean_export: OceanModelExport

func _enter_tree() -> void:
	ocean_export = OceanModelExport.new()
	add_export_plugin(ocean_export)

func _exit_tree() -> void:
	remove_export_plugin(ocean_export)
	ocean_export = null
