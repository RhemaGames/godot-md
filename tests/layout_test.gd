extends SceneTree
## The editor's three layouts, above all Live: what's typed there is the same text as in the others. OUT=folder also saves
## a picture of each (needs a display).
const Live = preload("res://addons/godot_md/markdown_live.gd")
const Parser = preload("res://addons/godot_md/parser.gd")
const SIDE = 0
const TABS = 1
const LIVE = 2
const DOC = "# Title\n\nFirst **para**\ngoes on.\n\n\n- a\n- b\n\n  more b\n\n| A | B |\n| - | - |\n| 1 | 2 |\n\n![Road](p://road)\n\n```\ncode\n\nmore\n```\n\nSee [guide][g].\n\n[g]: https://example.com\n"
var fails := 0
var ed

func ok(what:String, cond:bool, detail = "") -> void:
	print("%s  %s  %s" % ["PASS" if cond else "FAIL", what, str(detail) if !cond else ""])
	if !cond: fails += 1

func frames(n := 3) -> void:
	for i in n: await process_frame

func settled() -> void:
	await create_timer(0.35).timeout
	await frames()

func at(path:String) -> Node:
	return ed.get_node("%" + path)

func blocks() -> Array:
	return at("Blocks").get_children().filter(func(c): return c.has_meta("source"))

func key(code:int, ctrl := false) -> void:
	var e = InputEventKey.new()
	e.keycode = code
	e.ctrl_pressed = ctrl
	e.pressed = true
	root.push_input(e)

func type(s:String) -> void:
	for c in s:
		var e = InputEventKey.new()
		e.pressed = true
		if c == "\n": e.keycode = KEY_ENTER
		else: e.unicode = c.unicode_at(0)
		root.push_input(e)

