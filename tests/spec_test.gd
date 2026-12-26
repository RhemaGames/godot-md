extends SceneTree
## The official CommonMark 0.31.2 and GitHub 0.29 examples, through a test-only HTML output.
const Parser = preload("res://addons/godot_md/parser.gd")
const Html = preload("res://tests/html.gd")

func _init():
	var show = int(OS.get_environment("SHOW"))
	var bad = 0
	var names = {}
	for f in ["commonmark-0.31.2", "gfm-0.29"]:
		var gfm = f.begins_with("gfm")
		var all = JSON.parse_string(FileAccess.get_file_as_string("res://tests/spec/%s.json" % f))
		var ok = 0
		Html.flat_strong = gfm
		for e in all:
			var p = Parser.new()
			p.github = gfm and e.ext != ""
			var got = Html.html(p.parse(e.markdown), gfm and e.ext == "tagfilter")
			if got.strip_edges() == e.html.strip_edges():
				ok += 1
				continue
			names[f] = names.get(f, []) + [int(e.example)]
			if show > 0:
				show -= 1
				print("--- %s %d %s\n%s\nWANT %s\nGOT  %s" % [f, e.example, e.section, e.markdown.c_escape(), e.html.c_escape(), got.c_escape()])
		print("%s  %s: %d of %d" % ["PASS" if ok == all.size() else "FAIL", f, ok, all.size()])
		bad += all.size() - ok
	if bad: print(names)
	print("SUMMARY  spec: %d failed" % bad)
	quit(1 if bad else 0)
