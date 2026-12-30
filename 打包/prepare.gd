extends SceneTree
func _init():
	var root=ProjectSettings.globalize_path("res://../打包/")
	var icons=root+"Jianghu.iconset/"
	DirAccess.make_dir_recursive_absolute(icons)
	var svg=FileAccess.get_file_as_string(root+"mark.svg")
	for dim in [16,32,128,256,512]:
		for factor in [1,2]:
			var pixels=dim*factor
			var icon=Image.new()
			if icon.load_svg_from_string(svg,1.)!=OK:quit(1);return
			icon.resize(pixels,pixels,Image.INTERPOLATE_LANCZOS)
			if icon.save_png(icons+"icon_%dx%d%s.png"%[dim,dim,"@2x" if factor==2 else ""])!=OK:quit(2);return
	var notice=FileAccess.open(root+"Engine-notices.txt",FileAccess.WRITE)
	notice.store_line("Bundled runtime: Godot Engine "+str(Engine.get_version_info()))
	notice.store_line(Engine.get_license_text())
	for lib in Engine.get_copyright_info():
		notice.store_line(str(lib.name))
		for part in lib.parts:
			notice.store_line("  "+str(part.files))
			notice.store_line("  "+str(part.copyright))
			notice.store_line("  "+str(part.license))
	var licenses=Engine.get_license_info()
	for key in licenses:
		notice.store_line("\n"+str(key)+"\n\n"+licenses[key])
	notice.close()
	print("Generated application icon and runtime notices.")
	quit()
