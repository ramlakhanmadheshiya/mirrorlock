class_name ProductCard
extends Overlay
## One pack on a floating card: a live preview, what you get, the price, and for
## the Theme and Mirror styles packs a 15-minute trial from a short video.

var product: String = "supporter_pack"
## Show a "See the shop" link (when opened from outside the shop).
var show_shop_link: bool = true
var _buy: Button
var _status: Label
var _trial: Button
var _tick: float = 0.0
var _watching: bool = false


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0 or _trial == null:
		return
	_tick = 0.25
	var clock: String = Profile.trial_clock(product)
	_trial.visible = not Profile.bought(product)
	var available: bool = Profile.can_start_trial(product)
	_trial.disabled = _watching or (clock.is_empty() and not available)
	if _watching:
		_trial.text = "Playing video…"
	elif not clock.is_empty():
		_trial.text = "On trial · %s left · choose one" % clock
	else:
		_trial.text = "Watch a video · 15 min free" if available else "Daily trial already used"


func build() -> void:
	name = "Product"
	var info: Dictionary = Store.PRODUCTS[product]
	var head: HBoxContainer = UIKit.hbox(0, BoxContainer.ALIGNMENT_END)
	var x: Button = UIKit.icon_button("x", Style.CLOSE_BUTTON)
	x.name = "Close"
	x.pressed.connect(close)
	head.add_child(x)
	body.add_child(head)
	var hero: ProductPreview = ProductPreview.new(product, 170)
	hero.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(hero)
	body.add_child(UIKit.label(str(info["name"]), Style.SIZE_H1, Style.INK, 600))
	var perks: VBoxContainer = UIKit.vbox(12)
	perks.name = "Benefits"
	body.add_child(UIKit.panel(perks, Style.PANEL, Style.RADIUS, Vector2(24, 18)))
	var benefits: Array = info["perks"].duplicate()
	if bool(info.get("trial", false)):
		benefits.append("One shared 15-minute trial per day after a video")
	for perk: String in benefits:
		var row: HBoxContainer = UIKit.hbox(14, BoxContainer.ALIGNMENT_BEGIN)
		var dot: PanelContainer = UIKit.panel(UIKit.icon_rect("check", 22, Style.SUCCESS), Color(Style.SUCCESS, 0.16), 20, Vector2(9, 9))
		row.add_child(dot)
		var benefit: Label = UIKit.para(perk, 24, Style.INK, HORIZONTAL_ALIGNMENT_LEFT)
		benefit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		benefit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(benefit)
		perks.add_child(row)
	_status = UIKit.para("", Style.SIZE_SMALL, Style.MUTED)
	_status.name = "Status"
	body.add_child(_status)
	_buy = UIKit.button("", "primary", Style.AMBER, 92, 30)
	_buy.name = "Buy"
	_buy.pressed.connect(func() -> void:
		if Profile.bought(product):
			if _pick_mode() != "":
				_open_picker()
			return
		_status.text = "Opening Google Play…"
		Store.buy(product)
	)
	body.add_child(_buy)
	body.add_child(UIKit.refund_note())
	if bool(info.get("trial", false)) and not Profile.bought(product):
		_trial = UIKit.button("Watch a video · 15 min free", "soft", Style.AMBER, 84, 23, "art:watch")
		_trial.name = "Trial"
		_trial.pressed.connect(func() -> void:
			if Profile.trial_left(product) > 0:
				_open_picker()
				return
			if _watching or not Profile.can_start_trial(product):
				return
			if not AdManager.rewarded_ready():
				_status.text = "No video available right now. Try again in a little while." if AdManager.provider != null else "Video trials are available in the Android app."
				return
			_watching = true
			AdManager.show_rewarded(func(ok: bool) -> void:
				if not is_inside_tree():
					return
				_watching = false
				if ok and Profile.start_trial(product):
					Audio.play("unlock", 1.0, -3.0)
					_open_picker()
				elif not ok:
					_status.text = "The video was closed early, so the trial didn't start."
			)
		)
		body.add_child(_trial)
	var links: HBoxContainer = UIKit.hbox(12)
	var restore: Button = UIKit.button("Restore purchase", "ghost", Style.AMBER, 64, 21)
	restore.name = "Restore"
	restore.pressed.connect(func() -> void:
		_status.text = "Checking your purchases…"
		Store.restore()
	)
	links.add_child(restore)
	if show_shop_link:
		var shop: Button = UIKit.button("See the shop", "ghost", Style.AMBER, 64, 21)
		shop.name = "SeeShop"
		shop.pressed.connect(func() -> void:
			close()
			app.go("shop")
		)
		links.add_child(shop)
	body.add_child(links)
	Store.purchase_finished.connect(_on_result)
	Store.restore_finished.connect(func(ok: bool, msg: String) -> void: _on_result(ok, msg, product))
	Store.price_updated.connect(func(_id: String, _p: String) -> void: _refresh())
	_refresh()


func _pick_mode() -> String:
	return "themes" if product == "theme_pack" else ("styles" if product == "style_pack" else "")


## Shows the picker for this pack (repainting the app first, since a new
## purchase or trial can change which looks are available).
func _open_picker() -> void:
	if _pick_mode() != "":
		app.repaint_and_reopen(_pick_mode())


func _refresh() -> void:
	if not is_inside_tree():
		return
	if Profile.bought(product):
		_buy.text = "Choose one" if _pick_mode() != "" else "It's yours ♥"
		_buy.disabled = _pick_mode() == ""
	else:
		_buy.text = "Buy · %s" % Store.price(product)
		_buy.disabled = false


func _on_result(ok: bool, message: String, _id: String) -> void:
	if not is_inside_tree():
		return
	_status.text = message
	if ok:
		Audio.play("unlock", 1.0, -3.0)
		Haptics.success()
	_refresh()
	refit()
