extends SceneTree
## Validates every shipped level and the daily puzzle:
## - 9 chapters of 40, ids in order, boards that fit a phone screen;
## - each level well formed (pieces on the board, no overlaps, nothing on a
##   stone, the right board shape for its mirror, groups that are real twins);
## - every level solvable, and played to the end through the real PlayState
##   with the solver's taps and no bumps;
## - not trivial, and the chapter's idea matters in every level after the first;
## - difficulty follows the chapter curve: every level harder than the one
##   before, each tier harder on average, level 40 the peak;
## - a full year of daily puzzles is valid, solvable and stable.
##
##   godot --headless --path . -s res://tests/levels_test.gd

## The 2026-10-15 daily as built by this version of the generator.
const PINNED_DAILY: String = "2431a326ccaadd8b2d7e0553670ec8da"
const IDEAS: Dictionary = {"stones": "stones", "solo": "lonely", "vault": "locks"}


func _init() -> void:
	var t: Check = Check.new("LEVELS")
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/chapters.json"))
	var per: int = int(plan["levels_per_chapter"])
	var chapters: Array = plan["chapters"]
	t.eq(chapters.size(), 9, "9 chapters")
	t.eq(per, 40, "40 levels per chapter")
	var tiers: Array = plan["difficulty"]["tiers"]
	var ids: Dictionary = {}
	var seen_layouts: Array[MirrorLevel] = []
	var total: int = 0
	var harder_boards: int = 0
	for ci: int in chapters.size():
		var ch: Dictionary = chapters[ci]
		var levels: Array = _load(t, ch["id"])
		t.eq(levels.size(), per, "%s has %d levels" % [ch["id"], per])
		var scores: Array[float] = []
		var blocker_cells: Dictionary = {}
		var prior_stones: Array[Vector2i] = []
		var longest_wait: int = 0
		for i: int in levels.size():
			var lv: MirrorLevel = MirrorLevel.from_dict(levels[i])
			var n: int = i + 1
			t.eq(lv.id, "%s-%02d" % [ch["id"], n], "level id order")
			t.ok(not ids.has(lv.id), "unique id %s" % lv.id)
			ids[lv.id] = true
			var similar: String = ""
			for other: MirrorLevel in seen_layouts:
				if LevelGenerator.layout_overlap(lv, other) >= 0.75:
					similar = other.id
					break
			t.ok(similar.is_empty(), "%s has a distinct layout (%s)" % [lv.id, similar])
			seen_layouts.append(lv)
			_check_level(t, lv, ci, n)
			if _check_campaign_stones(t, lv, n, ch["gen"]["campaign_stones"]):
				harder_boards += 1
			var cells: Array[Vector2i] = []
			for stone: Vector3i in lv.stones:
				var cell: Vector2i = Vector2i(stone.x, stone.y)
				cells.append(cell)
				blocker_cells[cell] = true
				longest_wait = maxi(longest_wait, stone.z)
			cells.sort()
			t.ok(cells != prior_stones, "%s moves the blockers from the previous level" % lv.id)
			prior_stones = cells
			if ch["id"] == "reflect" and n <= 3:
				_check_opening_blocker(t, lv)
			var rules: MirrorRules = MirrorRules.new(lv)
			var a: Dictionary = MirrorSolver.analyse(rules)
			if ch["id"] == "reflect" and n == 16:
				var openings: Array = rules.groups_now(rules.full_mask, 0).filter(func(group: Array) -> bool: return bool(group[1]))
				t.eq(openings.size(), 1, "Reflect 16 has one safe opening group")
				t.ok(int(a["forced"]) >= 3, "Reflect 16 needs a sequence of forced moves")
			if n >= 11:
				var minimum: int = 5 if n < 16 else (6 if n < 21 else (7 if n < 31 else 9))
				if lv.axis == "k":
					minimum -= 1
				if lv.axis == "t":
					minimum = mini(minimum, 8)
				t.ok(lv.stones.size() >= 2, "%s has multiple blockers by level 11" % lv.id)
				t.ok(int(a["moves"]) >= minimum, "%s has a longer solution for its stage" % lv.id)
			var score: float = LevelGenerator.score_of(lv, a)
			t.ok(absf(score - lv.score) < 0.011, "%s: stored score matches (%.2f vs %.2f)" % [lv.id, lv.score, score])
			if n >= 2:
				var feats: Dictionary = {}
				if IDEAS.has(ch["id"]):
					feats[IDEAS[ch["id"]]] = true
				var why: String = LevelGenerator.check(lv, a, n, feats)
				t.ok(why.is_empty(), "%s passes the generator's checks (%s)" % [lv.id, why])
			scores.append(score)
			total += 1
		# Every level is a little harder than the one before it, and each tier
		# is harder on average than the tier before.
		for k: int in range(1, scores.size()):
			t.ok(scores[k] > scores[k - 1], "%s: level %d is harder than level %d (%.2f > %.2f)" % [ch["id"], k + 1, k, scores[k], scores[k - 1]])
			t.ok(scores[k] - scores[k - 1] <= float(ch["gen"]["max_score_step"]), "%s %d raises difficulty gradually" % [ch["id"], k + 1])
		t.ok(blocker_cells.size() >= 16, "%s uses a range of blocker positions" % ch["id"])
		var prev_mean: float = -1.0
		for tier: Dictionary in tiers:
			var sum: float = 0.0
			var cnt: int = 0
			for lv_n: int in range(int(tier["from"]), int(tier["to"]) + 1):
				sum += scores[lv_n - 1]
				cnt += 1
			t.ok(sum / cnt > prev_mean, "%s: %s levels are harder than the tier before" % [ch["id"], tier["name"]])
			prev_mean = sum / cnt
		t.ok(longest_wait >= 9, "%s has long countdowns in its advanced puzzles" % ch["id"])
		t.eq(scores.max(), scores[39], "%s: level 40 is the hardest" % ch["id"])
	t.eq(total, 360, "360 levels in all")
	t.ok(harder_boards >= 70, "the campaign regularly uses extra stones or extended countdowns")
	_check_daily(t, plan)
	quit(t.report())


