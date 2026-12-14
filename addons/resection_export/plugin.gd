@tool
extends EditorPlugin

var exporter := ResectionExport.new()

func _enter_tree() -> void:
	add_export_plugin(exporter)

func _exit_tree() -> void:
	remove_export_plugin(exporter)

class ResectionExport extends EditorExportPlugin:
	const PRESET := "WCYMechanicsDeploy"
	const FEATURE := "resection_standalone"

	func _get_name() -> String:
		return "AndroidResection"

	func _is_resection() -> bool:
		var preset := get_export_preset()
		return preset != null and preset.get_preset_name() == PRESET

	func _get_export_features(_platform: EditorExportPlatform, _debug: bool) -> PackedStringArray:
		if _is_resection() and FEATURE not in get_export_preset().get_custom_features().split(","):
			return PackedStringArray([FEATURE])
		return PackedStringArray()

	func _export_file(path: String, _type: String, _features: PackedStringArray) -> void:
		# Respect the editor's resource selection. Only filter when it reverts to "Export all".
		if not _is_resection() or get_export_preset().get_export_filter() != EditorExportPreset.EXPORT_ALL_RESOURCES:
			return
		if path in ["res://lessons/resection/two_point_resection.tscn", "res://shared/ui.gd", "res://icon.svg"]:
			return
		if path.begins_with("res://lessons/resection/scripts/") and path.ends_with(".gd"):
			return
		skip()
