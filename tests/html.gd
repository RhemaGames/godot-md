extends RefCounted
## The tree as HTML, only to run the official test suites. The addon itself shows raw HTML as text.

## GitHub shows bold in bold as bold once.
static var flat_strong := false

static func esc(s:String) -> String:
	return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;")

static func url(s:String) -> String:
	var out = ""
	var i = 0
	while i < s.length():
		if "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789;/?:@&=+$,-_.!~*'()#".contains(s[i]):
			out += s[i]
		elif s[i] == "%" and i + 2 < s.length() and s.substr(i + 1, 2).is_valid_hex_number():
			out += "%"
		else:
			for b in s[i].to_utf8_buffer():
				out += "%%%02X" % b
		i += 1
	return esc(out)

static func filter(s:String) -> String:
	return RegEx.create_from_string("(?i)<(?=/?(?:title|textarea|style|xmp|iframe|noembed|noframes|script|plaintext)\\b)").sub(s, "&lt;", true)

static func kids(n, f:bool, tight := false) -> String:
	var out = ""
	for c in n.children:
		out += html(c, f, tight)
	return out

static func _in_strong(n, f:bool) -> String:
	return "".join(n.children.map(func(c): return _in_strong(c, f) if flat_strong and c.type == "strong" else html(c, f)))

static func html(n, f := false, tight := false) -> String:
	match n.type:
		"document": return kids(n, f)
		"paragraph": return kids(n, f) if tight else "<p>%s</p>\n" % kids(n, f)
		"heading": return "<h%d>%s</h%d>\n" % [n.data.level, kids(n, f), n.data.level]
		"rule": return "<hr />\n"
		"quote": return "<blockquote>\n%s</blockquote>\n" % kids(n, f)
		"html": return (filter(n.literal) if f else n.literal) + "\n"
		"code":
			var lang = n.data.info.get_slice(" ", 0)
			return "<pre><code%s>%s</code></pre>\n" % [" class=\"language-%s\"" % esc(lang) if lang != "" else "", esc(n.literal)]
		"list":
			var tag = "ol" if n.data.ordered else "ul"
			var out = "<%s%s>\n" % [tag, " start=\"%d\"" % n.data.start if n.data.ordered and n.data.start != 1 else ""]
			for item in n.children:
				var body = ""
				if item.data.has("task"):
					body = "<input %sdisabled=\"\" type=\"checkbox\"> " % ("checked=\"\" " if item.data.task else "")
				for c in item.children:
					var bare = c.type == "paragraph" and n.data.tight
					if !bare and !body.ends_with("\n"):
						body += "\n"
					body += html(c, f, n.data.tight)
				out += "<li>%s</li>\n" % body
			return out + "</%s>\n" % tag
		"table":
			var out = "<table>\n<thead>\n"
			for i in n.children.size():
				var row = n.children[i]
				if i == 1: out += "<tbody>\n"
				out += "<tr>\n"
				for c in row.children:
					var t = "th" if row.data.head else "td"
					out += "<%s%s>%s</%s>\n" % [t, " align=\"%s\"" % c.data.align if c.data.align != "" else "", kids(c, f), t]
				out += "</tr>\n"
				if i == 0: out += "</thead>\n"
			return out + ("</tbody>\n" if n.children.size() > 1 else "") + "</table>\n"
		"text": return esc(n.literal)
		"code_span": return "<code>%s</code>" % esc(n.literal)
		"emph": return "<em>%s</em>" % kids(n, f)
		"strong": return "<strong>%s</strong>" % _in_strong(n, f)
		"strike": return "<del>%s</del>" % kids(n, f)
		"html_span": return filter(n.literal) if f else n.literal
		"softbreak": return "\n"
		"break": return "<br />\n"
		"link", "image":
			var title = " title=\"%s\"" % esc(n.data.title) if n.data.title != "" else ""
			if n.type == "link":
				return "<a href=\"%s\"%s>%s</a>" % [url(n.data.url), title, kids(n, f)]
			return "<img src=\"%s\" alt=\"%s\"%s />" % [url(n.data.url), esc(n.plain_text()), title]
	return "?" + n.type