func _load(t: Check, id: String) -> Array:
	var path: String = "res://data/levels/%s.json" % id
	t.ok(FileAccess.file_exists(path), "missing %s" % path)
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	t.ok(v is Dictionary, "%s parses" % path)
	return v.get("levels", []) if v is Dictionary else []


## Structure, groups, and a full play-through with the solver's taps.
func _check_level(t: Check, lv: MirrorLevel, ci: int, n: int) -> void:
	var id: String = lv.id
	t.ok(lv.w >= 4 and lv.w <= 8 and lv.h >= 4 and lv.h <= 10, "%s fits a phone screen (%dx%d)" % [id, lv.w, lv.h])
	t.ok(lv.axis in MirrorLevel.AXES, "%s has a known mirror" % id)
	if lv.axis == "v" or lv.axis == "k" or lv.axis == "t":
		t.ok(lv.w % 2 == 0, "%s: even width for its mirror" % id)
	if lv.axis == "h" or lv.axis == "k" or lv.axis == "t":
		t.ok(lv.h % 2 == 0, "%s: even height for its mirror" % id)
	if lv.axis == "d" or lv.axis == "t":
		t.eq(lv.w, lv.h, "%s: square board for its mirror" % id)
	t.ok(lv.pieces.size() >= 4 or n == 1, "%s has at least two groups' worth of pieces" % id)
	var used: Dictionary = {}
	for s: Vector3i in lv.stones:
		t.ok(lv.in_bounds(Vector2i(s.x, s.y)) and s.z >= 1, "%s: stone on the board with a count" % id)
		used[Vector2i(s.x, s.y)] = true
	for p: Dictionary in lv.pieces:
		t.ok(int(p["n"]) >= 1 and int(p["n"]) <= 3, "%s: pieces are 1-3 long" % id)
		for c: Vector2i in MirrorLevel.piece_cells(p):
			t.ok(lv.in_bounds(c), "%s: piece inside the board" % id)
			t.ok(not used.has(c), "%s: no overlapping pieces or stones at %s" % [id, c])
			used[c] = true
	var rules: MirrorRules = MirrorRules.new(lv)
	if lv.axis != "t":
		for gf: Array in rules.groups_now(rules.full_mask, 0):
			var size: int = MirrorRules.popcount(int(gf[0]))
			var ok: bool = size == 1 or (size == 2 and lv.axis != "k") or (size == 4 and lv.axis == "k")
			t.ok(ok, "%s: groups are lonely pieces or complete twin sets (got %d)" % [id, size])
			if size == 1 and ci < 3:
				t.ok(false, "%s: no lonely pieces before chapter 4" % id)
	var sol: Array[int] = MirrorSolver.solve(rules)
	t.ok(not sol.is_empty(), "%s solvable" % id)
	var s2: PlayState = PlayState.new(lv)
	for i: int in sol:
		var r: Dictionary = s2.tap(i)
		t.ok(bool(r.get("ok", false)), "%s: solver tap %d is safe" % [id, i])
	t.ok(s2.is_complete(), "%s completes" % id)
	t.eq(s2.stars(), 3, "%s: a clean solve earns three stars" % id)


