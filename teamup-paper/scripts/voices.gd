class_name VoiceCast
## Picks real-sounding voices for everybody who talks, from the voices the phone has.
##
## The old way took the FIRST English voice the phone listed (often the oldest, most robotic one)
## and made everyone sound different with big pitch changes (Spotty 1.6, the partner 1.8), which is
## what made them sound like chipmunks and robots. Now:
##  * voices are ranked by how lifelike they are (internet and "neural/natural/premium" voices
##    first, eSpeak/Pico-style robot voices last),
##  * every character gets their own PERSON (a man's or a woman's voice, American, British,
##    Australian...) when the phone has several, and the same person is never used twice if it can
##    be helped,
##  * pitch and speed only get small nudges (MIN_TWEAK..MAX_TWEAK), which still sound like a person,
##  * a voice that fails (not downloaded, needs the internet...) is dropped and everyone is cast again.
## It's plain logic with no phone calls, so tests/voice_check.gd can test it with made-up voice lists.

const MIN_TWEAK := 0.88
const MAX_TWEAK := 1.15
const REUSE := 120   # (sharing a person with someone else costs this much)

const LIFELIKE := ["neural", "wavenet", "natural", "enhanced", "premium", "studio", "online", "siri"]
const ROBOTIC := ["espeak", "pico", "robot", "flite", "festival", "compact", "legacy", "mbrola"]
## Google's phone voices are named by a 3-letter code ("en-us-x-iol-local"), not "man" or "woman".
const GOOGLE_FEMALE := ["iob", "iog", "sfg", "tpc", "tpf", "gba", "gbc", "gbg", "fis", "aua", "auc", "ena", "enc", "itb", "kda", "cxx", "ahp"]
const GOOGLE_MALE := ["iol", "iom", "tpd", "gbb", "gbd", "rjs", "aub", "aud", "end", "ene", "itc", "itd", "cxu"]
## Other voices whose names say who they are (Apple, Microsoft...).
const NAMED_FEMALE := ["samantha", "karen", "moira", "tessa", "fiona", "victoria", "zira", "aria", "jenny", "hazel",
	"susan", "libby", "sonia", "natasha", "ava", "allison", "serena", "kate", "nicky", "zoe", "alice", "federica", "elsa"]
const NAMED_MALE := ["daniel", "alex", "fred", "tom", "david", "mark", "george", "guy", "ryan", "william", "james",
	"aaron", "arthur", "oliver", "evan", "nathan", "luca", "diego", "cosimo", "giorgio", "rishi", "gordon", "lee"]

## Who wants to sound like what: language, "m"/"f"/"" (either), how much that matters, the accents
## they like best, and the small pitch / speed nudges.
const PARTS := {
	"rocco":    ["it", "m", 90, ["IT", "US"], 1.05, 1.0],
	"lucky":    ["it", "m", 90, ["IT", "US"], 0.97, 1.0],
	"blocky":   ["en", "m", 70, ["US", "CA", "GB"], 0.98, 1.0],
	"alix":     ["en", "f", 90, ["US", "AU", "GB"], 1.05, 1.0],
	"petal":    ["en", "f", 90, ["GB", "US", "AU"], 1.08, 0.98],
	"spotty":   ["en", "m", 40, ["US", "AU", "GB"], 1.12, 1.05],
	"brawlo":   ["en", "m", 100, ["US", "AU", "GB"], 0.88, 0.95],
	"kiko":     ["en", "f", 90, ["US", "AU", "GB"], 1.06, 1.04],
	"bolt":     ["en", "m", 60, ["GB", "US", "AU"], 0.95, 0.97],
	"twinkle":  ["en", "f", 90, ["GB", "US", "AU"], 1.1, 1.0],
	"poopy":    ["en", "m", 50, ["AU", "US", "GB"], 1.05, 1.05],
	"boomer":   ["en", "m", 80, ["AU", "US", "GB"], 0.92, 1.0],
	"rexy":     ["en", "m", 40, ["US", "AU", "GB"], 1.12, 1.06],
	"snowy":    ["en", "m", 70, ["GB", "US", "AU"], 0.95, 0.96],
	"ginger":   ["en", "f", 50, ["US", "GB", "AU"], 1.12, 1.08],
	"rudy":     ["en", "m", 40, ["US", "AU", "GB"], 1.08, 1.02],
	"mon":      ["en", "f", 40, ["US", "GB", "AU"], 1.15, 1.06],
	"krag jr.": ["en", "m", 70, ["GB", "US", "AU"], 1.1, 1.05],
	"boss":     ["en", "m", 100, ["GB", "US", "AU"], 0.88, 0.92],
	"":         ["en", "", 0, ["US", "GB", "AU"], 1.0, 1.0],
}
## The order people are cast in: the ones you hear most get first pick.
const ORDER := ["rocco", "blocky", "mon", "boss", "krag jr.", "alix", "petal", "lucky", "kiko", "brawlo", "spotty",
	"bolt", "twinkle", "poopy", "boomer", "rexy", "snowy", "ginger", "rudy", ""]
## Little words that really are said letter by letter.
const ACRONYMS := ["TNT", "TV", "UFO", "XP", "HP", "DJ", "OK", "USA", "UK", "BBQ"]


## One of the phone's voices, from Godot's DisplayServer.tts_get_voices() ({name, id, language}).
static func info(v: Dictionary) -> Dictionary:
	var lang := String(v.get("language", "")).replace("-", "_")
	var bits := lang.split("_")
	var id := String(v.get("id", v.get("name", "")))
	var nm := String(v.get("name", id))
	return {"id": id, "name": nm, "lang": _lang(bits[0] if bits.size() > 0 else ""),
		"country": _country(bits[1] if bits.size() > 1 else ""), "net": (id + nm).to_lower().contains("network")}


