extends SceneTree
## BBCode output, the viewer and the editor. OUT=folder also saves a picture (needs a display).
const Bbcode = preload("res://addons/godot_md/bbcode.gd")
const Parser = preload("res://addons/godot_md/parser.gd")
var fails := 0

func ok(what:String, cond:bool, detail = "") -> void:
	print("%s  %s  %s" % ["PASS" if cond else "FAIL", what, detail if !cond else ""])
	if !cond: fails += 1

func _init():
	await process_frame
	var bb = func(s): return Bbcode.from_markdown(s)
	ok("BBCode in the text stays text", bb.call("[b]x[/b]") == "[lb]b]x[lb]/b]", bb.call("[b]x[/b]"))
	ok("raw HTML is text", bb.call("a <b>x</b>") == "a <b>x</b>", bb.call("a <b>x</b>"))
	ok("an address can't close its tag", !bb.call("[x](</a][b]>)").contains("][b]"), bb.call("[x](</a][b]>)"))
	var boxes = bb.call("> q\n\n```\nc\n```\n\n| a |\n| - |\n| b |")
	ok("no cell is left to the theme's own border", boxes.count("[cell") == boxes.count("border="), boxes)
	var label = load("res://addons/godot_md/markdown_label.tscn").instantiate()
	root.add_child(label)
	label.markdown = "**bold** [b]plain[/b] <i>x</i> [go](https://example.com)"
	await process_frame
	await process_frame
	ok("what's shown", label.get_parsed_text() == "bold [b]plain[/b] <i>x</i> go", label.get_parsed_text())
	var th_far = Theme.new()
	th_far.set_constant("h2", "MarkdownLabel", 25)
	th_far.set_constant("h3", "MarkdownLabel", 21)
	th_far.set_type_variation("Far", "RichTextLabel")
	th_far.set_constant("h2", "Far", 38)
	label.theme = th_far
	label.theme_type_variation = "Far"
	label.markdown = "## Big\n\n### Less"
	await process_frame
	await process_frame
	ok("a type variation's sizes go first, the rest stay", "font_size=38" in label.text and "font_size=21" in label.text, label.text)
	label.theme_type_variation = ""
	label.theme = null
	var clicked = []
	label.link_clicked.connect(func(u): clicked.append(u))
	label.meta_clicked.emit("https://example.com")
	ok("a link tells the app", clicked == ["https://example.com"])
	label.markdown = "![A road](p://road) ![Gone](p://none)"
	await process_frame
	await process_frame
	ok("without a loader, descriptions", label.get_parsed_text() == "A road Gone", label.get_parsed_text())
	var asked = []
	var later = []
	label.image_loader = func(url, done):
		asked.append(url)
		if url == "p://road": later.append(done)
		else: done.call(null)
	await process_frame
	await process_frame
	ok("each picture is asked for once", asked == ["p://road", "p://none"], str(asked))
	var im = Image.create(120, 40, false, Image.FORMAT_RGB8)
	im.fill(Color.DARK_CYAN)
	later[0].call(ImageTexture.create_from_image(im))
	await process_frame
	await process_frame
	ok("a picture that comes later is shown", label.text.contains("[img]") and !label.get_parsed_text().contains("A road") and label.get_content_height() >= 40, label.text)
	ok("and isn't asked for again", asked.size() == 2)
	label.image_loader = Callable()
	label.size = Vector2(400, 100)
	label.markdown = "# Big\n\nsmall"
	for i in 3: await process_frame
	ok("a heading is bigger", label.get_content_height() > 70, str(label.get_content_height()))
	var th2 = Theme.new()
	th2.set_constant("h1", "MarkdownLabel", 60)
	label.theme = th2
	for i in 3: await process_frame
	ok("its size comes from the theme", label.text.contains("[font_size=60]"), label.text)
	for md in ["- " + "word ".repeat(60), "- a\n  - b\n    1. " + "word ".repeat(60), "> " + "word ".repeat(60), "para " + "word ".repeat(60)]:
		label.markdown = md
		for i in 3: await process_frame
		ok("nothing past the edge: " + md.left(8).c_escape(), label.get_content_width() <= 400, str(label.get_content_width()))
	label.queue_free()

	var ed = load("res://addons/godot_md/markdown_editor.tscn").instantiate()
	root.add_child(ed)
	var t = ed.get_node("%Text")
	var press = func(b): ed.get_node("%" + b).pressed.emit()
	var seen = []
	ed.changed.connect(func(m): seen.append(m))
	ed.markdown = "hello"
	t.select_all(); press.call("Bold")
	await process_frame
	ok("bold", ed.markdown == "**hello**", ed.markdown)
	ok("changed is told", !seen.is_empty() and seen[-1] == "**hello**", str(seen))
	t.select_all(); press.call("Bold")
	ok("and off", ed.markdown == "hello", ed.markdown)
	ed.markdown = "a\nb"
	t.select_all(); press.call("Numbers")
	ok("numbers", ed.markdown == "1. a\n2. b", ed.markdown)
	t.select_all(); press.call("Numbers")
	ok("and off again", ed.markdown == "a\nb", ed.markdown)
	t.select_all(); press.call("Tasks")
	ok("tasks", ed.markdown == "- [ ] a\n- [ ] b", ed.markdown)
	ed.markdown = ""
	press.call("Heading")
	ok("a heading with nothing selected", ed.markdown == "## ", ed.markdown)
	var wanted = [0]
	ed.image_requested.connect(func(): wanted[0] += 1)
	press.call("Image")
	ed.markdown = ""
	ed.insert_image("p://my road", "A [road]")
	var img = Parser.new().parse(ed.markdown).children[0].children[0]
	ed.markdown = ""
	ed.insert_link("p://a b", "A [clip]")
	var lk = Parser.new().parse(ed.markdown).children[0].children[0]
	ok("a link is put in", lk.type == "link" and lk.data.url == "p://a b" and lk.plain_text() == "A [clip]", ed.markdown)
	ed.markdown = ""
	ed.insert_image("p://my road", "A [road]")
	ok("a picture is asked for, then put in", wanted[0] == 1 and img.type == "image" and img.data.url == "p://my road" and img.plain_text() == "A [road]", ed.markdown)
	await create_timer(0.4).timeout
	ok("the preview follows", ed.get_node("%Preview").get_parsed_text() == "A [road]", ed.get_node("%Preview").get_parsed_text())

	var lb = load("res://addons/godot_md/markdown_label.tscn").instantiate()
	lb.custom_minimum_size.x = 200
	lb.size.x = 200
	root.add_child(lb)
	lb.markdown = "one\ntwo"
	await process_frame
	await process_frame
	ok("a line end is a space", lb.get_parsed_text() == "one two", lb.get_parsed_text())
	lb.line_breaks = true
	await process_frame
	await process_frame
	ok("...or a new line, if asked for", lb.get_parsed_text() == "one\ntwo", lb.get_parsed_text())
	lb.image_loader = func(url, done): done.call(ImageTexture.create_from_image(Image.create_empty(900 if url == "wide" else 40, 90, false, Image.FORMAT_RGB8)))
	lb.markdown = "![a](wide)\n\n![b](small)"
	for i in 6: await process_frame
	ok("a wide picture is made to fit, a small one isn't stretched", lb.text.count("width=200") == 1 and lb.text.count("[img") == 2 and lb.size.x == 200, lb.text)
	lb.custom_minimum_size.x = 300
	lb.size.x = 300
	for i in 6: await process_frame
	ok("...again when the label gets wider", lb.text.count("width=300") == 1, lb.text)

	var long = FileAccess.get_file_as_string("res://tests/sample.md").repeat(40)
	var at = Time.get_ticks_msec()
	Parser.new().parse(long)
	print("INFO  %d KB parsed in %d ms" % [long.length() / 1024, Time.get_ticks_msec() - at])
	at = Time.get_ticks_msec()
	for s in ["*a ".repeat(4000), "[".repeat(4000), "> ".repeat(300) + "x", "`".repeat(3000) + "a", "**a *b ".repeat(1500), "![[]()".repeat(1500), "|a".repeat(500) + "\n" + "|-".repeat(500)]:
		Parser.new().parse(s)
	ok("hostile text doesn't hang it", Time.get_ticks_msec() - at < 6000, "%d ms" % (Time.get_ticks_msec() - at))
	print("INFO  hostile text took %d ms" % (Time.get_ticks_msec() - at))

	var out = OS.get_environment("OUT")
	if out != "":
		root.size = Vector2i(800, 1250)
		RenderingServer.set_default_clear_color(Color.WHITE)
		var th = Theme.new()
		th.set_color("default_color", "RichTextLabel", Color("13211f"))
		ed.theme = th
		ed.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
		ed.get_node("%Text").hide()
		ed.image_loader = func(url, done): done.call(ImageTexture.create_from_image(im) if url.ends_with("road") else null)
		ed.markdown = FileAccess.get_file_as_string("res://tests/sample.md")
		for i in 10: await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("editor.png"))
	print("SUMMARY  parts: %d failed" % fails)
	quit(1 if fails else 0)
