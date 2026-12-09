class_name Trains
extends Node3D
## TRAIN LEVERS (TRAIN TOWN): a red lever with a straight piece of track in front of it.
## Touch the lever: TOOT TOOT! A toy train comes out of its little shed and runs down the
## track (RUN s), then the lever rests for REST s. Nothing here ever moves by itself.
##   * you:      the train never hurts you (stand on the track and it gives you a little hop).
##   * bad guys: on the track when the train comes by: hurt (DMG) and knocked along.
##   * STEAM KRAG (his yard has 4): the train BONKS him (foes.gd `train_hit`): the only time
##     he can be hurt.

const TOUCH := 1.1
const RUN := 1.5               # seconds for the train to run the whole track
const REST := 3.0
const HALF_W := 1.5            # how far from the middle of the track the train reaches
const HALF_L := 1.6            # ... and how far in front of / behind its middle
const DMG := 6
const PUSH := 9.0

var game
var level: Level
var list: Array = []           # {pos, dir, len, node, lever, train, state ("ready" / "run" / "rest"), t, hit: Array}
var pulls := 0                 # (for the tests)
var run_over := 0
var boss_hits := 0


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for sp: Array in lv.train_spots:
		add(sp[0], sp[1], sp[2])


## A lever at p; its track runs `length` blocks from it along dir (a unit vector on the ground).
func add(p: Vector3, dir: Vector3, length: float) -> Dictionary:
	var P := Toys
	var n := Node3D.new()
	add_child(n)
	n.position = p
	var yaw := atan2(dir.x, dir.z)
	var fixed := Node3D.new()
	n.add_child(fixed)
	fixed.rotation.y = yaw
	# the lever's box, and a little shed behind it for the train to come out of
	P.part(fixed, P.box(Vector3(0.7, 0.3, 0.5)), Vector3(0, 0.15, 0), Color("3a3f4f"))
	P.part(fixed, P.box(Vector3(1.5, 1.3, 1.4)), Vector3(0, 0.65, -1.5), Color("b5533c"))
	P.part(fixed, P.box(Vector3(1.7, 0.16, 1.6)), Vector3(0, 1.38, -1.5), Color("3a3f4f"))
	P.part(fixed, P.box(Vector3(0.9, 0.9, 0.06)), Vector3(0, 0.45, -0.78), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	# the track: two rails and sleepers
	for s in [-1.0, 1.0]:
		P.part(fixed, P.box(Vector3(0.1, 0.08, length)), Vector3(s * 0.55, 0.06, 1.0 + length * 0.5), Color("8a93a3"), Vector3.ONE, Vector3.ZERO, false)
	var k := 0.0
	while k < length:
		P.part(fixed, P.box(Vector3(1.5, 0.05, 0.28)), Vector3(0, 0.03, 1.2 + k), Color("7a5230"), Vector3.ONE, Vector3.ZERO, false)
		k += 1.0
	P.part(fixed, P.box(Vector3(1.5, 0.5, 0.2)), Vector3(0, 0.25, 1.2 + length), Color("e8413b"))   # the buffer at the end
	P.bake(fixed)
	var lever := Node3D.new()
	n.add_child(lever)
	lever.rotation.y = yaw
	lever.position = Vector3(0, 0.3, 0)
	P.part(lever, P.cyl(0.05, 0.05, 0.9, 6), Vector3(0, 0.45, 0), Color("c4cede"))
	P.part(lever, P.sph(0.16), Vector3(0, 0.95, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, true, 1.2)
	lever.rotation.x = -0.5
	var train := Node3D.new()
	n.add_child(train)
	train.rotation.y = yaw
	build_train(train)
	train.visible = false
	var d := {"pos": p, "dir": dir, "len": length, "node": n, "lever": lever, "train": train, "state": "ready", "t": 0.0, "hit": [], "yaw": yaw}
	list.append(d)
	return d


static func build_train(tn: Node3D) -> void:
	var P := Toys
	P.part(tn, P.box(Vector3(1.3, 0.5, 2.6)), Vector3(0, 0.55, 0), Color("e8413b"))
	P.part(tn, P.cyl(0.55, 0.55, 1.5, 12), Vector3(0, 1.1, 0.45), Color("2e7fd8"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	P.part(tn, P.box(Vector3(1.3, 1.2, 0.9)), Vector3(0, 1.3, -0.8), Color("2e7fd8"))
	P.part(tn, P.box(Vector3(1.5, 0.12, 1.1)), Vector3(0, 1.95, -0.8), Color("ffd23a"))
	P.part(tn, P.cyl(0.2, 0.15, 0.6, 8), Vector3(0, 1.9, 0.8), Color("23233a"))
	P.part(tn, P.cyl(0.28, 0.2, 0.14, 8), Vector3(0, 2.25, 0.8), Color("ffd23a"))
	P.part(tn, P.sph(0.2), Vector3(0, 1.1, 1.22), Color("ffe98a"), Vector3.ONE, Vector3.ZERO, false, 1.4)
	P.part(tn, P.box(Vector3(1.4, 0.3, 0.3)), Vector3(0, 0.35, 1.4), Color("ffd23a"), Vector3.ONE, Vector3(0.4, 0, 0))
	for s in [-1.0, 1.0]:
		for z in [-0.8, 0.0, 0.8]:
			P.part(tn, P.cyl(0.32, 0.32, 0.14, 10), Vector3(s * 0.66, 0.32, z), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2))
		P.part(tn, P.box(Vector3(0.05, 0.4, 0.5)), Vector3(s * 0.66, 1.45, -0.8), Color("bfeaff"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(tn)


## Pull the lever now (touching it does this; the tests call it).
func pull(c: Dictionary) -> bool:
	if c.state != "ready":
		return false
	c.state = "run"
	c.t = 0.0
	c.hit = []
	pulls += 1
	(c.lever as Node3D).rotation.x = 0.5
	(c.train as Node3D).visible = true
	game.sfx("alert", -2)
	game.fx.text((c.pos as Vector3) + Vector3(0, 2.4, 0), "TOOT TOOT!", Color("ffd23a"), 60, 0.9)
	return true


## Where the middle of the train is, k = 0..1 along its track.
func _at(c: Dictionary, k: float) -> Vector3:
	return (c.pos as Vector3) + (c.dir as Vector3) * lerpf(-1.5, float(c.len), k)


func step(dt: float) -> void:
	if list.is_empty():
		return
	var l = game.leader()
	for c: Dictionary in list:
		var at: Vector3 = c.pos
		match c.state:
			"ready":
				if absf(l.position.x - at.x) < TOUCH and absf(l.position.z - at.z) < TOUCH and absf(l.position.y - at.y) < 2.0:
					pull(c)
			"rest":
				c.t -= dt
				if c.t <= 0 and Vector2(l.position.x - at.x, l.position.z - at.z).length() > TOUCH * 1.3:
					c.state = "ready"
					(c.lever as Node3D).rotation.x = -0.5
			"run":
				c.t += dt
				var k: float = clampf(c.t / RUN, 0.0, 1.0)
				var tp := _at(c, k)
				var tn: Node3D = c.train
				tn.position = tp - at + Vector3(0, 0.02 * sin(c.t * 40.0), 0)
				if fmod(c.t, 0.12) < dt:
					game.fx.burst(tp + Vector3(0, 2.4, 0), Color("e8eef4"), 2, 1.5, -3, 0.7)
				var dir: Vector3 = c.dir
				for f in game.foes:
					if not is_instance_valid(f) or f.dying >= 0 or not f.alive or c.hit.has(f):
						continue
					if absf(f.position.y - at.y) > 2.5:
						continue
					var rel: Vector3 = f.position - tp
					rel.y = 0
					var along: float = rel.dot(dir)
					var side: float = (rel - dir * along).length()
					var extra: float = float(f.hw) * 0.5 if f.is_boss else 0.0
					if side > HALF_W + Workshop.train_wide(game) + extra or absf(along) > HALF_L + extra:
						continue
					c.hit.append(f)
					if f.kind == "steamkrag":
						var b0: int = f.bonks
						f.train_hit(game)
						if f.bonks > b0:
							boss_hits += 1
					elif not f.is_boss:
						f.safe_t = 0
						f.hurt(DMG + Workshop.train_dmg(game), game)
						if is_instance_valid(f) and f.dying < 0:
							f.vel += dir * PUSH + Vector3(0, 6, 0)
						run_over += 1
						var pay: int = Workshop.train_coins(game)
						if pay > 0:   # GOLDEN TICKET
							game.coins += pay
							game.fx.text(tp + Vector3(0, 3.0, 0), "+%d" % pay, Color("ffd23a"), 54, 1.0)
				if k >= 1.0:
					tn.visible = false
					tn.position = Vector3.ZERO
					c.state = "rest"
					c.t = REST * Workshop.train_rest(game)
