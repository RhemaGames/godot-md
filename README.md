# Godot MD

Markdown for Godot 4.6, in GDScript: a parser, a viewer and an editor. It follows CommonMark 0.31.2, with GitHub's
tables, task lists, strikethrough and autolinks, and passes every example of both specs (652 and 672).

## Install

Copy `addons/godot_md` into your project's `addons` folder. There's nothing to turn on.

## Show Markdown

Instantiate `addons/godot_md/markdown_label.tscn` and set its text:

```gdscript
$MarkdownLabel.markdown = "# Hello\n\nThis is **bold**."
$MarkdownLabel.link_clicked.connect(func(url): OS.shell_open(url))
```

A clicked link only emits a signal. Check the address before you open it, since `OS.shell_open` also opens files.

Pictures are shown only if you provide them, so your app decides what may load:

```gdscript
$MarkdownLabel.image_loader = func(url:String, done:Callable):
	done.call(my_pictures.get(url))  # a Texture2D, now or later; null shows the description
```

A picture wider than the label is made to fit it. With `line_breaks` on, each line end inside a paragraph is shown as a new
line, as in GitHub's comments; the editor has the same setting for its preview.

## Edit Markdown

Instantiate `addons/godot_md/markdown_editor.tscn`. Read or set `markdown`, and listen to `changed`. Its picture button
emits `image_requested`: let the person choose a picture, store it, then call `insert_image(url, description)`. For other files, `insert_link(url, text)` does the same.

It has three layouts, over the same text:

- **Side by side**: the text and its preview. Narrower than `narrow` pixels, it changes to tabs by itself.
- **Tabs**: Write or Preview.
- **Live**: every block is shown finished, tables and pictures too, and only the one being edited is text. A click, or
  Enter with the keyboard, opens a block; a blank line starts the next one; Escape finishes. A selection stays inside
  one block.

Set the one to start with in `layout`. The person can choose another, and `layout_changed` tells you which; turn
`layout_choice` off to decide it yourself. `pictures` off takes the picture button away.

## Style

Set these in your theme, on the type `MarkdownLabel`:

- Colors: `link`, `quote`, `code`, `line`
- Constants, for heading sizes: `h1` to `h6`

For a label that looks different, set the same names on a type variation of `RichTextLabel` and give the label that variation: what it
has goes first.

Fonts come from `RichTextLabel`: `bold_font`, `italics_font`, `mono_font` and the rest.

The editor's buttons take their icons from the type `MarkdownEditor`: `heading`, `bold`, `italic`, `strike`, `quote`,
`code`, `bullets`, `numbers`, `tasks`, `link`, `table` and `image`. One that's missing shows a word instead. To style its
parts, make these type variations:

| Part | Type variation | Of |
|---|---|---|
| The frame, and the bar in it | `MarkdownFrame`, `MarkdownBar` | `PanelContainer` |
| The buttons, and the Write and Preview tabs | `MarkdownButton`, `MarkdownTab` | `Button` |
| The layout choice | `MarkdownLayout` | `OptionButton` |
| The text, and Live's open block | `MarkdownText`, `MarkdownBlockEdit` | `TextEdit` |
| Live's finished blocks | `MarkdownBlock` | `RichTextLabel` |
| The space around the finished text | `MarkdownPage` | `MarginContainer` |
| The space between things | `MarkdownColumn`, `MarkdownBlocks`, `MarkdownPanes`, `MarkdownButtons` | `VBoxContainer` (the first two), `HBoxContainer`, `HFlowContainer` |

## Use the parser alone

```gdscript
var tree = preload("res://addons/godot_md/parser.gd").new().parse(text)
var bbcode = preload("res://addons/godot_md/bbcode.gd").from_markdown(text)
```

`node.gd` lists the node types and what each one holds.

## What it doesn't show

- Raw HTML is shown as text and never run. HTML comments are shown too.
- A link's or picture's title (the text in quotes after its address) is parsed but not shown.
- Code isn't coloured by language. The language is in the node's `data.info`.
- A table cell holds one line of formatted text, as in GitHub's Markdown.

## Test

```sh
GODOT=/path/to/godot-4.6 tests/run.sh
```

## Licence

MIT. The spec examples in `tests/spec` are CC BY-SA 4.0, and only the tests use them.