static func _lang(c: String) -> String:
	c = c.to_lower()
	return {"eng": "en", "ita": "it"}.get(c, c)


static func _country(c: String) -> String:
	c = c.to_upper()
	return {"USA": "US", "GBR": "GB", "AUS": "AU", "IND": "IN", "ITA": "IT", "CAN": "CA", "IRL": "IE", "NZL": "NZ"}.get(c, c)


## The person behind a voice: "en-us-x-iol-local" and "en-us-x-iol-network" are the same one.
static func speaker(v: Dictionary) -> String:
	return String(v.id).to_lower().trim_suffix("-local").trim_suffix("-network")


## "m", "f", or "" when the name doesn't say.
static func gender(v: Dictionary) -> String:
	var n := (String(v.name) + " " + String(v.id)).to_lower()
	if n.contains("female") or n.contains("woman"):
		return "f"
	for w in n.replace("-", " ").replace("_", " ").replace("#", " ").replace(".", " ").split(" "):
		if w == "male" or w == "man":
			return "m"
		if w in NAMED_FEMALE:
			return "f"
		if w in NAMED_MALE:
			return "m"
	var i := n.find("-x-")
	if i >= 0 and n.length() >= i + 6:
		var code := n.substr(i + 3, 3)
		if code in GOOGLE_FEMALE:
			return "f"
		if code in GOOGLE_MALE:
			return "m"
	return ""


## How lifelike a voice sounds (bigger is better).
static func naturalness(v: Dictionary) -> int:
	var n := (String(v.name) + " " + String(v.id)).to_lower()
	var s := 300
	if v.net:
		s += 50   # the internet voices are usually the newest, most lifelike ones
	for w in LIFELIKE:
		if n.contains(w):
			s += 80
			break
	for w in ROBOTIC:
		if n.contains(w):
			s -= 250
			break
	if n.contains("-x-") and n.contains("-local"):
		s += 30   # Google's downloaded voices: good, and they work offline
	if n.ends_with("-language"):
		s -= 40   # "en-US-language": whatever the engine has, often the plainest one
	return s


## How well voice v fits part p, or -99999 if it can't speak p's language.
static func score(v: Dictionary, p: Array, used: Dictionary) -> int:
	if v.lang != p[0]:
		return -99999
	var s := naturalness(v)
	var g := gender(v)
	if p[1] != "" and g != "":
		s += int(p[2]) if g == p[1] else -int(p[2]) / 2
	var acc: int = (p[3] as Array).find(v.country)
	s += 30 - acc * 10 if acc >= 0 else -10
	if used.has(speaker(v)):
		s -= REUSE
	return s


static func best(voices: Array, p: Array, used: Dictionary) -> Dictionary:
	var pick := {}
	var top := -99998
	var sorted := voices.duplicate()
	sorted.sort_custom(func(a, b): return String(a.id) < String(b.id))   # ties: the same pick every time
	for v in sorted:
		var s := score(v, p, used)
		if s > top:
			top = s
			pick = v
	return pick


## Gives everybody a voice: {who: {"id", "pitch", "rate"}}. voices are info() dictionaries;
## banned voice ids (voices that failed) are left out.
static func cast(voices: Array, banned: Dictionary = {}) -> Dictionary:
	var ok := voices.filter(func(v): return not banned.has(String(v.get("id", ""))))
	var used := {}
	var out := {}
	for who in ORDER:
		var p: Array = PARTS[who]
		var pick := best(ok, p, used)
		if pick.is_empty() and p[0] != "en":   # no Italian voice: Rocco and Lucky speak English
			p = p.duplicate()
			p[0] = "en"
			p[3] = ["US", "GB", "AU"]
			pick = best(ok, p, used)
		if not pick.is_empty():
			used[speaker(pick)] = true
		out[who] = {"id": String(pick.get("id", "")), "pitch": clampf(p[4], MIN_TWEAK, MAX_TWEAK),
			"rate": clampf(p[5], MIN_TWEAK, MAX_TWEAK)}
	return out


## Who a line is said by, in PARTS words ("" for anyone we don't know).
static func part_of(who: String) -> String:
	return who if PARTS.has(who) else ""


## Makes a game line read naturally: words in CAPITALS (which some voices spell out, "B-O-O-M")
## are said normally, very long letter runs ("WAAAAAH") are shortened, and every line ends with
## punctuation so the voice finishes it like a sentence.
static func tidy(text: String) -> String:
	var s := text.strip_edges()
	while s.contains("  "):
		s = s.replace("  ", " ")
	if s == "":
		return s
	var re := RegEx.create_from_string("([A-Za-z])\\1{3,}")
	for m in re.search_all(s):
		s = s.replace(m.get_string(), m.get_string(1).repeat(3))
	var words := RegEx.create_from_string("[A-Za-z][A-Za-z']*")
	var out := ""
	var at := 0
	for m in words.search_all(s):
		var w := m.get_string()
		out += s.substr(at, m.get_start() - at)
		at = m.get_end()
		var letters := w.replace("'", "")
		if letters.length() >= 2 and letters == letters.to_upper() and not w in ACRONYMS:
			w = w.to_lower()
			if w == "i" or w.begins_with("i'"):
				w = "I" + w.substr(1)
		out += w
	out += s.substr(at)
	if out.length() > 0:
		out = out[0].to_upper() + out.substr(1)
		var c := out.unicode_at(out.length() - 1)
		if (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122):
			out += "."
	return out