func _init():
	await process_frame
	root.size = Vector2i(1000, 800)
	# where blocks are: the lines of every block, and what's between them blank, for any text
	for md in [DOC, FileAccess.get_file_as_string("res://tests/sample.md"), "Setext\n===\n\ntext", "a\n***\nb", "> q\n> r\n\ns", "```\nopen\n\n", "[x]: https://a.b\n\n[x]", "\n\n  text", "[x]: https://a.b", "para\n| A | B |\n| - | - |\n| 1 | 2 |"]:
		var lines = md.split("\n")
		var end = 0
		var fine = true
		for s in Live.spans(md):
			fine = fine and s.from >= end and s.to > s.from and range(end, s.from).all(func(i): return lines[i].strip_edges() == "")
			end = s.to
		fine = fine and range(end, lines.size()).all(func(i): return lines[i].strip_edges() == "")
		ok("every line is in one block: " + md.left(12).c_escape(), fine, Live.spans(md).map(func(s): return [s.node.type, s.from, s.to]))

	ed = load("res://addons/godot_md/markdown_editor.tscn").instantiate()
	root.add_child(ed)
	ed.size = Vector2(900, 700)
	ed.markdown = DOC
	await frames()
	ok("side by side: both", at("Text").is_visible_in_tree() and at("Preview").is_visible_in_tree() and !at("Tabs").visible)
	ed.size.x = 400
	await frames()
	ok("too narrow for two: tabs", at("Tabs").visible and at("Text").visible and !at("PreviewScroll").visible and ed.layout == SIDE and at("Layout").selected == TABS)
	ok("...with the buttons on their own line", at("Buttons").get_parent() == at("Rows") and at("Buttons").size.y < 100, at("Buttons").size)
	at("PreviewTab").button_pressed = true
	at("PreviewTab").pressed.emit()
	ok("the Preview tab, where the buttons are off", at("PreviewScroll").visible and !at("Text").visible and at("Bold").disabled)
	at("WriteTab").button_pressed = true
	at("WriteTab").pressed.emit()
	ed.size.x = 900
	await frames()
	ok("wide again: side by side", at("Buttons").get_parent() == at("Row") and at("Buttons").get_index() == 1 and at("Layout").selected == SIDE and !at("Tabs").visible and at("PreviewScroll").visible and at("Text").visible and !at("Bold").disabled)
	var chose = []
	ed.layout_changed.connect(func(l): chose.append(l))
	at("Layout").item_selected.emit(LIVE)
	await frames()
	ok("the person can choose, and the app is told", chose == [LIVE] and at("Live").visible and !at("Panes").visible)
	ed.layout_choice = false
	ok("...or not", !at("Layout").visible)
	ed.layout_choice = true

	var b = blocks()
	ok("Live: a finished label for each block", b.size() == 7 and !at("Edit").visible, b.map(func(x): return x.get_parsed_text()))
	ok("...with no marks", b[0].get_parsed_text() == "Title" and b[1].get_parsed_text() == "First para goes on.")
	ok("...a link whose address is elsewhere works", "https://example.com" in b[6].text, b[6].text)
	ok("...and the text isn't changed", ed.markdown == DOC)
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	b[1].gui_input.emit(click)
	await frames()
	var e = at("Edit")
	ok("a click opens that block alone as text, in its place", e.visible and e.text == "First **para**\ngoes on." and e.get_index() == 1 and blocks().size() == 6 and e.has_focus(), [e.text, e.get_index()])
	type(" Yes")
	await frames()
	ok("typing changes the whole text at once", ed.markdown == DOC.replace("goes on.", "goes on. Yes"), ed.markdown)
	type("\n\nNew one")
	await settled()
	ok("a blank line starts another block", e.text == "New one" and blocks().size() == 7 and ed.markdown == DOC.replace("goes on.", "goes on. Yes\n\nNew one"), [e.text, ed.markdown])
	type("!")
	await frames()
	ok("...where the typing goes on", e.text == "New one!" and e.has_focus())
	key(KEY_HOME)
	key(KEY_BACKSPACE)
	await frames()
	ok("Backspace at its start joins the one before", e.text == "First **para**\ngoes on. YesNew one!" and e.get_caret_column() == 12, [e.text, e.get_caret_column()])
	key(KEY_Z, true)
	await frames()
	ok("undo goes back past it", ed.markdown.contains("Yes\n\nNew one!"), ed.markdown)
	for i in 40: key(KEY_Z, true)
	await frames()
	ok("...all the way", ed.markdown == DOC, ed.markdown)
	at("Live").edit(2, 0)
	key(KEY_UP)
	await frames()
	ok("Up goes to the block before", e.text == "# Title", e.text)
	key(KEY_DOWN)
	await frames()
	ok("Down to the one after", e.text.begins_with("First"), e.text)
	e.select_all()
	at("Bold").pressed.emit()
	await frames()
	ok("the buttons work on it", ed.markdown.contains("**First **para**\ngoes on.**"), ed.markdown)
	key(KEY_ESCAPE)
	await frames()
	ok("Escape finishes", !e.visible and blocks().size() == 7)
	blocks()[0].grab_focus()
	key(KEY_ENTER)
	await frames()
	ok("the keyboard opens a block too", e.visible and e.text == "# Title", e.text)
	ed.markdown = "Only"
	await frames()
	ok("setting the text closes it", !e.visible and blocks().size() == 1)
	ed.insert_image("p://road", "Road")
	ok("a picture with nothing open goes at the end", ed.markdown == "Only\n\n![Road](p://road)", ed.markdown)
	at("Live").finish()
	ed.markdown = ""
	await frames()
	ok("no text: a place to type", e.visible and e.text == "" and blocks().is_empty())
	ed.markdown = "```\na"
	await frames()
	at("Live").edit(1, 1)
	type("\n\nb")
	await settled()
	ok("a blank line in code stays in the code", e.text == "```\na\n\nb", e.text)
	ed.markdown = DOC
	for l in [SIDE, TABS, LIVE, SIDE]:
		ed.layout = l
		await frames()
	ok("changing layouts keeps the text", ed.markdown == DOC)

	var th = Theme.new()
	th.set_icon("bold", "MarkdownEditor", ImageTexture.create_from_image(Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)))
	ed.theme = th
	await frames()
	ok("icons from the theme; without one, the word", at("Bold").icon != null and at("Bold").text == "" and at("Italic").icon == null and at("Italic").text == "I")
	ok("every button has a name for screen readers", at("Buttons").get_children().all(func(x): return !(x is Button) or (x.accessibility_name != "" and x.tooltip_text != "")))

	var out = OS.get_environment("OUT")
	if out != "":
		RenderingServer.set_default_clear_color(Color("333333"))
		for l in 3:
			ed.layout = l
			if l == LIVE: at("Live").edit(2, 3)
			await frames(8)
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join("layout-%d.png" % l))
	print("SUMMARY  layouts: %d failed" % fails)
	quit(1 if fails else 0)
