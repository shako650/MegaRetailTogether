extends SceneTree

func _initialize():
	var file := FileAccess.open("res://build/windows/GODOT-LICENSES.txt",FileAccess.WRITE)
	if not file:
		quit(1)
		return
	file.store_line("This game uses the Godot Engine (https://godotengine.org/license).")
	file.store_line(Engine.get_license_text())
	for project in Engine.get_copyright_info():
		file.store_line("\n"+project.name)
		for part in project.parts:
			for line in part.copyright:
				file.store_line("  "+line)
			file.store_line("  License: "+part.license)
	var licenses := Engine.get_license_info()
	for key in licenses:
		file.store_line("\n"+key+"\n"+licenses[key])
	file.close()
	quit()
