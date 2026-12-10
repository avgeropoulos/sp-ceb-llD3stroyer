extends SceneTree
## Power-ups: items lie around the open world, ? blocks can give them, and every power
## does its thing (fireballs, freezing into ice blocks, star beats bad guys, wing flight,
## mushroom extra hit, mini size, metal can't be hurt, propeller spin, life mushroom).
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/power_check.gd [-- toy]

var g
var f := 0
var step := 0
var failed := ""


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false   # tests/quest_check.gd covers the star select
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "meadow"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = "step %d: %s" % [step, why]
		print("FAIL: " + why)


func L() -> Hero:
	return g.leader()


## Runs the hero's own update (real physics) for n frames.
func run(n: int) -> void:
	for i in n:
		g._update_leader(L(), 1.0 / 60)
		g.powers.step(1.0 / 60)
		g.jump_pressed = false


## A fresh grumbler right next to the hero.
func dummy(off: Vector3) -> Foe:
	var d := Foe.new()
	g.level.add_child(d)
	d.init(g.level, "grumbler", L().position + off)
	d.set_meta("spawn", -1)
	g.foes.append(d)
	return d


func flat_spot() -> Vector3:
	return g.level.start_pos + Vector3(2, 0, 2)


func _process(_dt: float) -> bool:
	f += 1
	g = Boot.current
	if not is_instance_valid(g) or not g.is_inside_tree() or g.state != "play":
		return false
	if step == 0:
		g.process_mode = Node.PROCESS_MODE_DISABLED   # the test moves everyone by hand
		var p: Powers = g.powers
		check(p != null, "an open world should have power-ups")
		check(p.items.size() >= 5, "items should lie around the world (got %d)" % p.items.size())
		# ? blocks: some give power-ups
		var got := 0
		for i in 40:
			var c := Vector3i(int(flat_spot().x) + 5, 12, int(flat_spot().z))
			g.level.set_cell(c.x, c.y, c.z, Level.MYSTERY)
			var before: int = p.items.size()
			g._open_mystery(c)
			if p.items.size() > before:
				got += 1
		check(got > 8, "? blocks should often give power-ups (%d of 40)" % got)
		for it in p.items.duplicate():   # clear them away for the tests below
			it.node.queue_free()
		p.items.clear()
		# walking into an item gives it
		L().position = flat_spot()
		p.spawn_item("fire", L().position + Vector3(0.4, 0.05, 0))
		run(2)
		check(p.power == "fire", "touching a FIRE FLOWER should give it (power '%s')" % p.power)
		# FIRE: ACTION throws a fireball
		var shots: int = g.shots.size()
		L().action_t = 0
		g._action(L())
		check(g.shots.size() == shots + 1 and g.shots.back().kind == "fireball", "FIRE FLOWER should throw a fireball")
		# getting hurt with a flower: lose the flower, keep the hearts
		var hearts: int = g.hearts
		g.hurt_t = 0
		g.hurt_hero(L().position + Vector3(1, 0, 0))
		check(g.hearts == hearts and p.power == "", "a hit should take the flower, not a heart")
		# ICE: the ice ball freezes a bad guy into a block you can stand on
		g.hurt_t = 0
		L().position = flat_spot()
		L().facing = Vector3.RIGHT
		p.give("ice")
		var foe := dummy(Vector3(2.5, 0, 0))
		L().action_t = 0
		g._action(L())
		check(p.balls.size() == 1, "ICE FLOWER should throw an ice ball")
		for i in 60:
			p.step(1.0 / 60)
		check(p.is_frozen(foe), "the ice ball should freeze the bad guy")
		var fc := Vector3i(floori(foe.position.x), floori(foe.position.y + 0.1), floori(foe.position.z))
		check(g.level.get_cell(fc.x, fc.y, fc.z) == Level.ICE, "a frozen bad guy is an ice block")
		L().position = Vector3(fc.x + 0.5, fc.y + 2.5, fc.z + 0.5)
		L().vel = Vector3.ZERO
		run(50)
		check(L().on_floor and absf(L().position.y - (fc.y + 1)) < 0.05, "you can stand on a frozen bad guy (y %.2f)" % L().position.y)
		for i in int(Powers.FREEZE_TIME * 60) + 5:
			p.step(1.0 / 60)
		check(not p.is_frozen(foe) and g.level.get_cell(fc.x, fc.y, fc.z) == Level.AIR, "the ice should melt")
		foe.remove()
		# SUPER STAR: touching a bad guy beats it; nothing hurts
		L().position = flat_spot()
		L().vel = Vector3.ZERO
		run(20)
		p.give("star")
		check(p.speed_mult() > 1.2, "SUPER STAR should be faster")
		var f2 := dummy(Vector3(0.3, 0, 0))
		var beaten: int = g.beaten
		g._update_foes(1.0 / 60)
		check(g.beaten == beaten + 1, "SUPER STAR should beat a bad guy on touch")
		hearts = g.hearts
		g.hurt_t = 0
		g.hurt_hero(L().position + Vector3(1, 0, 0))
		check(g.hearts == hearts, "SUPER STAR: nothing hurts")
		p.power_t = 0.01
		p.step(0.02)
		check(p.power == "", "the star should run out")
		# SUPER MUSHROOM: big, one free hit, smashes blocks with a head bump
		p.give("mushroom")
		run(30)
		check(L().scale.x > 1.3, "SUPER MUSHROOM should make you big (scale %.2f)" % L().scale.x)
		check(p.block_power() >= 3, "SUPER MUSHROOM smashes blocks")
		hearts = g.hearts
		g.hurt_t = 0
		g.hurt_hero(L().position + Vector3(1, 0, 0))
		check(g.hearts == hearts and p.power == "", "the mushroom should take one hit for you")
		run(30)
		check(L().scale.x < 1.05, "losing the mushroom shrinks you back")
		# MINI: tiny, jumps higher
		g.hurt_t = 0
		var h0: float = L().height
		p.give("mini")
		run(30)
		check(L().scale.x < 0.65 and L().height < h0 * 0.7, "MINI MUSHROOM should make you tiny")
		check(p.jump_mult() > 1.2, "MINI jumps higher")
		p.lose()
		check(absf(L().height - h0) < 0.01, "back to normal size after MINI")
		# WING CAP: hold JUMP to fly up
		L().position = flat_spot()
		L().vel = Vector3.ZERO
		run(10)
		p.give("wing")
		var y0: float = L().position.y
		g.jump_pressed = true
		g.jump_held = true
		run(120)
		check(L().position.y > y0 + 6, "WING CAP should fly up while JUMP is held (rose %.1f)" % (L().position.y - y0))
		g.jump_held = false
		p.lose()
		run(200)
		# PROPELLER: JUMP in the air = big spin up
		p.give("propeller")
		g.jump_pressed = true
		g.jump_held = true
		run(1)
		run(12)
		var before_y: float = L().position.y
		g.jump_pressed = true
		run(1)
		check(L().vel.y > 14, "PROPELLER: JUMP in the air should spin you up (vel %.1f)" % L().vel.y)
		g.jump_held = false
		p.lose()
		run(200)
		# METAL CAP: nothing hurts, bad guys are beaten by touch
		p.give("metal")
		hearts = g.hearts
		g.hurt_t = 0
		g.hurt_hero(L().position + Vector3(1, 0, 0))
		check(g.hearts == hearts, "METAL CAP: nothing hurts")
		var f3 := dummy(Vector3(0.3, 0, 0))
		beaten = g.beaten
		g._update_foes(1.0 / 60)
		check(g.beaten == beaten + 1, "METAL CAP should flatten bad guys it touches")
		p.lose()
		# BLUE CAP: see-through, nothing hurts, bad guys pass through, and you walk through walls
		run(60)
		L().position = flat_spot()
		L().vel = Vector3.ZERO
		run(30)
		p.give("vanish")
		check(p.power == "vanish", "BLUE CAP should be a power")
		hearts = g.hearts
		g.hurt_t = 0
		g.hurt_hero(L().position + Vector3(1, 0, 0))
		check(g.hearts == hearts, "BLUE CAP: nothing hurts")
		var f4 := dummy(Vector3(0.3, 0, 0))
		beaten = g.beaten
		g._update_foes(1.0 / 60)
		check(g.beaten == beaten and f4.alive, "BLUE CAP: bad guys pass right through you")
		f4.remove()
		if L().model:
			var see := false
			for c in L().model.find_children("*", "GeometryInstance3D", true, false):
				if (c as GeometryInstance3D).transparency > 0.3:
					see = true
			check(see, "BLUE CAP: the hero is see-through")
		# a stone wall 3 blocks thick, 5 high, right in front
		var sp := L().position
		var gx := floori(sp.x) + 2
		var gy := floori(sp.y)
		for x in range(gx, gx + 3):
			for z in range(floori(sp.z) - 3, floori(sp.z) + 4):
				for y in range(gy, gy + 5):
					g.level.set_cell(x, y, z, Level.STONE)
				for y in range(gy + 5, gy + 9):
					g.level.set_cell(x, y, z, Level.AIR)
		for x in range(gx + 3, gx + 6):   # room on the other side
			for z in range(floori(sp.z) - 3, floori(sp.z) + 4):
				for y in range(gy, gy + 4):
					g.level.set_cell(x, y, z, Level.AIR)
				g.level.set_cell(x, gy - 1, z, Level.STONE)
		g.cam_yaw = 0.0
		g.move_vec = Vector2(1, 0)
		run(90)
		g.move_vec = Vector2.ZERO
		run(5)
		check(L().position.x > gx + 3, "BLUE CAP: pushing into the wall walks you through it (x %.1f, wall %d-%d)" % [L().position.x, gx, gx + 3])
		check(g.level.box_hit(L().position, L().hw, L().height) == null, "BLUE CAP: never stuck inside the wall")
		p.lose()
		if L().model:
			var solid := true
			for c in L().model.find_children("*", "GeometryInstance3D", true, false):
				if (c as GeometryInstance3D).transparency > 0.01:
					solid = false
			check(solid, "losing the BLUE CAP makes the hero solid again")
		# ...and without it, walls are walls
		L().position = Vector3(gx - 0.6, gy, sp.z)
		L().vel = Vector3.ZERO
		g.move_vec = Vector2(-1, 0)
		run(10)
		g.move_vec = Vector2(1, 0)
		run(90)
		g.move_vec = Vector2.ZERO
		check(L().position.x < gx, "without the BLUE CAP you can't walk through walls")
		# LIFE MUSHROOM: all hearts back
		g.hearts = 1
		p.give("life")
		check(g.hearts == g.MAX_HEARTS and p.power == "", "LIFE MUSHROOM should refill the hearts")
		# SWAP: the power moves to whoever you steer
		p.give("fire")
		run(2)
		g.do_swap()
		run(2)
		check(p.worn_by == L() and L().who == "blocky", "the power should go to the hero you swap to")
		L().action_t = 0
		shots = g.shots.size()
		g._action(L())
		check(g.shots.size() == shots + 1, "Blocky can throw fireballs too")
		# BOOM FLOWER: ACTION lobs a bomb (2 out at most); it blows up where it lands and hits everyone close
		g.do_swap()
		run(2)
		for sh in g.shots.duplicate():
			sh.node.queue_free()
		g.shots.clear()
		g.hurt_t = 0
		L().position = flat_spot()
		L().facing = Vector3.BACK   # (away from the wall the BLUE CAP test built)
		for x in g.foes.duplicate():   # nobody left over from the tests above
			if is_instance_valid(x) and x.position.distance_to(L().position) < 14.0:
				g.foes.erase(x)
				x.queue_free()
		p.give("bomb")
		check(p.power == "bomb" and Powers.NAMES.bomb == "BOOM FLOWER", "the BOOM FLOWER is a power")
		var near := dummy(Vector3(0, 0, 5.0))
		var near2 := dummy(Vector3(1.0, 0, 6.2))
		var far := dummy(Vector3(9.0, 0, -6.0))
		var hp_near: int = near.hp
		var hp_far: int = far.hp
		for i in 3:
			L().action_t = 0
			g._action(L())
		check(p.bombs_out() == 2, "two bombs out at most (%d)" % p.bombs_out())
		check(g.shots.back().kind == "pbomb" and g.shots.back().vel.y > 3.0, "bombs fly up in an arc")
		var hearts2: int = g.hearts
		for i in 200:
			g._update_shots(1.0 / 60)
		check(p.bombs_out() == 0, "the bombs go off (%d left)" % p.bombs_out())
		check(not is_instance_valid(near) or near.dying >= 0 or near.hp < hp_near, "BOOM: the bad guy it lands by is hit")
		check(not is_instance_valid(near2) or near2.dying >= 0 or near2.hp < near2.max_hp, "and the one next to it")
		check(is_instance_valid(far) and far.hp == hp_far, "one far away is fine")
		check(g.hearts == hearts2, "your own bombs never hurt you")
		# MEGA BOMBS (workshop): the boom reaches farther
		if is_instance_valid(far) and far.dying < 0:
			var edge: Vector3 = far.position + Vector3(Powers.BOMB_REACH + far.hw + 0.7, far.height * 0.5, 0)
			check(p.boom(edge) == 0 and far.hp == hp_far, "a boom just out of reach misses")
			g.gear["bigbomb"] = 2
			check(p.boom(edge) >= 1 and (far.hp < hp_far or far.dying >= 0), "MEGA BOMBS: the same boom now reaches")
			g.gear.erase("bigbomb")
		g.hurt_t = 0
		g.hurt_hero(L().position + Vector3(1, 0, 0))
		check(g.hearts == hearts2 and p.power == "", "a hit takes the BOOM FLOWER, not a heart")
		# GOLD FLOWER: gold balls turn bad guys (and bricks) into coins
		for x in g.foes.duplicate():
			if is_instance_valid(x) and x.position.distance_to(L().position) < 14.0:
				g.foes.erase(x)
				x.queue_free()
		for sh in g.shots.duplicate():
			sh.node.queue_free()
		g.shots.clear()
		g.hurt_t = 0
		L().position = flat_spot()
		L().facing = Vector3.BACK
		p.give("gold")
		check(p.power == "gold" and Powers.NAMES.gold == "GOLD FLOWER" and "gold" in Powers.KINDS, "the GOLD FLOWER is a power")
		check(ResourceLoader.exists("res://art/pw_gold.png") and ResourceLoader.exists("res://art/shot_gold.png"), "its pictures are there")
		var gd := dummy(Vector3(0, 0, 3.0))
		var coins0: int = g.coins
		for i in 3:
			L().action_t = 0
			g._action(L())
		check(g.shots.size() == 2 and g.shots.back().kind == "goldball", "two gold balls at a time (%d)" % g.shots.size())
		for i in 120:
			g._update_shots(1.0 / 60)
		check(not is_instance_valid(gd) or gd.dying >= 0, "a gold ball beats a bad guy in one hit")
		check(g.coins >= coins0 + Powers.GOLD_FOE, "... and it turns into coins (%d -> %d)" % [coins0, g.coins])
		# a brick wall turns into coins too
		var bc := Vector3i(floori(L().position.x), floori(L().position.y) + 6, floori(L().position.z))
		g.level.set_cell(bc.x, bc.y, bc.z, Level.BRICK)
		var c1: int = g.coins
		p.gold_wall(bc)
		check(g.level.get_cell(bc.x, bc.y, bc.z) == Level.AIR and g.coins == c1 + Powers.GOLD_BRICK, "a BRICK turns into coins")
		g.level.set_cell(bc.x, bc.y, bc.z, Level.STONE)
		p.gold_wall(bc)
		check(g.level.get_cell(bc.x, bc.y, bc.z) == Level.STONE and g.coins == c1 + Powers.GOLD_BRICK, "stone stays stone")
		g.level.set_cell(bc.x, bc.y, bc.z, Level.AIR)
		var hearts3: int = g.hearts
		g.hurt_t = 0
		g.hurt_hero(L().position + Vector3(1, 0, 0))
		check(g.hearts == hearts3 and p.power == "", "a hit takes the GOLD FLOWER, not a heart")
		# THUNDER FLOWER: the bolt jumps from the bad guy it hits to the ones near it
		for x in g.foes.duplicate():
			if is_instance_valid(x) and x.position.distance_to(L().position) < 20.0:
				g.foes.erase(x)
				x.queue_free()
		for sh in g.shots.duplicate():
			sh.node.queue_free()
		g.shots.clear()
		g.hurt_t = 0
		L().position = flat_spot()
		L().facing = Vector3.BACK
		p.give("thunder")
		check(p.power == "thunder" and Powers.NAMES.thunder == "THUNDER FLOWER" and "thunder" in Powers.KINDS, "the THUNDER FLOWER is a power")
		check(ResourceLoader.exists("res://art/pw_thunder.png"), "its picture is there")
		var t1 := dummy(Vector3(0, 0, 3.0))
		var t2 := dummy(Vector3(3.0, 0, 5.0))
		var t3 := dummy(Vector3(-3.0, 0, 6.0))
		var t_far := dummy(Vector3(0, 0, 3.0 + Powers.CHAIN_R * 3.0))
		for x in [t1, t2, t3, t_far]:
			x.hp = 50
		L().action_t = 0
		g._action(L())
		check(g.shots.size() == 1 and g.shots.back().kind == "bolt", "ACTION throws a bolt (%d)" % g.shots.size())
		for i in 60:
			g._update_shots(1.0 / 60)
		check(t1.hp < 50, "the bolt hits the bad guy in front")
		check(t2.hp == 50 - Powers.CHAIN_DMG and t3.hp == 50 - Powers.CHAIN_DMG and p.zaps == 2, "ZAP! It jumps on to the two near it (%d, %d)" % [t2.hp, t3.hp])
		check(t_far.hp == 50, "... but not to one far away")
		# BOOMERANG FLOWER: out through the bad guys, and back again
		for x in g.foes.duplicate():
			if is_instance_valid(x) and x.position.distance_to(L().position) < 30.0:
				g.foes.erase(x)
				x.queue_free()
		for sh in g.shots.duplicate():
			sh.node.queue_free()
		g.shots.clear()
		p.give("boomerang")
		check(p.power == "boomerang" and Powers.NAMES.boomerang == "BOOMERANG FLOWER" and "boomerang" in Powers.KINDS, "the BOOMERANG FLOWER is a power")
		check(ResourceLoader.exists("res://art/pw_boomerang.png") and ResourceLoader.exists("res://art/shot_boomer.png"), "its pictures are there")
		var b1 := dummy(Vector3(0, 0, 3.0))
		var b2 := dummy(Vector3(0, 0, 5.5))
		var b_side := dummy(Vector3(6.0, 0, 3.0))
		for x in [b1, b2, b_side]:
			x.hp = 50
		L().facing = Vector3.BACK
		L().action_t = 0
		g._action(L())
		check(g.shots.size() == 1 and g.shots.back().kind == "boomer", "ACTION throws a boomerang (%d)" % g.shots.size())
		L().action_t = 0
		g._action(L())
		check(g.shots.size() == 1, "only one at a time")
		for i in int(Powers.BOOMER_OUT * 60) + 1:
			g._update_shots(1.0 / 60)
		check(b1.hp == 50 - Powers.BOOMER_DMG and b2.hp == 50 - Powers.BOOMER_DMG, "it goes through both bad guys in front (%d, %d)" % [b1.hp, b2.hp])
		check(g.shots.size() == 1, "... and is still flying")
		for i in 200:
			g._update_shots(1.0 / 60)
		check(b1.hp == 50 - Powers.BOOMER_DMG * 2 and b2.hp == 50 - Powers.BOOMER_DMG * 2 and p.boomer_hits == 4, "it hits them again on the way back (%d, %d)" % [b1.hp, b2.hp])
		check(b_side.hp == 50, "... but not one off to the side")
		check(g.shots.is_empty() and p.boomer_caught == 1, "then you catch it")
		for x in [b1, b2, b_side]:
			g.foes.erase(x)
			x.queue_free()
		var hearts4: int = g.hearts
		g.hurt_t = 0
		g.hurt_hero(L().position + Vector3(1, 0, 0))
		check(g.hearts == hearts4 and p.power == "", "a hit takes the THUNDER FLOWER, not a heart")
		step = 1
	elif step == 1:
		print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
		quit(1 if failed != "" else 0)
		return true
	if f > 60 * 60:
		print("TEST FAILED: timed out")
		quit(1)
		return true
	return false