## Campaign stones never occupy a reflected counterpart, including either
## phase of a turning mirror or any of Kaleido's other quadrants.
func _check_campaign_stones(t: Check, level: MirrorLevel, n: int, tiers: Array) -> bool:
	var expected: int = 1
	var max_wait: int = 1
	for tier: Array in tiers:
		if n >= int(tier[0]):
			expected = int(tier[1])
			max_wait = int(tier[2])
	var limits: Vector2i = LevelGenerator.challenge_limits(n, expected, max_wait)
	t.ok(level.stones.size() >= expected and level.stones.size() <= limits.x, "%s: blocker count matches its stage" % level.id)
	var harder: bool = level.stones.size() > expected
	t.ok(LevelGenerator.stones_matter(level, true), "%s: a group is stopped on only one side" % level.id)
	var mirrors: Array[String] = level.ops_at(0)
	if level.axis == "t":
		mirrors.append_array(level.ops_at(1))
	for stone: Vector3i in level.stones:
		var cell: Vector2i = Vector2i(stone.x, stone.y)
		t.ok(stone.z <= limits.y, "%s: countdown fits its stage" % level.id)
		harder = harder or stone.z > max_wait
		for op: String in mirrors:
			var opposite: Vector2i = level.mirror_cell(cell, op)
			t.ok(not level.stones.any(func(s: Vector3i) -> bool: return Vector2i(s.x, s.y) == opposite), "%s: no blocker reflected by %s" % [level.id, op])
	return harder


## Tapping the twin with the clear exit should still bump, then work after a
## successful move elsewhere. This is the lesson of the opening boards.
func _check_opening_blocker(t: Check, level: MirrorLevel) -> void:
	t.eq(level.stones.size(), 1, "%s has one stone on just one side" % level.id)
	var state: PlayState = PlayState.new(level)
	for i: int in state.rules.count:
		var g: int = state.rules.group(i, state.present, state.moves)
		var reason: Dictionary = state.rules.explain(g, state.present, state.moves)
		if state.rules.stone_wait[i] > 0 or reason.get("reason") != "stone":
			continue
		var blocked: Dictionary = state.tap(i)
		t.eq(blocked["reason"], "stone", "%s: the other twin's stone blocks the clear twin" % level.id)
		t.eq(state.hearts_left(), 2, "%s: the player loses one heart" % level.id)
		t.eq(state.moves, 0, "%s: a failed move doesn't chip the stone" % level.id)
		state.tap(state.hint_piece())
		t.ok(state.tap(i).get("ok", false), "%s: the pair can escape once the stone crumbles" % level.id)
		return
	t.ok(false, "%s has a twin that is blocked only on its partner's side" % level.id)


## Daily puzzles are built on the phone from the date. Check a full year:
## every day valid and solvable, the same puzzle every time for the same date,
## Sunday harder than Monday, every mirror kind appears, and a pinned puzzle so
## an accidental change to the generator (which would change everyone's daily)
## is caught.
func _check_daily(t: Check, plan: Dictionary) -> void:
	var gen: LevelGenerator = LevelGenerator.new(plan)
	var by_weekday: Array[float] = [0, 0, 0, 0, 0, 0, 0]
	var axes: Dictionary = {}
	var t0: int = Time.get_unix_time_from_datetime_dict({"year": 2026, "month": 10, "day": 1, "hour": 12})
	for d: int in 365:
		var key: String = Time.get_date_string_from_unix_time(t0 + d * 86400)
		var lv: MirrorLevel = gen.daily(key)
		t.ok(lv != null, "daily %s builds" % key)
		if lv == null:
			continue
		t.eq(lv.id, "daily-" + key, "daily id")
		_check_level(t, lv, 8, 20)
		axes[lv.axis] = true
		by_weekday[LevelGenerator.weekday_of(key)] += lv.score
	t.ok(by_weekday[0] > by_weekday[1], "Sunday dailies are harder than Monday dailies")
	t.eq(axes.size(), 5, "every mirror kind appears in the dailies")
	var a: MirrorLevel = gen.daily("2027-02-14")
	var b: MirrorLevel = LevelGenerator.new(plan).daily("2027-02-14")
	t.eq(str(a.to_dict()), str(b.to_dict()), "the same date always gives the same daily")
	t.eq(LevelGenerator.weekday_of("2026-10-19"), 1, "19 October 2026 is a Monday")
	var pinned: MirrorLevel = gen.daily("2026-10-15")
	var sig: String = JSON.stringify(pinned.to_dict()["pieces"]).md5_text()
	t.eq(sig, PINNED_DAILY, "the 2026-10-15 daily is unchanged (changing the generator changes every player's daily)")
