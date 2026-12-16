extends SceneTree
## The voices (voices.gd): everybody gets a real-sounding person, men and women where they should
## be, never a robot voice when there's a better one, small pitch nudges only, a broken voice is
## dropped, and lines are tidied so CAPITALS aren't spelled out.
## Run: godot --headless --path . --script res://tests/voice_check.gd

var failed := ""


func check(ok: bool, why: String) -> void:
	if not ok:
		print("FAIL: ", why)
		if failed == "":
			failed = why


func v(id: String, lang: String) -> Dictionary:
	return VoiceCast.info({"id": id, "name": id, "language": lang})


func _initialize() -> void:
	# ---------------- a phone with Google's voices (and an old robot voice)
	var phone := [v("en-us-x-iol-local", "en_US"), v("en-us-x-sfg-network", "en_US"), v("en-us-x-tpf-local", "en_US"),
		v("en-gb-x-gbb-local", "en_GB"), v("en-gb-x-gba-local", "en_GB"), v("en-au-x-aub-local", "en_AU"),
		v("en-au-x-aua-local", "en_AU"), v("it-it-x-itc-local", "it_IT"), v("it-it-x-itb-local", "it_IT"),
		v("en-US-language", "en_US"), v("English (America) espeak", "en_US")]
	check(VoiceCast.gender(phone[0]) == "m" and VoiceCast.gender(phone[1]) == "f", "Google voice codes tell man / woman")
	check(VoiceCast.naturalness(phone[10]) < VoiceCast.naturalness(phone[0]), "a robot voice ranks below a real one")
	var c := VoiceCast.cast(phone)
	var by_id := {}
	for p in phone:
		by_id[p.id] = p
	for who in VoiceCast.ORDER:
		check(c.has(who) and c[who].id != "", "%s has a voice" % who)
		check(c[who].id != "English (America) espeak", "%s never gets the robot voice" % who)
		check(c[who].pitch >= VoiceCast.MIN_TWEAK and c[who].pitch <= VoiceCast.MAX_TWEAK, "%s's pitch is only a small nudge" % who)
		check(c[who].rate >= VoiceCast.MIN_TWEAK and c[who].rate <= VoiceCast.MAX_TWEAK, "%s's speed is only a small nudge" % who)
	check(by_id[c.rocco.id].lang == "it" and VoiceCast.gender(by_id[c.rocco.id]) == "m", "Rocco is an Italian man (%s)" % c.rocco.id)
	for who in ["blocky", "brawlo", "boss", "boomer"]:
		check(VoiceCast.gender(by_id[c[who].id]) == "m", "%s is a man's voice (%s)" % [who, c[who].id])
	for who in ["alix", "petal", "kiko", "twinkle"]:
		check(VoiceCast.gender(by_id[c[who].id]) == "f", "%s is a woman's voice (%s)" % [who, c[who].id])
	var people := {}
	for who in ["rocco", "blocky", "mon", "boss", "krag jr.", "alix"]:
		people[VoiceCast.speaker(by_id[c[who].id])] = true
	check(people.size() == 6, "the six you hear most are six different people (%d)" % people.size())
	# ---------------- a voice that can't talk is dropped
	var alix0: String = c.alix.id
	var c2 := VoiceCast.cast(phone, {alix0: true})
	check(c2.alix.id != alix0 and c2.alix.id != "", "a broken voice is swapped for another (%s -> %s)" % [alix0, c2.alix.id])
	# ---------------- an internet voice that fails offline doesn't take its downloaded twin with it
	var twins := [v("en-us-x-iol-network", "en_US"), v("en-us-x-iol-local", "en_US")]
	var c6 := VoiceCast.cast(twins, {"en-us-x-iol-network": true})
	check(c6.blocky.id == "en-us-x-iol-local", "offline: the downloaded voice still talks (%s)" % c6.blocky.id)
	# ---------------- no Italian voice: Rocco speaks English
	var c3 := VoiceCast.cast(phone.filter(func(x): return x.lang != "it"))
	check(c3.rocco.id != "" and by_id[c3.rocco.id].lang == "en", "no Italian voice: Rocco still talks, in English")
	# ---------------- a computer with only a robot voice, and one with no voices at all
	var c4 := VoiceCast.cast([v("English (America) espeak", "en_US")])
	check(c4.rocco.id == "English (America) espeak", "with only one voice everybody shares it")
	var c5 := VoiceCast.cast([])
	check(c5.rocco.id == "", "no voices at all: nobody has one (and nothing breaks)")
	# ---------------- Apple / Microsoft style names
	check(VoiceCast.gender(v("com.apple.voice.premium.en-US.Zoe", "en_US")) == "f", "Apple's Zoe is a woman")
	check(VoiceCast.gender(v("Microsoft Guy Online (Natural) - English (United States)", "en_US")) == "m", "Microsoft's Guy is a man")
	check(VoiceCast.naturalness(v("com.apple.voice.premium.en-US.Zoe", "en_US")) > VoiceCast.naturalness(v("com.apple.voice.compact.en-US.Samantha", "en_US")),
		"a premium voice beats a compact one")
	# ---------------- lines read naturally
	check(VoiceCast.tidy("Hee hee! Surprise! Those stars are MINE!") == "Hee hee! Surprise! Those stars are mine!", "CAPITAL words are said normally")
	check(VoiceCast.tidy("WAAAAAAH") == "Waaah.", "long letter runs are shortened (%s)" % VoiceCast.tidy("WAAAAAAH"))
	check(VoiceCast.tidy("Watch out for the TNT") == "Watch out for the TNT.", "TNT is still said letter by letter, and the line ends")
	check(VoiceCast.tidy("  ") == "", "an empty line stays empty")
	# ---------------- everybody who talks in the game has a part
	for who in ["rocco", "blocky", "mon", "boss", "krag jr.", ""] + Team.ORDER:
		check(VoiceCast.PARTS.has(VoiceCast.part_of(who)), "%s has a voice part" % who)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit()
