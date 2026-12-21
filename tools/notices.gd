extends SceneTree
func _initialize():
	var output = FileAccess.open("res://licenses/Godot.txt",FileAccess.WRITE)
	output.store_line(Engine.get_license_text())
	output.store_line("\nIncluded components\n")
	for item in Engine.get_copyright_info():
		output.store_line(item.name)
		for part in item.parts:
			for notice in part.copyright: output.store_line(notice)
			output.store_line(part.license)
	var license_info = Engine.get_license_info()
	for title in license_info:
		output.store_line("\n"+title+"\n")
		output.store_line(license_info[title])
	output.close()
	quit()
