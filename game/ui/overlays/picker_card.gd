class_name PickerCard
extends Overlay
## Pick a colour or twin style. Packs have video trials and styles can be bought individually.

## "themes" or "styles".
var mode: String = "themes"
var _clock: Label
var _product: String = ""
var _trial_active: bool = false


func _process(_delta: float) -> void:
	if _clock != null:
		var c: String = Profile.trial_clock(_product)
		_clock.text = "On trial · %s left" % c if not c.is_empty() else "Trial over"
		if _trial_active and c.is_empty():
			_trial_active = false
			app.repaint_and_reopen.call_deferred(mode)


func build() -> void:
	name = "Picker"
	add_title("Colours" if mode == "themes" else "Mirror styles")
	_product = "theme_pack" if mode == "themes" else "style_pack"
	var current: String = Look.theme_id() if mode == "themes" else Look.style_id()
	if Profile.trial_left(_product) > 0 and not Profile.bought(_product):
		_trial_active = true
		_clock = UIKit.label("", Style.SIZE_SMALL, Style.AMBER, 600)
		_clock.name = "TrialClock"
		body.add_child(_clock)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	body.add_child(grid)
	var ids: Array = Look.theme_ids() if mode == "themes" else Look.style_ids()
	for id: String in ids:
		var locked: bool = not _can_pick(id)
		var tile: Button = _tile(id, id == current, locked)
		tile.pressed.connect(func() -> void:
			if _can_pick(id):
				_select(id)
			elif mode == "styles":
				_offer_style(id)
			else:
				_open_pack()
		)
		grid.add_child(tile)
	if not Profile.bought(_product):
		var get_btn: Button = UIKit.button("Get the %s" % Store.display_name(_product), "ghost", Style.AMBER, 80, 24)
		get_btn.name = "GetPack"
		get_btn.pressed.connect(_open_pack)
		body.add_child(get_btn)


func _can_pick(id: String) -> bool:
	return Profile.owns_style(id) if mode == "styles" else (id == "chapters" or Profile.owns(_product))


func _select(id: String) -> void:
	Profile.set_setting("theme" if mode == "themes" else "style", id)
	app.repaint_and_reopen(mode)


func _open_pack() -> void:
	var o: ProductCard = ProductCard.new()
	o.product = _product
	open_child(o)


func _offer_style(id: String) -> void:
	var o: MessageCard = MessageCard.new()
	o.name = "BuyTwinStyle"
	o.title_text = "Unlock %s" % Look.style_name(id)
	o.icon_name = "coin"
	o.message = "Keep this twin style for %d coins. Balance %d coins." % [Economy.TWIN_STYLE_COST, Profile.coins()]
	if Profile.coins() >= Economy.TWIN_STYLE_COST:
		o.buttons.append(["Unlock with coins", "primary", func() -> void:
			if Profile.buy_style(id):
				_select(id)
			else:
				o.close()
		])
	else:
		o.buttons.append(["Get coins", "soft", func() -> void:
			var coins: CoinsCard = CoinsCard.new()
			coins.closed.connect(o.close)
			o.open_child(coins)
		])
	o.buttons.append(["See styles pack", "soft", func() -> void:
		var pack: ProductCard = ProductCard.new()
		pack.product = _product
		o.open_child(pack)
	])
	o.buttons.append(["Cancel", "ghost", func() -> void: o.close()])
	open_child(o)


func _tile(id: String, selected: bool, locked: bool) -> Button:
	var b: Button = Button.new()
	b.name = "Pick_" + id
	b.custom_minimum_size = Vector2(0, 150)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb: StyleBoxFlat = UIKit.box(Color(Style.INK, 0.06), 28, Style.GOLD if selected else Color(Style.INK, 0.06), 4 if selected else 2)
	for st: String in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, sb)
	UIKit.juice(b)
	var sw: Swatch = Swatch.new()
	sw.mode = mode
	sw.id = id
	sw.dim = locked
	sw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sw.offset_top = 12
	sw.offset_bottom = -46
	sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(sw)
	var n: Label = UIKit.label(Look.theme_name(id) if mode == "themes" else Look.style_name(id), 22, Color(Style.INK, 0.5 if locked else 1.0), 600)
	n.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	n.offset_top = -46
	n.offset_bottom = -10
	b.add_child(n)
	if locked and mode == "styles":
		var price: Label = UIKit.label("%d coins" % Economy.TWIN_STYLE_COST, 16, Style.INK, 700)
		price.add_theme_stylebox_override("normal", UIKit.box(Style.SURFACE, 10, Style.CARD_EDGE, 1, Vector2(8, 3)))
		price.position = Vector2(12, 10)
		b.add_child(price)
	elif locked:
		var lock: TextureRect = UIKit.icon_rect("lock", 22, Color(Style.INK, 0.5))
		lock.position = Vector2(14, 12)
		b.add_child(lock)
	return b


## A theme's sky with a tile, or a style's lit tiles.
class Swatch:
	extends Control
	var mode: String
	var id: String
	var dim: bool

	func _draw() -> void:
		var a: float = 0.45 if dim else 1.0
		var c: Vector2 = size / 2.0
		var t: float = minf(size.y * 0.62, 56.0)
		if mode == "themes":
			var top: Color = Color("1B1F4F") if id == "chapters" else Color(Look.THEMES[id]["top"])
			var bottom: Color = Color("0A0B22") if id == "chapters" else Color(Look.THEMES[id]["bottom"])
			var acc: Color = Color("4FE3FF") if id == "chapters" else Color(Look.THEMES[id]["accent"])
			var r: Rect2 = Rect2(c - Vector2(size.x * 0.38, size.y * 0.5), Vector2(size.x * 0.76, size.y))
			draw_style_box(UIKit.box(Color(top.lerp(bottom, 0.4), a), 18, Color(acc, a), 2), r)
			draw_line(Vector2(c.x, r.position.y + 6), Vector2(c.x, r.end.y - 6), Color(acc, a), 3.0, true)
			for side: float in [-1.0, 1.0]:
				var cap: Rect2 = Rect2(Vector2(c.x + (t * 0.12 if side > 0 else -t * 0.72), c.y - t * 0.22), Vector2(t * 0.6, t * 0.44))
				draw_style_box(UIKit.box(Color(acc.lerp(Color.WHITE, 0.2), a), int(t * 0.22)), cap)
		else:
			var rad: float = float(Look.STYLES[id]["radius"])
			draw_line(Vector2(c.x, c.y - t * 0.7), Vector2(c.x, c.y + t * 0.7), Color(1, 1, 1, 0.5 * a), 2.0, true)
			for k: int in 2:
				var col: Color = Look.pair_color(k, id)
				var y: float = c.y + (float(k) - 0.5) * t * 0.62
				for side: float in [-1.0, 1.0]:
					var r: Rect2 = Rect2(Vector2(c.x + (t * 0.12 if side > 0 else -t * 0.82), y - t * 0.22), Vector2(t * 0.7, t * 0.44))
					draw_texture_rect(Style.glow_texture(), r.grow(t * 0.2), false, Color(col, 0.35 * a * float(Look.STYLES[id]["glow"])))
					draw_style_box(UIKit.box(Color(col, a), int(t * 0.44 * rad)), r)
