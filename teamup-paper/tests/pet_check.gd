extends SceneTree
## PIP THE BABY DINO (pet.gd): he isn't at home until REX KRAG is beaten; then he follows
## you, stops when he's close, pops up beside you when you're far away, gives a heart when
## you pet him and digs up a coin now and then.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/pet_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_pet"
	for ext in ["", ".bak", ".tmp", ".prev"]:
		if FileAccess.file_exists(Saves.path(1) + ext):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(Saves.path(1) + ext))
	Boot.place = "title"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = "step %d: %s" % [step, why]
		print("FAIL: " + why)


func ready_in(state: String) -> bool:
	g = Boot.current
	return is_instance_valid(g) and g.is_inside_tree() and g.state == state


func _process(_dt: float) -> bool:
	f += 1
	if f > 4000:
		print("TEST FAILED: timed out (step %d)" % step)
		quit(1)
		return true
	match step:
		0:
			if ready_in("title"):
				g.slot_pick(1)
				g.choose_partner("fire")
				step = 1
		1:
			if ready_in("home"):
				check(g.pet == null and not HomePet.has(g), "no pet before REX KRAG is beaten")
				g.cleared_w["dino"] = 1
				check(HomePet.has(g), "beating REX KRAG brings PIP home")
				var p := HomePet.new()
				g.level.add_child(p)
				p.setup(g, g.level)
				var L = g.leader()
				check(p.pos.distance_to(L.position) < 4.0, "he starts beside you")
				# walk away: he follows and stops near you
				L.position += Vector3(9, 0, 0)
				L.position.y = g.level.ground_below(L.position.x, L.position.z, L.position.y + 3.0)
				var moved := false
				for i in 240:
					p.step(1.0 / 60)
					moved = moved or p.moving
				var d: float = Vector2(p.pos.x - L.position.x, p.pos.z - L.position.z).length()
				check(moved and d <= HomePet.FOLLOW + 0.2, "he hops after you and stops close by (%.1f away)" % d)
				check(Bunny._free(g.level, p.pos), "he stands on the ground, not in a block")
				# far away (the cannon, the rocket): he pops up beside you
				L.position += Vector3(40, 0, 0)
				L.position.y = g.level.ground_below(L.position.x, L.position.z, 60.0)
				L.on_floor = true
				p.step(1.0 / 60)
				check(p.pos.distance_to(L.position) < 4.0, "far away he pops up beside you (%.1f)" % p.pos.distance_to(L.position))
				# pet him: a heart, not again right away
				L.position = p.pos + Vector3(0.5, 0, 0)
				p.step(1.0 / 60)
				p.step(1.0 / 60)
				check(p.pets == 1 and p.pet_cool > 0, "coming close pets him once (%d)" % p.pets)
				# he digs up a coin
				var c0: int = g.coins
				p.dig_t = 0.05
				L.position = p.pos + Vector3(2.0, 0, 0)
				for i in 10:
					p.step(1.0 / 60)
				check(g.coins == c0 + 1 and p.coins_dug == 1, "now and then he digs up a coin")
				# POLLY (PIRATE COVE) and WISP (SPOOKY HOLLOW) join too, each in its own place
				check(HomePet.owned(g) == ["pip"], "only PIP so far")
				g.cleared_w["pirate"] = 1
				g.cleared_w["spooky"] = 1
				check(HomePet.owned(g) == ["pip", "polly", "wisp"], "CAPTAIN KRAG and SPOOK KRAG bring POLLY and WISP (%s)" % str(HomePet.owned(g)))
				var polly := HomePet.new()
				g.level.add_child(polly)
				polly.setup(g, g.level, "polly", 1)
				var wisp := HomePet.new()
				g.level.add_child(wisp)
				wisp.setup(g, g.level, "wisp", 2)
				check(polly.tag.text == "POLLY" and wisp.tag.text == "WISP", "they have their names over them")
				check(polly.pos.distance_to(wisp.pos) > 0.8 and polly.pos.distance_to(p.pos) > 0.5, "they don't stand in each other")
				L.position += Vector3(-9, 0, 0)
				L.position.y = g.level.ground_below(L.position.x, L.position.z, L.position.y + 3.0)
				for i in 300:
					polly.step(1.0 / 60)
					wisp.step(1.0 / 60)
				var dp: float = Vector2(polly.pos.x - L.position.x, polly.pos.z - L.position.z).length()
				var dw: float = Vector2(wisp.pos.x - L.position.x, wisp.pos.z - L.position.z).length()
				check(dp <= HomePet.FOLLOW + 1.3 + 0.2 and dw <= HomePet.FOLLOW + 2.6 + 0.2 and dw > dp, "they follow in a line (%.1f, %.1f)" % [dp, dw])
				check(polly.body.position.y > 1.0 and wisp.body.position.y > 0.4, "POLLY flies and WISP floats")
				var gems0: int = int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst)
				polly.dig_t = 0.05
				wisp.dig_t = 0.05
				c0 = g.coins
				for i in 10:
					polly.step(1.0 / 60)
					wisp.step(1.0 / 60)
				check(int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst) == gems0 + 1 and polly.gems_found == 1, "POLLY finds a gem now and then")
				check(g.coins == c0 + 3, "WISP finds 3 coins now and then")
				# BOLT (ROBOT FACTORY), BUZZY (HONEY HIVE HILLS) and TOCK (TICK TOCK TOWN)
				for w in ["factory", "hive", "clock"]:
					g.cleared_w[w] = 1
				check(HomePet.owned(g) == ["pip", "polly", "wisp", "bolt", "buzzy", "tock"], "ROBO, BUZZ and CLOCK KRAG bring BOLT, BUZZY and TOCK (%s)" % str(HomePet.owned(g)))
				var more := []
				for i in 3:
					var x := HomePet.new()
					g.level.add_child(x)
					x.setup(g, g.level, ["bolt", "buzzy", "tock"][i], 3 + i)
					more.append(x)
				check(more[0].tag.text == "BOLT" and more[1].tag.text == "BUZZY" and more[2].tag.text == "TOCK", "they have their names over them too")
				for i in 400:
					for x in more:
						x.step(1.0 / 60)
				check(more[0].body.position.y < 0.5 and more[1].body.position.y > 0.8 and more[2].body.position.y > 0.6, "BOLT rolls, BUZZY and TOCK fly")
				for x in more:
					var dx: float = Vector2(x.pos.x - L.position.x, x.pos.z - L.position.z).length()
					check(dx <= HomePet.FOLLOW + x.slot * 1.3 + 0.2, "%s follows in the line (%.1f)" % [x.tag.text, dx])
				var ore0: int = int(g.ores.iron) + int(g.ores.gold) + int(g.ores.diamond)
				c0 = g.coins
				for x in more:
					x.dig_t = 0.05
				for i in 10:
					for x in more:
						x.step(1.0 / 60)
				check(int(g.ores.iron) + int(g.ores.gold) + int(g.ores.diamond) == ore0 + 2 and more[0].ores_found == 1, "BOLT digs up 2 ore now and then")
				check(g.coins == c0 + 2 + 4, "BUZZY brings 2 coins and TOCK finds 4")
				# FIZZ (FIREWORK FESTIVAL) and SPLISH (SPLASH PARK)
				g.cleared_w["festival"] = 1
				g.cleared_w["splash"] = 1
				check(HomePet.owned(g).slice(6) == ["fizz", "splish"], "ROCKET and BLAZE KRAG bring FIZZ and SPLISH (%s)" % str(HomePet.owned(g)))
				var two := []
				for i in 2:
					var x := HomePet.new()
					g.level.add_child(x)
					x.setup(g, g.level, ["fizz", "splish"][i], 6 + i)
					two.append(x)
				check(two[0].tag.text == "FIZZ" and two[1].tag.text == "SPLISH", "their names are over them")
				for i in 500:
					for x in two:
						x.step(1.0 / 60)
				check(two[0].body.position.y > 0.7 and two[1].body.position.y < 0.5, "FIZZ flies and SPLISH waddles")
				var s0: int = int(g.ores.sapphire)
				c0 = g.coins
				for x in two:
					x.dig_t = 0.05
				for i in 10:
					for x in two:
						x.step(1.0 / 60)
				check(g.coins == c0 + 5, "FIZZ pops out 5 coins (%d)" % (g.coins - c0))
				check(int(g.ores.sapphire) == s0 + 1 and two[1].gems_found == 1, "SPLISH finds a SAPPHIRE")
				# CHUFF (TRAIN TOWN) and TROT (KNIGHTS' FAIR)
				g.cleared_w["train"] = 1
				g.cleared_w["knight"] = 1
				check(HomePet.owned(g).slice(8) == ["chuff", "trot"], "STEAM and KNIGHT KRAG bring CHUFF and TROT (%s)" % str(HomePet.owned(g)))
				var last := []
				for i in 2:
					var x := HomePet.new()
					g.level.add_child(x)
					x.setup(g, g.level, ["chuff", "trot"][i], 8 + i)
					last.append(x)
				check(last[0].tag.text == "CHUFF" and last[1].tag.text == "TROT", "their names are over them")
				for i in 600:
					for x in last:
						x.step(1.0 / 60)
				check(last[0].body.position.y < 0.5 and last[1].body.position.y < 0.5, "CHUFF rolls and TROT trots")
				ore0 = int(g.ores.iron) + int(g.ores.gold) + int(g.ores.diamond)
				c0 = g.coins
				for x in last:
					x.dig_t = 0.05
				for i in 10:
					for x in last:
						x.step(1.0 / 60)
				check(g.coins == c0 + 6, "CHUFF puffs out 6 coins (%d)" % (g.coins - c0))
				check(int(g.ores.iron) + int(g.ores.gold) + int(g.ores.diamond) == ore0 + 2 and last[1].ores_found == 1, "TROT digs up 2 ore")
				# DING (PINBALL PALACE)
				g.cleared_w["pinball"] = 1
				check(HomePet.owned(g).slice(10) == ["ding"], "PINBALL KRAG brings DING (%s)" % str(HomePet.owned(g)))
				var dg := HomePet.new()
				g.level.add_child(dg)
				dg.setup(g, g.level, "ding", 10)
				check(dg.tag.text == "DING", "his name is over him")
				c0 = g.coins
				dg.dig_t = 0.05
				for i in 10:
					dg.step(1.0 / 60)
				check(g.coins == c0 + 7, "DING rings up 7 coins (%d)" % (g.coins - c0))
				# WADDLES (FROSTY RINK)
				g.cleared_w["rink"] = 1
				check(HomePet.owned(g).slice(11) == ["waddles"], "HOCKEY KRAG brings WADDLES (%s)" % str(HomePet.owned(g)))
				var wd := HomePet.new()
				g.level.add_child(wd)
				wd.setup(g, g.level, "waddles", 11)
				check(wd.tag.text == "WADDLES", "his name is over him")
				c0 = g.coins
				wd.dig_t = 0.05
				for i in 10:
					wd.step(1.0 / 60)
				check(g.coins == c0 + 8, "WADDLES slides you 8 coins (%d)" % (g.coins - c0))
				# DOTTY (GAME NIGHT)
				g.cleared_w["games"] = 1
				check(HomePet.owned(g).slice(12) == ["dotty"], "DOMINO KRAG brings DOTTY (%s)" % str(HomePet.owned(g)))
				var dt2 := HomePet.new()
				g.level.add_child(dt2)
				dt2.setup(g, g.level, "dotty", 12)
				check(dt2.tag.text == "DOTTY", "her name is over her")
				var gems9: int = int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst)
				dt2.dig_t = 0.05
				for i in 10:
					dt2.step(1.0 / 60)
				check(int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst) == gems9 + 1, "DOTTY rolls you a gem")
				# BOUNCY (PLAYGROUND)
				g.cleared_w["playground"] = 1
				check(HomePet.owned(g).slice(13) == ["bouncy"], "TEETER KRAG brings BOUNCY (%s)" % str(HomePet.owned(g)))
				var bn := HomePet.new()
				g.level.add_child(bn)
				bn.setup(g, g.level, "bouncy", 13)
				check(bn.tag.text == "BOUNCY", "his name is over him")
				c0 = g.coins
				bn.dig_t = 0.05
				for i in 10:
					bn.step(1.0 / 60)
				check(g.coins == c0 + 9, "BOUNCY bounces you 9 coins (%d)" % (g.coins - c0))
				# QUACKERS (BUBBLE BATH)
				g.cleared_w["bath"] = 1
				check(HomePet.owned(g).slice(14) == ["quackers"], "MUCKY KRAG brings QUACKERS (%s)" % str(HomePet.owned(g)))
				var qk := HomePet.new()
				g.level.add_child(qk)
				qk.setup(g, g.level, "quackers", 14)
				check(qk.tag.text == "QUACKERS", "his name is over him")
				c0 = g.coins
				qk.dig_t = 0.05
				for i in 10:
					qk.step(1.0 / 60)
				check(g.coins == c0 + 10, "QUACKERS finds you 10 coins (%d)" % (g.coins - c0))
				# POPSY (FUN HOUSE)
				g.cleared_w["funhouse"] = 1
				check(HomePet.owned(g).slice(15) == ["popsy"], "GIGGLE KRAG brings POPSY (%s)" % str(HomePet.owned(g)))
				var pp := HomePet.new()
				g.level.add_child(pp)
				pp.setup(g, g.level, "popsy", 15)
				check(pp.tag.text == "POPSY", "her name is over her")
				var gems10: int = int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst)
				pp.dig_t = 0.05
				for i in 10:
					pp.step(1.0 / 60)
				check(int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst) == gems10 + 1, "POPSY pops up with a gem")
				# MOCHI (NINJA GARDEN)
				g.cleared_w["ninja"] = 1
				check(HomePet.owned(g).slice(16) == ["mochi"], "NINJA KRAG brings MOCHI (%s)" % str(HomePet.owned(g)))
				var mo := HomePet.new()
				g.level.add_child(mo)
				mo.setup(g, g.level, "mochi", 16)
				check(mo.tag.text == "MOCHI", "her name is over her")
				var coins11: int = g.coins
				mo.dig_t = 0.05
				for i in 10:
					mo.step(1.0 / 60)
				check(g.coins == coins11 + 11, "MOCHI finds 11 coins (%d)" % (g.coins - coins11))
				# PUFF (WINDY HILL)
				g.cleared_w["windy"] = 1
				check(HomePet.owned(g).slice(17) == ["puff"], "BALLOON KRAG brings PUFF (%s)" % str(HomePet.owned(g)))
				var pf := HomePet.new()
				g.level.add_child(pf)
				pf.setup(g, g.level, "puff", 17)
				check(pf.tag.text == "PUFF", "his name is over him")
				var coins12: int = g.coins
				pf.dig_t = 0.05
				for i in 10:
					pf.step(1.0 / 60)
				check(g.coins == coins12 + 12, "PUFF blows 12 coins your way (%d)" % (g.coins - coins12))
				# BOLTS (JUNKYARD)
				g.cleared_w["junk"] = 1
				check(HomePet.owned(g).slice(18) == ["bolts"], "JUNK KRAG brings BOLTS (%s)" % str(HomePet.owned(g)))
				var bo := HomePet.new()
				g.level.add_child(bo)
				bo.setup(g, g.level, "bolts", 18)
				check(bo.tag.text == "BOLTS", "his name is over him")
				var gems18: int = int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst)
				bo.dig_t = 0.05
				for i in 10:
					bo.step(1.0 / 60)
				check(int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst) == gems18 + 1, "BOLTS digs up a gem")
				# PIGGLES (SUNNY FARM)
				g.cleared_w["farm"] = 1
				check(HomePet.owned(g).slice(19) == ["piggles"], "FARMER KRAG brings PIGGLES (%s)" % str(HomePet.owned(g)))
				var pg := HomePet.new()
				g.level.add_child(pg)
				pg.setup(g, g.level, "piggles", 19)
				check(pg.tag.text == "PIGGLES", "her name is over her")
				var coins19: int = g.coins
				pg.dig_t = 0.05
				for i in 10:
					pg.step(1.0 / 60)
				check(g.coins == coins19 + 12, "PIGGLES sniffs out 12 coins (%d)" % (g.coins - coins19))
				# RIBBY (WIZARD WOODS)
				g.cleared_w["wizard"] = 1
				check(HomePet.owned(g).slice(20) == ["ribby"], "WIZARD KRAG brings RIBBY (%s)" % str(HomePet.owned(g)))
				var rb := HomePet.new()
				g.level.add_child(rb)
				rb.setup(g, g.level, "ribby", 20)
				check(rb.tag.text == "RIBBY", "his name is over him")
				var gems20: int = int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst)
				rb.dig_t = 0.05
				for i in 10:
					rb.step(1.0 / 60)
				check(int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst) == gems20 + 1, "RIBBY finds a gem")
				# ZIGGY (SAFARI SAVANNA)
				g.cleared_w["safari"] = 1
				check(HomePet.owned(g).slice(21) == ["ziggy"], "LION KRAG brings ZIGGY (%s)" % str(HomePet.owned(g)))
				var zg := HomePet.new()
				g.level.add_child(zg)
				zg.setup(g, g.level, "ziggy", 21)
				check(zg.tag.text == "ZIGGY", "her name is over her")
				var coins21: int = g.coins
				zg.dig_t = 0.05
				for i in 10:
					zg.step(1.0 / 60)
				check(g.coins == coins21 + 13, "ZIGGY finds 13 coins (%d)" % (g.coins - coins21))
				# SNIPPY (CORAL REEF)
				g.cleared_w["reef"] = 1
				check(HomePet.owned(g).slice(22) == ["snippy"], "OCTO KRAG brings SNIPPY (%s)" % str(HomePet.owned(g)))
				var sn := HomePet.new()
				g.level.add_child(sn)
				sn.setup(g, g.level, "snippy", 22)
				check(sn.tag.text == "SNIPPY", "his name is over him")
				var coins22: int = g.coins
				sn.dig_t = 0.05
				for i in 10:
					sn.step(1.0 / 60)
				check(g.coins == coins22 + 14, "SNIPPY finds 14 coins (%d)" % (g.coins - coins22))
				# SNOOZY (DREAMLAND)
				g.cleared_w["dream"] = 1
				check(HomePet.owned(g).slice(23) == ["snoozy"], "PAJAMA KRAG brings SNOOZY (%s)" % str(HomePet.owned(g)))
				var sz := HomePet.new()
				g.level.add_child(sz)
				sz.setup(g, g.level, "snoozy", 23)
				check(sz.tag.text == "SNOOZY", "her name is over her")
				var coins23: int = g.coins
				sz.dig_t = 0.05
				for i in 10:
					sz.step(1.0 / 60)
				check(g.coins == coins23 + 15, "SNOOZY finds 15 coins (%d)" % (g.coins - coins23))
				# SPRINKLES (PARTY TOWN)
				g.cleared_w["party"] = 1
				check(HomePet.owned(g).slice(24) == ["sprinkles"], "PARTY KRAG brings SPRINKLES (%s)" % str(HomePet.owned(g)))
				var sp := HomePet.new()
				g.level.add_child(sp)
				sp.setup(g, g.level, "sprinkles", 24)
				check(sp.tag.text == "SPRINKLES", "her name is over her")
				var coins24: int = g.coins
				sp.dig_t = 0.05
				for i in 10:
					sp.step(1.0 / 60)
				check(g.coins == coins24 + 16, "SPRINKLES finds 16 coins (%d)" % (g.coins - coins24))
				# BUTTON (MUSHROOM FOREST)
				g.cleared_w["shroom"] = 1
				check(HomePet.owned(g).slice(25) == ["button"], "SHROOM KRAG brings BUTTON (%s)" % str(HomePet.owned(g)))
				var bt := HomePet.new()
				g.level.add_child(bt)
				bt.setup(g, g.level, "button", 25)
				check(bt.tag.text == "BUTTON", "his name is over him")
				var coins25: int = g.coins
				bt.dig_t = 0.05
				for i in 10:
					bt.step(1.0 / 60)
				check(g.coins == coins25 + 17, "BUTTON finds 17 coins (%d)" % (g.coins - coins25))
				# SUNDAE (ICE CREAM ISLAND)
				g.cleared_w["icecream"] = 1
				check(HomePet.owned(g).slice(26) == ["sundae"], "SCOOP KRAG brings SUNDAE (%s)" % str(HomePet.owned(g)))
				var su := HomePet.new()
				g.level.add_child(su)
				su.setup(g, g.level, "sundae", 26)
				check(su.tag.text == "SUNDAE", "her name is over her")
				var coins26: int = g.coins
				su.dig_t = 0.05
				for i in 10:
					su.step(1.0 / 60)
				check(g.coins == coins26 + 17, "SUNDAE finds 17 coins (%d)" % (g.coins - coins26))
				# DOODLE (ART PARK)
				g.cleared_w["artpark"] = 1
				check(HomePet.owned(g).slice(27) == ["doodle"], "PAINT KRAG brings DOODLE (%s)" % str(HomePet.owned(g)))
				var dd := HomePet.new()
				g.level.add_child(dd)
				dd.setup(g, g.level, "doodle", 27)
				check(dd.tag.text == "DOODLE", "his name is over him")
				var coins27: int = g.coins
				dd.dig_t = 0.05
				for i in 10:
					dd.step(1.0 / 60)
				check(g.coins == coins27 + 18, "DOODLE finds 18 coins (%d)" % (g.coins - coins27))
				# ZIP (ALIEN PLANET)
				g.cleared_w["alien"] = 1
				check(HomePet.owned(g).slice(28) == ["zip"], "ZORP KRAG brings ZIP (%s)" % str(HomePet.owned(g)))
				var zp := HomePet.new()
				g.level.add_child(zp)
				zp.setup(g, g.level, "zip", 28)
				check(zp.tag.text == "ZIP", "his name is over him")
				var coins28: int = g.coins
				zp.dig_t = 0.05
				for i in 10:
					zp.step(1.0 / 60)
				check(g.coins == coins28 + 18, "ZIP finds 18 coins (%d)" % (g.coins - coins28))
				# PEPPER (PIZZA PLAZA)
				g.cleared_w["pizza"] = 1
				check(HomePet.owned(g).slice(29) == ["pepper"], "PIZZA KRAG brings PEPPER (%s)" % str(HomePet.owned(g)))
				var pz := HomePet.new()
				g.level.add_child(pz)
				pz.setup(g, g.level, "pepper", 29)
				check(pz.tag.text == "PEPPER", "her name is over her")
				var coins29: int = g.coins
				pz.dig_t = 0.05
				for i in 10:
					pz.step(1.0 / 60)
				check(g.coins == coins29 + 19, "PEPPER finds 19 coins (%d)" % (g.coins - coins29))
				# SCARAB (PYRAMID SANDS)
				g.cleared_w["pyramid"] = 1
				check(HomePet.owned(g).slice(30) == ["scarab"], "PHARAOH KRAG brings SCARAB (%s)" % str(HomePet.owned(g)))
				var sb := HomePet.new()
				g.level.add_child(sb)
				sb.setup(g, g.level, "scarab", 30)
				check(sb.tag.text == "SCARAB", "his name is over him")
				var coins30: int = g.coins
				sb.dig_t = 0.05
				for i in 10:
					sb.step(1.0 / 60)
				check(g.coins == coins30 + 19, "SCARAB finds 19 coins (%d)" % (g.coins - coins30))
				# EMBER (DRAGON PEAKS)
				g.cleared_w["dragon"] = 1
				check(HomePet.owned(g).slice(31) == ["ember"], "DRAGON KRAG brings EMBER (%s)" % str(HomePet.owned(g)))
				var em := HomePet.new()
				g.level.add_child(em)
				em.setup(g, g.level, "ember", 31)
				check(em.tag.text == "EMBER", "her name is over her")
				var coins31: int = g.coins
				em.dig_t = 0.05
				for i in 10:
					em.step(1.0 / 60)
				check(g.coins == coins31 + 20, "EMBER finds 20 coins (%d)" % (g.coins - coins31))
				# CAPEY (HERO CITY)
				g.cleared_w["herocity"] = 1
				check(HomePet.owned(g).slice(32) == ["capey"], "CAPE KRAG brings CAPEY (%s)" % str(HomePet.owned(g)))
				var cp := HomePet.new()
				g.level.add_child(cp)
				cp.setup(g, g.level, "capey", 32)
				check(cp.tag.text == "CAPEY", "his name is over him")
				var coins32: int = g.coins
				cp.dig_t = 0.05
				for i in 10:
					cp.step(1.0 / 60)
				check(g.coins == coins32 + 20, "CAPEY finds 20 coins (%d)" % (g.coins - coins32))
				# BLEEP (ROBOT LAB)
				g.cleared_w["robolab"] = 1
				check(HomePet.owned(g).slice(33) == ["bleep"], "BOLT KRAG brings BLEEP (%s)" % str(HomePet.owned(g)))
				var bl := HomePet.new()
				g.level.add_child(bl)
				bl.setup(g, g.level, "bleep", 33)
				check(bl.tag.text == "BLEEP", "its name is over it")
				var coins33: int = g.coins
				bl.dig_t = 0.05
				for i in 10:
					bl.step(1.0 / 60)
				check(g.coins == coins33 + 21, "BLEEP finds 21 coins (%d)" % (g.coins - coins33))
				# OLLIE (SKATE PARK)
				g.cleared_w["skatepark"] = 1
				check(HomePet.owned(g).slice(34) == ["ollie"], "SKATER KRAG brings OLLIE (%s)" % str(HomePet.owned(g)))
				var ol := HomePet.new()
				g.level.add_child(ol)
				ol.setup(g, g.level, "ollie", 34)
				check(ol.tag.text == "OLLIE", "his name is over him")
				var coins34: int = g.coins
				ol.dig_t = 0.05
				for i in 10:
					ol.step(1.0 / 60)
				check(g.coins == coins34 + 21, "OLLIE finds 21 coins (%d)" % (g.coins - coins34))
				# TURBO (MONSTER TRUCK RALLY)
				g.cleared_w["trucks"] = 1
				check(HomePet.owned(g).slice(35) == ["turbo"], "TRUCK KRAG brings TURBO (%s)" % str(HomePet.owned(g)))
				var tb := HomePet.new()
				g.level.add_child(tb)
				tb.setup(g, g.level, "turbo", 35)
				check(tb.tag.text == "TURBO", "its name is over it")
				var coins35: int = g.coins
				tb.dig_t = 0.05
				for i in 10:
					tb.step(1.0 / 60)
				check(g.coins == coins35 + 22, "TURBO finds 22 coins (%d)" % (g.coins - coins35))
				# SQUISH (GOOEY GULCH)
				g.cleared_w["gooey"] = 1
				check(HomePet.owned(g).slice(36) == ["squish"], "GOOP KRAG brings SQUISH (%s)" % str(HomePet.owned(g)))
				var sqp := HomePet.new()
				g.level.add_child(sqp)
				sqp.setup(g, g.level, "squish", 36)
				check(sqp.tag.text == "SQUISH", "its name is over it")
				var coins36: int = g.coins
				sqp.dig_t = 0.05
				for i in 10:
					sqp.step(1.0 / 60)
				check(g.coins == coins36 + 22, "SQUISH finds 22 coins (%d)" % (g.coins - coins36))
				# ROLLO (MOVIE STUDIO)
				g.cleared_w["studio"] = 1
				check(HomePet.owned(g).slice(37) == ["rollo"], "MOVIE KRAG brings ROLLO (%s)" % str(HomePet.owned(g)))
				var rl := HomePet.new()
				g.level.add_child(rl)
				rl.setup(g, g.level, "rollo", 37)
				check(rl.tag.text == "ROLLO", "its name is over it")
				var coins37: int = g.coins
				rl.dig_t = 0.05
				for i in 10:
					rl.step(1.0 / 60)
				check(g.coins == coins37 + 23, "ROLLO finds 23 coins (%d)" % (g.coins - coins37))
				# FRECKLES (FIRE STATION)
				g.cleared_w["firestation"] = 1
				check(HomePet.owned(g).slice(38) == ["freckles"], "SMOKY KRAG brings FRECKLES (%s)" % str(HomePet.owned(g)))
				var frk := HomePet.new()
				g.level.add_child(frk)
				frk.setup(g, g.level, "freckles", 38)
				check(frk.tag.text == "FRECKLES", "its name is over it")
				var coins38: int = g.coins
				frk.dig_t = 0.05
				for i in 10:
					frk.step(1.0 / 60)
				check(g.coins == coins38 + 23, "FRECKLES finds 23 coins (%d)" % (g.coins - coins38))
				# DOZER (CONSTRUCTION SITE)
				g.cleared_w["construction"] = 1
				check(HomePet.owned(g).slice(39) == ["dozer"], "DIGGER KRAG brings DOZER (%s)" % str(HomePet.owned(g)))
				var dzr := HomePet.new()
				g.level.add_child(dzr)
				dzr.setup(g, g.level, "dozer", 39)
				check(dzr.tag.text == "DOZER", "its name is over it")
				var coins39: int = g.coins
				dzr.dig_t = 0.05
				for i in 10:
					dzr.step(1.0 / 60)
				check(g.coins == coins39 + 24, "DOZER finds 24 coins (%d)" % (g.coins - coins39))
				# HAZEL (TREEHOUSE FOREST)
				g.cleared_w["treehouse"] = 1
				check(HomePet.owned(g).slice(40) == ["hazel"], "SQUIRREL KRAG brings HAZEL (%s)" % str(HomePet.owned(g)))
				var hzl := HomePet.new()
				g.level.add_child(hzl)
				hzl.setup(g, g.level, "hazel", 40)
				check(hzl.tag.text == "HAZEL", "its name is over it")
				var coins40: int = g.coins
				hzl.dig_t = 0.05
				for i in 10:
					hzl.step(1.0 / 60)
				check(g.coins == coins40 + 24, "HAZEL finds 24 coins (%d)" % (g.coins - coins40))
				# MUFFIN (BAKERY)
				g.cleared_w["bakery"] = 1
				check(HomePet.owned(g).slice(41) == ["muffin"], "BAKER KRAG brings MUFFIN (%s)" % str(HomePet.owned(g)))
				var mfn := HomePet.new()
				g.level.add_child(mfn)
				mfn.setup(g, g.level, "muffin", 41)
				check(mfn.tag.text == "MUFFIN", "its name is over it")
				var coins41: int = g.coins
				mfn.dig_t = 0.05
				for i in 10:
					mfn.step(1.0 / 60)
				check(g.coins == coins41 + 25, "MUFFIN finds 25 coins (%d)" % (g.coins - coins41))
				# STARLA (UNICORN MEADOW)
				g.cleared_w["unicorn"] = 1
				check(HomePet.owned(g).slice(42) == ["starla"], "UNICORN KRAG brings STARLA (%s)" % str(HomePet.owned(g)))
				var stl := HomePet.new()
				g.level.add_child(stl)
				stl.setup(g, g.level, "starla", 42)
				check(stl.tag.text == "STARLA", "its name is over it")
				var coins42: int = g.coins
				stl.dig_t = 0.05
				for i in 10:
					stl.step(1.0 / 60)
				check(g.coins == coins42 + 25, "STARLA finds 25 coins (%d)" % (g.coins - coins42))
				# WAGGY (PUPPY PARK)
				g.cleared_w["puppy"] = 1
				check(HomePet.owned(g).slice(43) == ["waggy"], "PUPPY KRAG brings WAGGY (%s)" % str(HomePet.owned(g)))
				var wgy := HomePet.new()
				g.level.add_child(wgy)
				wgy.setup(g, g.level, "waggy", 43)
				check(wgy.tag.text == "WAGGY", "its name is over it")
				var coins43: int = g.coins
				wgy.dig_t = 0.05
				for i in 10:
					wgy.step(1.0 / 60)
				check(g.coins == coins43 + 26, "WAGGY finds 26 coins (%d)" % (g.coins - coins43))
				# SNIFFY (POLICE STATION)
				g.cleared_w["police"] = 1
				check(HomePet.owned(g).slice(44) == ["sniffy"], "ROBBER KRAG brings SNIFFY (%s)" % str(HomePet.owned(g)))
				var snf := HomePet.new()
				g.level.add_child(snf)
				snf.setup(g, g.level, "sniffy", 44)
				check(snf.tag.text == "SNIFFY", "its name is over it")
				var coins44: int = g.coins
				snf.dig_t = 0.05
				for i in 10:
					snf.step(1.0 / 60)
				check(g.coins == coins44 + 26, "SNIFFY finds 26 coins (%d)" % (g.coins - coins44))
				# SHELBY (GO-KART RACEWAY)
				g.cleared_w["raceway"] = 1
				check(HomePet.owned(g).slice(45) == ["shelby"], "SPEEDY KRAG brings SHELBY (%s)" % str(HomePet.owned(g)))
				var shb := HomePet.new()
				g.level.add_child(shb)
				shb.setup(g, g.level, "shelby", 45)
				check(shb.tag.text == "SHELBY", "its name is over it")
				var coins45: int = g.coins
				shb.dig_t = 0.05
				for i in 10:
					shb.step(1.0 / 60)
				check(g.coins == coins45 + 27, "SHELBY finds 27 coins (%d)" % (g.coins - coins45))
				# CUBBY (CAMPSITE)
				g.cleared_w["campsite"] = 1
				check(HomePet.owned(g).slice(46) == ["cubby"], "BEAR KRAG brings CUBBY (%s)" % str(HomePet.owned(g)))
				var cub := HomePet.new()
				g.level.add_child(cub)
				cub.setup(g, g.level, "cubby", 46)
				check(cub.tag.text == "CUBBY", "its name is over it")
				var coins46: int = g.coins
				cub.dig_t = 0.05
				for i in 10:
					cub.step(1.0 / 60)
				check(g.coins == coins46 + 27, "CUBBY finds 27 coins (%d)" % (g.coins - coins46))
				# BLINKY (NORTH POLE)
				g.cleared_w["northpole"] = 1
				check(HomePet.owned(g).slice(47) == ["blinky"], "ELF KRAG brings BLINKY (%s)" % str(HomePet.owned(g)))
				var bly := HomePet.new()
				g.level.add_child(bly)
				bly.setup(g, g.level, "blinky", 47)
				check(bly.tag.text == "BLINKY", "its name is over it")
				var coins47: int = g.coins
				bly.dig_t = 0.05
				for i in 10:
					bly.step(1.0 / 60)
				check(g.coins == coins47 + 28, "BLINKY finds 28 coins (%d)" % (g.coins - coins47))
				# HOOTIE (STORYBOOK LIBRARY)
				g.cleared_w["library"] = 1
				check(HomePet.owned(g).slice(48) == ["hootie"], "BOOKWORM KRAG brings HOOTIE (%s)" % str(HomePet.owned(g)))
				var hoo := HomePet.new()
				g.level.add_child(hoo)
				hoo.setup(g, g.level, "hootie", 48)
				check(hoo.tag.text == "HOOTIE", "its name is over it")
				var coins48: int = g.coins
				hoo.dig_t = 0.05
				for i in 10:
					hoo.step(1.0 / 60)
				check(g.coins == coins48 + 28, "HOOTIE finds 28 coins (%d)" % (g.coins - coins48))
				# BINKY (MAGIC SHOW)
				g.cleared_w["magicshow"] = 1
				check(HomePet.owned(g).slice(49) == ["binky"], "MAGICIAN KRAG brings BINKY (%s)" % str(HomePet.owned(g)))
				var bnk := HomePet.new()
				g.level.add_child(bnk)
				bnk.setup(g, g.level, "binky", 49)
				check(bnk.tag.text == "BINKY", "its name is over it")
				var coins49: int = g.coins
				bnk.dig_t = 0.05
				for i in 10:
					bnk.step(1.0 / 60)
				check(g.coins == coins49 + 29, "BINKY finds 29 coins (%d)" % (g.coins - coins49))
				# SWIRLY (THEME PARK)
				g.cleared_w["themepark"] = 1
				check(HomePet.owned(g).slice(50) == ["swirly"], "COASTER KRAG brings SWIRLY (%s)" % str(HomePet.owned(g)))
				var swl := HomePet.new()
				g.level.add_child(swl)
				swl.setup(g, g.level, "swirly", 50)
				check(swl.tag.text == "SWIRLY", "its name is over it")
				var coins50: int = g.coins
				swl.dig_t = 0.05
				for i in 10:
					swl.step(1.0 / 60)
				check(g.coins == coins50 + 29, "SWIRLY finds 29 coins (%d)" % (g.coins - coins50))
				# OTTIE (SUBMARINE BAY)
				g.cleared_w["subbay"] = 1
				check(HomePet.owned(g).slice(51) == ["ottie"], "SUB KRAG brings OTTIE (%s)" % str(HomePet.owned(g)))
				var ott := HomePet.new()
				g.level.add_child(ott)
				ott.setup(g, g.level, "ottie", 51)
				check(ott.tag.text == "OTTIE", "its name is over it")
				var coins51: int = g.coins
				ott.dig_t = 0.05
				for i in 10:
					ott.step(1.0 / 60)
				check(g.coins == coins51 + 30, "OTTIE finds 30 coins (%d)" % (g.coins - coins51))
				# COSMO (SPACE STATION)
				g.cleared_w["spacestation"] = 1
				check(HomePet.owned(g).slice(52) == ["cosmo"], "ASTRO KRAG brings COSMO (%s)" % str(HomePet.owned(g)))
				var cmo := HomePet.new()
				g.level.add_child(cmo)
				cmo.setup(g, g.level, "cosmo", 52)
				check(cmo.tag.text == "COSMO", "its name is over it")
				var coins52: int = g.coins
				cmo.dig_t = 0.05
				for i in 10:
					cmo.step(1.0 / 60)
				check(g.coins == coins52 + 31, "COSMO finds 31 coins (%d)" % (g.coins - coins52))
				# BYTE (PIXEL PARK)
				g.cleared_w["pixelpark"] = 1
				check(HomePet.owned(g).slice(53) == ["byte"], "PIXEL KRAG brings BYTE (%s)" % str(HomePet.owned(g)))
				var byt := HomePet.new()
				g.level.add_child(byt)
				byt.setup(g, g.level, "byte", 53)
				check(byt.tag.text == "BYTE", "its name is over it")
				var coins53: int = g.coins
				byt.dig_t = 0.05
				for i in 10:
					byt.step(1.0 / 60)
				check(g.coins == coins53 + 32, "BYTE finds 32 coins (%d)" % (g.coins - coins53))
				# MALLOW (CHOCOLATE FACTORY)
				g.cleared_w["chocofactory"] = 1
				check(HomePet.owned(g).slice(54) == ["mallow"], "CHOCO KRAG brings MALLOW (%s)" % str(HomePet.owned(g)))
				var mlw := HomePet.new()
				g.level.add_child(mlw)
				mlw.setup(g, g.level, "mallow", 54)
				check(mlw.tag.text == "MALLOW", "its name is over it")
				var coins54: int = g.coins
				mlw.dig_t = 0.05
				for i in 10:
					mlw.step(1.0 / 60)
				check(g.coins == coins54 + 33, "MALLOW finds 33 coins (%d)" % (g.coins - coins54))
				# FLUTTERBY (RAINBOW HILLS)
				g.cleared_w["rainbowhills"] = 1
				check(HomePet.owned(g).slice(55) == ["flutterby"], "RAINBOW KRAG brings FLUTTERBY (%s)" % str(HomePet.owned(g)))
				var flb := HomePet.new()
				g.level.add_child(flb)
				flb.setup(g, g.level, "flutterby", 55)
				check(flb.tag.text == "FLUTTERBY", "its name is over it")
				var coins55: int = g.coins
				flb.dig_t = 0.05
				for i in 10:
					flb.step(1.0 / 60)
				check(g.coins == coins55 + 34, "FLUTTERBY finds 34 coins (%d)" % (g.coins - coins55))
				# GLIMMER (NIGHT FOREST)
				g.cleared_w["nightforest"] = 1
				check(HomePet.owned(g).slice(56) == ["glimmer"], "OWL KRAG brings GLIMMER (%s)" % str(HomePet.owned(g)))
				var glm := HomePet.new()
				g.level.add_child(glm)
				glm.setup(g, g.level, "glimmer", 56)
				check(glm.tag.text == "GLIMMER", "its name is over it")
				var coins56: int = g.coins
				glm.dig_t = 0.05
				for i in 10:
					glm.step(1.0 / 60)
				check(g.coins == coins56 + 35, "GLIMMER finds 35 coins (%d)" % (g.coins - coins56))
				# MITTENS (KITTY TOWN)
				g.cleared_w["kittytown"] = 1
				check(HomePet.owned(g).slice(57) == ["mittens"], "KITTY KRAG brings MITTENS (%s)" % str(HomePet.owned(g)))
				var mtn := HomePet.new()
				g.level.add_child(mtn)
				mtn.setup(g, g.level, "mittens", 57)
				check(mtn.tag.text == "MITTENS", "its name is over it")
				var coins57: int = g.coins
				mtn.dig_t = 0.05
				for i in 10:
					mtn.step(1.0 / 60)
				check(g.coins == coins57 + 36, "MITTENS finds 36 coins (%d)" % (g.coins - coins57))
				# PIPER (SKY AIRPORT)
				g.cleared_w["airport"] = 1
				check(HomePet.owned(g).slice(58) == ["piper"], "PILOT KRAG brings PIPER (%s)" % str(HomePet.owned(g)))
				var ppr := HomePet.new()
				g.level.add_child(ppr)
				ppr.setup(g, g.level, "piper", 58)
				check(ppr.tag.text == "PIPER", "its name is over it")
				var coins58: int = g.coins
				ppr.dig_t = 0.05
				for i in 10:
					ppr.step(1.0 / 60)
				check(g.coins == coins58 + 37, "PIPER finds 37 coins (%d)" % (g.coins - coins58))
				# CHEWY (GUMBALL LAND)
				g.cleared_w["gumland"] = 1
				check(HomePet.owned(g).slice(59) == ["chewy"], "GUMBALL KRAG brings CHEWY (%s)" % str(HomePet.owned(g)))
				var chw := HomePet.new()
				g.level.add_child(chw)
				chw.setup(g, g.level, "chewy", 59)
				check(chw.tag.text == "CHEWY", "its name is over it")
				var coins59: int = g.coins
				chw.dig_t = 0.05
				for i in 10:
					chw.step(1.0 / 60)
				check(g.coins == coins59 + 38, "CHEWY finds 38 coins (%d)" % (g.coins - coins59))
				# HOPSY (FROGGY POND)
				g.cleared_w["frogpond"] = 1
				check(HomePet.owned(g).slice(60) == ["hopsy"], "FROG KRAG brings HOPSY (%s)" % str(HomePet.owned(g)))
				var hps := HomePet.new()
				g.level.add_child(hps)
				hps.setup(g, g.level, "hopsy", 60)
				check(hps.tag.text == "HOPSY", "its name is over it")
				var coins60: int = g.coins
				hps.dig_t = 0.05
				for i in 10:
					hps.step(1.0 / 60)
				check(g.coins == coins60 + 39, "HOPSY finds 39 coins (%d)" % (g.coins - coins60))
				# CHIRPY (BREAKFAST TOWN)
				g.cleared_w["breakfast"] = 1
				check(HomePet.owned(g).slice(61) == ["chirpy"], "WAFFLE KRAG brings CHIRPY (%s)" % str(HomePet.owned(g)))
				var chp := HomePet.new()
				g.level.add_child(chp)
				chp.setup(g, g.level, "chirpy", 61)
				check(chp.tag.text == "CHIRPY", "its name is over it")
				var coins61: int = g.coins
				chp.dig_t = 0.05
				for i in 10:
					chp.step(1.0 / 60)
				check(g.coins == coins61 + 40, "CHIRPY finds 40 coins (%d)" % (g.coins - coins61))
				# NUTMEG (SUPER MARKET)
				g.cleared_w["market"] = 1
				check(HomePet.owned(g).slice(62) == ["nutmeg"], "SHOPPER KRAG brings NUTMEG (%s)" % str(HomePet.owned(g)))
				var ntm := HomePet.new()
				g.level.add_child(ntm)
				ntm.setup(g, g.level, "nutmeg", 62)
				check(ntm.tag.text == "NUTMEG", "its name is over it")
				var coins62: int = g.coins
				ntm.dig_t = 0.05
				for i in 10:
					ntm.step(1.0 / 60)
				check(g.coins == coins62 + 41, "NUTMEG finds 41 coins (%d)" % (g.coins - coins62))
				# INCHY (SCHOOL YARD)
				g.cleared_w["school"] = 1
				check(HomePet.owned(g).slice(63) == ["inchy"], "TEACHER KRAG brings INCHY (%s)" % str(HomePet.owned(g)))
				var inc := HomePet.new()
				g.level.add_child(inc)
				inc.setup(g, g.level, "inchy", 63)
				check(inc.tag.text == "INCHY", "its name is over it")
				var coins63: int = g.coins
				inc.dig_t = 0.05
				for i in 10:
					inc.step(1.0 / 60)
				check(g.coins == coins63 + 42, "INCHY finds 42 coins (%d)" % (g.coins - coins63))
				# BLIPPY (BLUE BOMB FACTORY)
				g.cleared_w["bombfactory"] = 1
				check(HomePet.owned(g).slice(64) == ["blippy"], "MEGA BOMB KRAG brings BLIPPY (%s)" % str(HomePet.owned(g)))
				var fz := HomePet.new()
				g.level.add_child(fz)
				fz.setup(g, g.level, "blippy", 64)
				check(fz.tag.text == "BLIPPY", "its name is over it")
				var coins64: int = g.coins
				fz.dig_t = 0.05
				for i in 10:
					fz.step(1.0 / 60)
				check(g.coins == coins64 + 43, "BLIPPY finds 43 coins (%d)" % (g.coins - coins64))
				# SPROUT (PIPE LAND)
				g.cleared_w["pipeland"] = 1
				check(HomePet.owned(g).slice(65) == ["sprout"], "CHOMPER KRAG brings SPROUT (%s)" % str(HomePet.owned(g)))
				var pet65 := HomePet.new()
				g.level.add_child(pet65)
				pet65.setup(g, g.level, "sprout", 65)
				check(pet65.tag.text == "SPROUT", "its name is over it")
				var coins65: int = g.coins
				pet65.dig_t = 0.05
				for i in 10:
					pet65.step(1.0 / 60)
				check(g.coins == coins65 + 44, "SPROUT finds 44 coins (%d)" % (g.coins - coins65))
				# SOCKY (LAUNDRY LAND)
				g.cleared_w["laundry"] = 1
				check(HomePet.owned(g).slice(66) == ["socky"], "SOCK KRAG brings SOCKY (%s)" % str(HomePet.owned(g)))
				var pet66 := HomePet.new()
				g.level.add_child(pet66)
				pet66.setup(g, g.level, "socky", 66)
				check(pet66.tag.text == "SOCKY", "its name is over it")
				var coins66: int = g.coins
				pet66.dig_t = 0.05
				for i in 10:
					pet66.step(1.0 / 60)
				check(g.coins == coins66 + 45, "SOCKY finds 45 coins (%d)" % (g.coins - coins66))
				# DRIPPY (RAINY DAY TOWN)
				g.cleared_w["rainyday"] = 1
				check(HomePet.owned(g).slice(67) == ["drippy"], "STORM KRAG brings DRIPPY (%s)" % str(HomePet.owned(g)))
				var pet67 := HomePet.new()
				g.level.add_child(pet67)
				pet67.setup(g, g.level, "drippy", 67)
				check(pet67.tag.text == "DRIPPY", "its name is over it")
				var coins67: int = g.coins
				pet67.dig_t = 0.05
				for i in 10:
					pet67.step(1.0 / 60)
				check(g.coins == coins67 + 46, "DRIPPY finds 46 coins (%d)" % (g.coins - coins67))
				# DIMPLES (MINI GOLF)
				g.cleared_w["minigolf"] = 1
				check(HomePet.owned(g).slice(68) == ["dimples"], "GOLFER KRAG brings DIMPLES (%s)" % str(HomePet.owned(g)))
				var pet68 := HomePet.new()
				g.level.add_child(pet68)
				pet68.setup(g, g.level, "dimples", 68)
				check(pet68.tag.text == "DIMPLES", "its name is over it")
				var coins68: int = g.coins
				pet68.dig_t = 0.05
				for i in 10:
					pet68.step(1.0 / 60)
				check(g.coins == coins68 + 47, "DIMPLES finds 47 coins (%d)" % (g.coins - coins68))
				# FLAKEY (SNOWBALL FORT)
				g.cleared_w["snowfort"] = 1
				check(HomePet.owned(g).slice(69) == ["flakey"], "SNOWBALL KRAG brings FLAKEY (%s)" % str(HomePet.owned(g)))
				var pet69 := HomePet.new()
				g.level.add_child(pet69)
				pet69.setup(g, g.level, "flakey", 69)
				check(pet69.tag.text == "FLAKEY", "its name is over it")
				var coins69: int = g.coins
				pet69.dig_t = 0.05
				for i in 10:
					pet69.step(1.0 / 60)
				check(g.coins == coins69 + 48, "FLAKEY finds 48 coins (%d)" % (g.coins - coins69))
				# SPECKLE (SNEEZY GARDEN)
				g.cleared_w["pollenpark"] = 1
				check(HomePet.owned(g).slice(70) == ["speckle"], "BLOSSOM KRAG brings SPECKLE (%s)" % str(HomePet.owned(g)))
				var pet70 := HomePet.new()
				g.level.add_child(pet70)
				pet70.setup(g, g.level, "speckle", 70)
				check(pet70.tag.text == "SPECKLE", "its name is over it")
				var coins70: int = g.coins
				pet70.dig_t = 0.05
				for i in 10:
					pet70.step(1.0 / 60)
				check(g.coins == coins70 + 49, "SPECKLE finds 49 coins (%d)" % (g.coins - coins70))
				# PINO (TIKI ISLAND)
				g.cleared_w["tiki"] = 1
				check(HomePet.owned(g).slice(71) == ["pino"], "TIKI KRAG brings PINO (%s)" % str(HomePet.owned(g)))
				var pet71 := HomePet.new()
				g.level.add_child(pet71)
				pet71.setup(g, g.level, "pino", 71)
				check(pet71.tag.text == "PINO", "its name is over it")
				var coins71: int = g.coins
				pet71.dig_t = 0.05
				for i in 10:
					pet71.step(1.0 / 60)
				check(g.coins == coins71 + 50, "PINO finds 50 coins (%d)" % (g.coins - coins71))
				# PICKLES (BURGER DINER)
				g.cleared_w["diner"] = 1
				check(HomePet.owned(g).slice(72) == ["pickles"], "BURGER KRAG brings PICKLES (%s)" % str(HomePet.owned(g)))
				var pet72 := HomePet.new()
				g.level.add_child(pet72)
				pet72.setup(g, g.level, "pickles", 72)
				check(pet72.tag.text == "PICKLES", "its name is over it")
				var coins72: int = g.coins
				pet72.dig_t = 0.05
				for i in 10:
					pet72.step(1.0 / 60)
				check(g.coins == coins72 + 51, "PICKLES finds 51 coins (%d)" % (g.coins - coins72))
				# MEATY (NOODLE TOWN)
				g.cleared_w["noodle"] = 1
				check(HomePet.owned(g).slice(73) == ["meaty"], "NOODLE KRAG brings MEATY (%s)" % str(HomePet.owned(g)))
				var pet73 := HomePet.new()
				g.level.add_child(pet73)
				pet73.setup(g, g.level, "meaty", 73)
				check(pet73.tag.text == "MEATY", "its name is over it")
				var coins73: int = g.coins
				pet73.dig_t = 0.05
				for i in 10:
					pet73.step(1.0 / 60)
				check(g.coins == coins73 + 52, "MEATY finds 52 coins (%d)" % (g.coins - coins73))
				# FLUSHY (POTTY PARK)
				g.cleared_w["potty"] = 1
				check(HomePet.owned(g).slice(74) == ["flushy"], "PLUNGER KRAG brings FLUSHY (%s)" % str(HomePet.owned(g)))
				var pet74 := HomePet.new()
				g.level.add_child(pet74)
				pet74.setup(g, g.level, "flushy", 74)
				check(pet74.tag.text == "FLUSHY", "its name is over it")
				var coins74: int = g.coins
				pet74.dig_t = 0.05
				for i in 10:
					pet74.step(1.0 / 60)
				check(g.coins == coins74 + 53, "FLUSHY finds 53 coins (%d)" % (g.coins - coins74))
				# CLAWDY (LIGHTHOUSE COVE)
				g.cleared_w["lighthouse"] = 1
				check(HomePet.owned(g).slice(75) == ["clawdy"], "FOGHORN KRAG brings CLAWDY (%s)" % str(HomePet.owned(g)))
				var pet75 := HomePet.new()
				g.level.add_child(pet75)
				pet75.setup(g, g.level, "clawdy", 75)
				check(pet75.tag.text == "CLAWDY", "its name is over it")
				var coins75: int = g.coins
				pet75.dig_t = 0.05
				for i in 10:
					pet75.step(1.0 / 60)
				check(g.coins == coins75 + 54, "CLAWDY finds 54 coins (%d)" % (g.coins - coins75))
				# NACHO (TACO FIESTA)
				g.cleared_w["taco"] = 1
				check(HomePet.owned(g).slice(76) == ["nacho"], "TACO KRAG brings NACHO (%s)" % str(HomePet.owned(g)))
				var pet76 := HomePet.new()
				g.level.add_child(pet76)
				pet76.setup(g, g.level, "nacho", 76)
				check(pet76.tag.text == "NACHO", "its name is over it")
				var coins76: int = g.coins
				pet76.dig_t = 0.05
				for i in 10:
					pet76.step(1.0 / 60)
				check(g.coins == coins76 + 55, "NACHO finds 55 coins (%d)" % (g.coins - coins76))
				# KERNEL (POPCORN PALACE)
				g.cleared_w["popcornpalace"] = 1
				check(HomePet.owned(g).slice(77) == ["kernel"], "POPCORN KRAG brings KERNEL (%s)" % str(HomePet.owned(g)))
				var pet77 := HomePet.new()
				g.level.add_child(pet77)
				pet77.setup(g, g.level, "kernel", 77)
				check(pet77.tag.text == "KERNEL", "its name is over it")
				var coins77: int = g.coins
				pet77.dig_t = 0.05
				for i in 10:
					pet77.step(1.0 / 60)
				check(g.coins == coins77 + 56, "KERNEL finds 56 coins (%d)" % (g.coins - coins77))
				# BOINGY (BOUNCY CASTLE)
				g.cleared_w["bouncycastle"] = 1
				check(HomePet.owned(g).slice(78) == ["boingy"], "BOUNCE KRAG brings BOINGY (%s)" % str(HomePet.owned(g)))
				var pet78 := HomePet.new()
				g.level.add_child(pet78)
				pet78.setup(g, g.level, "boingy", 78)
				check(pet78.tag.text == "BOINGY", "its name is over it")
				var coins78: int = g.coins
				pet78.dig_t = 0.05
				for i in 10:
					pet78.step(1.0 / 60)
				check(g.coins == coins78 + 57, "BOINGY finds 57 coins (%d)" % (g.coins - coins78))
				step = 9
		9:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	return false
