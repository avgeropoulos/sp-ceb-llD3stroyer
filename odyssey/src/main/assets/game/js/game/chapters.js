/**
 * The voyage of Odysseus, chapter by chapter, in Homer's order (STORY.md). PURE data: the
 * chapters the player plays, the legs of the voyage map between them, and every spoken line.
 *
 * The English is our own rendering of Homer's sense. A line's `greek` (capitals without
 * accents, as on a vase) is Homer's own words where we quote him; `cite` gives book.line.
 */

/** Every spoken line: key → { speaker, text, greek?, cite? }. */
export const LINES = {
  // ---- Proem and Troy ----
  muse: { speaker: 'Narrator', text: 'Tell me, Muse, of the man of many turns, who wandered far after he sacked the holy citadel of Troy.', greek: 'ΑΝΔΡΑ ΜΟΙ ΕΝΝΕΠΕ, ΜΟΥΣΑ, ΠΟΛΥΤΡΟΠΟΝ', cite: '1.1-2' },
  iam: { speaker: 'Odysseus', text: 'I am Odysseus, son of Laertes, known to all men for my cunning, and my fame reaches heaven.', greek: 'ΕΙΜ’ ΟΔΥΣΕΥΣ ΛΑΕΡΤΙΑΔΗΣ', cite: '9.19-20' },
  troyLeave: { speaker: 'Odysseus', text: 'From Ilion the wind bore me to the Cicones, to Ismarus.', greek: 'ΙΛΙΟΘΕΝ ΜΕ ΦΕΡΩΝ ΑΝΕΜΟΣ ΚΙΚΟΝΕΣΣΙ ΠΕΛΑΣΣΕΝ', cite: '9.39-40' },

  // ---- 1 Ismarus ----
  ismarusSack: { speaker: 'Odysseus', text: 'There I sacked the city and killed its men. At them, companions!', cite: '9.40' },
  ismarusFlee: { speaker: 'Odysseus', text: 'I told my men to flee with swift feet. But the fools would not listen: they drank much wine on the shore.', cite: '9.43-45' },
  ismarusReturn: { speaker: 'Narrator', text: 'The Cicones called out to their neighbours inland, more of them and braver, as many as the leaves and flowers in spring.', cite: '9.47-51' },
  ismarusShips: { speaker: 'Odysseus', text: 'Back to the ships! Fall back to the ships!', cite: '9.59' },
  ismarusEnd: { speaker: 'Odysseus', text: 'From there we sailed on, grieving at heart, glad to escape death but having lost our dear companions.', cite: '9.62-63' },
  wineGift: { speaker: 'Odysseus', text: 'Maron, priest of Apollo, gave me twelve jars of sweet dark wine, unmixed, a drink for the gods.', cite: '9.196-205' },

  // ---- 2 The Lotus-Eaters ----
  lotusArrive: { speaker: 'Odysseus', text: 'I sent three men ahead to learn what manner of men eat bread in this land.', cite: '9.88-90' },
  lotusEaten: { speaker: 'Narrator', text: 'The Lotus-Eaters meant them no harm. They gave them the honey-sweet lotus, and whoever ate it wished to stay and forget the way home.', cite: '9.92-97' },
  lotusFound: { speaker: 'Odysseus', text: 'Up! On your feet, man. Ithaca is waiting.', cite: '9.98' },
  lotusWeep: { speaker: 'Narrator', text: 'Weeping, he rises and follows.', cite: '9.98' },
  lotusAll: { speaker: 'Odysseus', text: 'I dragged them back to the ships, weeping, and bound them under the benches.', cite: '9.98-99' },
  lotusEnd: { speaker: 'Odysseus', text: 'Quickly now, aboard, before another man tastes the lotus and forgets his homecoming.', cite: '9.101-102' },

  // ---- 3 The Cyclops ----
  cyclopsCave: { speaker: 'Odysseus', text: 'We found his cave and went in. Racks heavy with cheeses, pens crowded with lambs and kids. My men begged me to take the cheeses and run. I would not listen: I wished to see him.', cite: '9.216-229' },
  cyclopsEnters: { speaker: 'Narrator', text: 'He came home with his flocks and set a huge stone in the doorway, one that two and twenty wagons could not have moved.', cite: '9.233-243' },
  cyclopsAsks: { speaker: 'Polyphemus', text: 'Strangers, who are you? Where do you sail from?', greek: 'Ω ΞΕΙΝΟΙ, ΤΙΝΕΣ ΕΣΤΕ;', cite: '9.252' },
  cyclopsSuppliant: { speaker: 'Odysseus', text: 'We are Achaeans, driven off our course coming home from Troy. Respect the gods, mighty one. Zeus guards strangers.', cite: '9.259-271' },
  cyclopsScorn: { speaker: 'Polyphemus', text: 'You are a fool, stranger. The Cyclopes care nothing for Zeus.', cite: '9.273-276' },
  cyclopsEats: { speaker: 'Narrator', text: 'He seized two of the men, dashed them to the ground like puppies, and made his supper of them.', cite: '9.288-293' },
  cyclopsWine: { speaker: 'Odysseus', text: 'Cyclops, here, drink wine after your meal of man flesh.', greek: 'ΚΥΚΛΩΨ, ΤΗ, ΠΙΕ ΟΙΝΟΝ', cite: '9.347' },
  cyclopsMore: { speaker: 'Polyphemus', text: 'Give me more, freely, and tell me your name at once.', cite: '9.355-356' },
  nobody: { speaker: 'Odysseus', text: 'Nobody is my name. Nobody my father and mother call me.', greek: 'ΟΥΤΙΣ ΕΜΟΙ Γ’ ΟΝΟΜΑ', cite: '9.366-367' },
  nobodyLast: { speaker: 'Polyphemus', text: 'Nobody I will eat last of all. That is my gift to you.', cite: '9.369-370' },
  cyclopsSleeps: { speaker: 'Narrator', text: 'He fell on his back and lay there, his thick neck bent aside, and all-conquering sleep took him.', cite: '9.371-373' },
  cyclopsStake: { speaker: 'Odysseus', text: 'I drove the stake into the embers until it grew hot. Courage, friends. Let no one shrink back.', cite: '9.375-377' },
  cyclopsBlind: { speaker: 'Narrator', text: 'They drove the olive stake into his eye, and the blood boiled around the hot point.', cite: '9.382-388' },
  cyclopsScream: { speaker: 'Polyphemus', text: 'Aaaargh! Cyclopes! Brothers!', cite: '9.395-399' },
  cyclopsNeighbours: { speaker: 'Narrator', text: 'From outside the other Cyclopes called: "Polyphemus, what ails you? Is someone killing you?"', cite: '9.403-406' },
  nobodyKills: { speaker: 'Polyphemus', text: 'Friends, Nobody is killing me, by guile and not by force!', greek: 'Ω ΦΙΛΟΙ, ΟΥΤΙΣ ΜΕ ΚΤΕΙΝΕΙ ΔΟΛΩΙ ΟΥΔΕ ΒΙΗΦΙΝ', cite: '9.408' },
  cyclopsLaugh: { speaker: 'Odysseus', text: 'And my heart laughed, that my name and my cunning had fooled them.', cite: '9.413-414' },
  cyclopsDawn: { speaker: 'Narrator', text: 'At dawn, groaning, he rolled the stone from the door and sat in the doorway with his arms spread wide, to catch anyone who went out among the sheep.', cite: '9.415-419' },
  cyclopsRam: { speaker: 'Odysseus', text: 'Hold on under the rams. When his hands sweep past, go!', cite: '9.424-436' },
  cyclopsCaught: { speaker: 'Polyphemus', text: 'I feel you, little men!' },
  cyclopsTaunt: { speaker: 'Odysseus', text: 'Cyclops, if anyone asks who blinded you, tell him Odysseus, sacker of cities, son of Laertes, whose home is on Ithaca.', cite: '9.502-505' },
  cyclopsCurse: { speaker: 'Polyphemus', text: 'Hear me, Poseidon. Grant that Odysseus never reach home. Or if he must, let him come late and in misery, with all his companions lost.', cite: '9.528-535' },

  // ---- Aeolus (map) ----
  aeolus: { speaker: 'Narrator', text: 'Aeolus, keeper of the winds, bound the wild winds in an oxhide bag and gave it to Odysseus, and sent the West Wind to blow him home.', cite: '10.19-26' },
  aeolusIthaca: { speaker: 'Odysseus', text: 'On the tenth day our own land came in sight. We could see men tending fires. And I, worn out, fell asleep.', cite: '10.28-31' },
  aeolusBag: { speaker: 'Narrator', text: 'The crew thought the bag held gold and silver. They opened it, and all the winds rushed out, and the storm swept them back over the sea.', cite: '10.34-49' },

  // ---- 4 The Laestrygonians ----
  harbourArrive: { speaker: 'Odysseus', text: 'The others moored inside the harbour. I alone kept my black ship outside, at the very end, made fast to a rock.', cite: '10.91-96' },
  giantsCome: { speaker: 'Narrator', text: 'The Laestrygonians came in thousands, not like men but like Giants. From the cliffs they pelted the ships with rocks a man could barely lift.', cite: '10.119-122' },
  runShip: { speaker: 'Odysseus', text: 'To my ship! Run!' },
  cutCable: { speaker: 'Odysseus', text: 'I drew my sharp sword and cut the cable of my dark-prowed ship. Row for your lives!', cite: '10.126-128' },
  harbourEnd: { speaker: 'Odysseus', text: 'Gladly we fled the overhanging rocks out to sea. But the other ships were all destroyed there.', cite: '10.131-132' },

  // ---- 5 Circe ----
  circeSwine: { speaker: 'Eurylochus', text: 'They went in at her call, all but me. She gave them her drugs, struck them with her wand, and penned them in her sties. They are swine now, Odysseus!', cite: '10.251-260' },
  circeGo: { speaker: 'Odysseus', text: 'I slung my great bronze sword over my shoulder, and my bow. Stay with the ship, Eurylochus. I must go.', cite: '10.261-273' },
  hermesMeet: { speaker: 'Hermes', text: 'Where are you going, poor man, alone through these hills? Take this herb with you into Circe\'s house. Its power will keep the evil day from you.', cite: '10.281-288' },
  moly: { speaker: 'Hermes', text: 'Moly the gods call it. Black at the root, the flower white as milk. When she strikes you with her wand, draw your sharp sword and rush at her as if to kill her.', greek: 'ΜΩΛΥ ΔΕ ΜΙΝ ΚΑΛΕΟΥΣΙ ΘΕΟΙ', cite: '10.293-306' },
  circeCup: { speaker: 'Circe', text: 'Welcome, stranger. Drink from my golden cup.', cite: '10.314-317' },
  circeWand: { speaker: 'Circe', text: 'Now go to the sty, and lie with your friends!', cite: '10.320' },
  circeRush: { speaker: 'Odysseus', text: 'I drew my sword and rushed at her as if to kill her.', cite: '10.321-322' },
  circeYields: { speaker: 'Circe', text: 'Who are you? You must be Odysseus, the man of many turns. Put up your sword, and let us trust each other.', cite: '10.325-335' },
  circeEnd: { speaker: 'Odysseus', text: 'She anointed my men, and they became men again, younger than before. There we stayed a whole year, feasting on meat and sweet wine.', cite: '10.388-468' },
  circeHades: { speaker: 'Circe', text: 'But first you must make another journey: to the house of Hades and dread Persephone, to ask the shade of Tiresias the way home.', cite: '10.490-495' },

  // ---- 6 The House of Hades ----
  hadesTrench: { speaker: 'Odysseus', text: 'I dug a pit a cubit each way and poured out the blood. The souls of the dead gathered up out of Erebus.', cite: '11.24-37' },
  hadesHold: { speaker: 'Odysseus', text: 'I drew my sharp sword and sat there, and would not let the strengthless dead come near the blood until I had questioned Tiresias.', cite: '11.48-50' },
  hadesElpenor: { speaker: 'Narrator', text: 'First came the shade of Elpenor, who fell from Circe\'s roof. He begged a burial, and an oar planted on his tomb.', cite: '11.51-78' },
  hadesMother: { speaker: 'Odysseus', text: 'Then came my mother, Anticleia, whom I had left alive when I sailed for Troy. Grieving, I kept even her from the blood.', cite: '11.84-89' },
  tiresias: { speaker: 'Tiresias', text: 'Son of Laertes, why have you left the light of the sun? Stand back from the pit and hold away your sword, so I may drink and tell you the truth.', cite: '11.92-96' },
  prophecy: { speaker: 'Tiresias', text: 'You seek a sweet homecoming, but a god will make it hard. Leave the cattle of the Sun unharmed on Thrinacia, and you may yet reach Ithaca. Harm them, and you will come home late, in misery, on a stranger\'s ship, and find trouble in your house.', cite: '11.100-115' },
  achilles: { speaker: 'Achilles', text: 'Do not make light of death to me, Odysseus. I would rather be a hired man on earth, labouring for a poor farmer, than be king over all the perished dead.', greek: 'ΒΟΥΛΟΙΜΗΝ Κ’ ΕΠΑΡΟΥΡΟΣ ΕΩΝ ΘΗΤΕΥΕΜΕΝ ΑΛΛΩΙ', cite: '11.488-491' },

  // ---- 7 The Sirens ----
  sirensWax: { speaker: 'Odysseus', text: 'I cut a wheel of wax with my sword and stopped my men\'s ears. They bound me hand and foot, upright against the mast.', cite: '12.173-179' },
  sirensCalm: { speaker: 'Narrator', text: 'The wind dropped. A windless calm fell on the sea, and the men rowed on.', cite: '12.168-172' },
  sirensSong: { speaker: 'Sirens', text: 'Come here, famous Odysseus, great glory of the Achaeans. Stop your ship and listen to our voices.', greek: 'ΔΕΥΡ’ ΑΓ’ ΙΩΝ, ΠΟΛΥΑΙΝ’ ΟΔΥΣΕΥ, ΜΕΓΑ ΚΥΔΟΣ ΑΧΑΙΩΝ', cite: '12.184-185' },
  sirensSong2: { speaker: 'Sirens', text: 'No one has ever sailed past here without hearing the honey-sweet voice from our lips. We know all that the Greeks and Trojans suffered at Troy.', cite: '12.186-191' },
  sirensStrain: { speaker: 'Odysseus', text: 'Untie me! Let me go to them!', cite: '12.192-193' },
  sirensTighter: { speaker: 'Narrator', text: 'Perimedes and Eurylochus rose and bound him with more ropes, and pulled them tighter.', cite: '12.195-196' },
  sirensPast: { speaker: 'Odysseus', text: 'When we had rowed past them and could no longer hear their voices, my men took the wax from their ears and set me free.', cite: '12.197-200' },

  // ---- 8 Scylla and Charybdis ----
  scyllaArm: { speaker: 'Odysseus', text: 'I forgot Circe\'s warning. I put on my armour, took two long spears, and went up on the foredeck.', cite: '12.226-230' },
  scyllaWarn: { speaker: 'Odysseus', text: 'Row hard! Keep close to the cliff, away from the whirlpool!', cite: '12.217-221' },
  charybdis: { speaker: 'Narrator', text: 'On the other side Charybdis sucked down the salt water, and the sea seethed like a cauldron on a great fire.', cite: '12.235-239' },
  scyllaStrikes: { speaker: 'Narrator', text: 'Scylla snatched from the ship six of the strongest men.', cite: '12.245-246' },
  scyllaCry: { speaker: 'Odysseus', text: 'They called out my name in their last agony. That was the most pitiful sight of all my wanderings.', cite: '12.248-259' },
  scyllaSaved: { speaker: 'Odysseus', text: 'We got through, between Scylla and dread Charybdis.', cite: '12.260' },

  // ---- 9 Thrinacia: the cattle of the Sun ----
  thrinLand: { speaker: 'Odysseus', text: 'Then we came to the fair island of the god. Even from the ship I heard the cattle lowing in their pens and the bleating of the sheep, and I remembered the words of Tiresias and Circe.', cite: '12.260-268' },
  thrinOath: { speaker: 'Odysseus', text: 'Swear me a mighty oath, all of you. If we find a herd of cattle or a great flock of sheep, let no man kill a cow or a sheep in reckless folly. Eat the food that Circe gave us.', cite: '12.298-302' },
  thrinMonth: { speaker: 'Narrator', text: 'They swore. But for a whole month the South Wind blew and never ceased, and when the food in the ship was gone, hunger gnawed at their bellies.', cite: '12.325-332' },
  thrinStray: { speaker: 'Companion', text: 'Just one heifer. Who would miss one, out of so many?' },
  thrinStray2: { speaker: 'Companion', text: 'I am going up to the herd. I cannot bear this hunger.' },
  thrinBack: { speaker: 'Odysseus', text: 'Remember your oath! Back to the fire.' },
  thrinBack2: { speaker: 'Odysseus', text: 'These are the cattle of a dread god, of Helios, who sees all things and hears all things.', greek: 'ΗΕΛΙΟΥ, ΟΣ ΠΑΝΤ’ ΕΦΟΡΑΙ ΚΑΙ ΠΑΝΤ’ ΕΠΑΚΟΥΕΙ', cite: '12.322-323' },
  thrinBack3: { speaker: 'Odysseus', text: 'Keep your hands from the cattle, or we will come to grief.', cite: '12.321' },
  thrinSorry: { speaker: 'Companion', text: 'Forgive me, son of Laertes. The hunger drove me.' },
  thrinBird: { speaker: 'Narrator', text: 'They roamed the shore with bent hooks after fish and birds, whatever came to hand, for hunger gnawed at their bellies.', cite: '12.330-332' },
  thrinFed: { speaker: 'Companion', text: 'Something for the pot, at least. The gods be thanked.' },
  thrinPray: { speaker: 'Odysseus', text: 'Then I went up into the island to pray to the gods, in case one of them might show me the way home.', cite: '12.333-334' },
  thrinSleep: { speaker: 'Odysseus', text: 'I washed my hands where there was shelter from the wind, and prayed to all the gods who hold Olympus. But they poured sweet sleep upon my eyes.', cite: '12.335-338' },
  eurylochusHunger: { speaker: 'Eurylochus', text: 'Hear me, friends, for all your suffering. Every death is hateful to wretched men, but to die of hunger is the most pitiful of all.', greek: 'ΠΑΝΤΕΣ ΜΕΝ ΣΤΥΓΕΡΟΙ ΘΑΝΑΤΟΙ ΔΕΙΛΟΙΣΙ ΒΡΟΤΟΙΣΙ', cite: '12.340-342' },
  eurylochusCattle: { speaker: 'Eurylochus', text: 'Come, let us drive off the best of the Sun\'s cattle and sacrifice to the gods. If he wrecks our ship in his anger, I would rather lose my life at one gulp of the sea than waste away on a desert island.', cite: '12.343-351' },
  thrinSlaughter: { speaker: 'Narrator', text: 'They drove off the best of the broad-browed cattle. Having no barley, they strewed fresh oak leaves over the victims, and having no wine, they poured libations of water.', cite: '12.352-363' },
  thrinWake: { speaker: 'Odysseus', text: 'Sweet sleep left my eyes, and I went down to the ship. As I came near, the sweet smell of burning fat drifted round me, and I groaned aloud to the gods.', cite: '12.366-370' },
  thrinGroan: { speaker: 'Odysseus', text: 'Father Zeus, and you other blessed gods who live for ever! You lulled me into a cruel sleep to my ruin, and my men have dared a monstrous deed.', cite: '12.371-373' },
  lampetie: { speaker: 'Narrator', text: 'Swift Lampetie of the long robes ran to Helios Hyperion with the news that we had killed his cattle.', cite: '12.374-376' },
  heliosAnger: { speaker: 'Helios', text: 'Father Zeus, punish the men of Odysseus, who have killed my cattle. If they do not pay for them, I will go down to Hades and shine among the dead.', greek: 'ΔΥΣΟΜΑΙ ΕΙΣ ΑΙΔΑΟ ΚΑΙ ΕΝ ΝΕΚΥΕΣΣΙ ΦΑΕΙΝΩ', cite: '12.377-383' },
  zeusPromise: { speaker: 'Zeus', text: 'Helios, keep shining among the immortals and on mortal men. Soon I will strike their swift ship with my blazing thunderbolt, and shatter it on the wine-dark sea.', cite: '12.385-388' },
  thrinRebuke: { speaker: 'Odysseus', text: 'I came down to the ship and rebuked them, standing by each man in turn. But there was no remedy. The cattle were already dead.', cite: '12.391-393' },
  thrinOmen: { speaker: 'Narrator', text: 'Then the gods sent them signs. The hides crawled, and the meat lowed on the spits, the roast and the raw alike, with the voice of cattle.', greek: 'ΕΙΡΠΟΝ ΜΕΝ ΡΙΝΟΙ, ΚΡΕΑ Δ’ ΑΜΦ’ ΟΒΕΛΟΙΣΙ ΜΕΜΥΚΕΙ', cite: '12.394-396' },
  thrinSail: { speaker: 'Odysseus', text: 'For six days my men feasted on the best of the cattle. On the seventh the wind dropped, and we set up the mast, hoisted the white sail and put out to the open sea.', cite: '12.397-402' },
  thrinCloud: { speaker: 'Odysseus', text: 'When we had left the island and no other land was in sight, only sky and sea, the son of Cronos set a dark cloud over the hollow ship, and the sea grew dark beneath it.', greek: 'ΟΥΡΑΝΟΣ ΗΔΕ ΘΑΛΑΣΣΑ', cite: '12.403-406' },
  stormHold: { speaker: 'Odysseus', text: 'Hold fast, and row!' },
  stormStrike: { speaker: 'Odysseus', text: 'Away from the glow! Zeus is aiming at us!' },
  thrinWest: { speaker: 'Narrator', text: 'Then the West Wind came shrieking in a furious squall and snapped both forestays.', cite: '12.407-409' },
  mastWarn: { speaker: 'Odysseus', text: 'The mast! Get clear of the stern!' },
  thrinHelmsman: { speaker: 'Odysseus', text: 'The mast fell aft and struck the helmsman on the head, crushing all the bones of his skull, and like a diver he dropped from the deck.', cite: '12.409-414' },
  zeusBoltShip: { speaker: 'Odysseus', text: 'Then Zeus thundered and hurled his bolt at the ship. She spun round, full of sulphur, and my men fell into the sea. Like sea-crows they were carried on the waves, and the god took away their homecoming.', greek: 'ΘΕΟΣ Δ’ ΑΠΟΑΙΝΥΤΟ ΝΟΣΤΟΝ', cite: '12.415-419' },
  thrinAlone: { speaker: 'Odysseus', text: 'I lashed the keel and the mast together with a backstay of oxhide, and sat on them, and the deadly winds carried me on.', cite: '12.420-425' },

  // ---- Calypso (map) ----
  figTree: { speaker: 'Odysseus', text: 'Charybdis sucked down my raft. I leapt and clung to the great fig tree like a bat, until she spewed the timbers up again.', cite: '12.431-441' },
  calypso: { speaker: 'Narrator', text: 'Nine days he drifted, and on the tenth the gods brought him to Ogygia, where Calypso, the lovely goddess, kept him seven years, longing for him to be her husband.', cite: '7.244-260' },
  calypsoShore: { speaker: 'Narrator', text: 'By day he sat on the rocks of the shore, staring out over the barren sea, his eyes never dry of tears.', cite: '5.151-158' },
  raft: { speaker: 'Narrator', text: 'Zeus sent Hermes, and Calypso let him go. With her bronze axe he built a raft, and for seventeen days he sailed with his eyes on the stars.', cite: '5.43-278' },
  poseidonStorm: { speaker: 'Narrator', text: 'Then Poseidon saw him, gathered the clouds and stirred the sea with his trident, and the waves smashed the raft.', cite: '5.282-332' },
  thriceBlessed: { speaker: 'Odysseus', text: 'Three and four times blessed were the Greeks who died on the wide plain of Troy.', greek: 'ΤΡΙΣ ΜΑΚΑΡΕΣ ΔΑΝΑΟΙ ΚΑΙ ΤΕΤΡΑΚΙΣ', cite: '5.306-307' },
  ino: { speaker: 'Narrator', text: 'The sea-goddess Ino gave him her immortal veil. For two nights and two days he swam, until he crawled ashore on Scheria.', cite: '5.333-493' },
  nausicaa: { speaker: 'Narrator', text: 'Princess Nausicaa found him by the river, and her father Alcinous, king of the Phaeacians, took him in.', cite: '6.1-7.347' },

  // ---- 10 Scheria ----
  scheriaGames: { speaker: 'Narrator', text: 'The Phaeacian youths held their games: running, wrestling, jumping, the discus and boxing.', cite: '8.100-130' },
  euryalusTaunt: { speaker: 'Euryalus', text: 'Stranger, you look like no athlete. More like a merchant, a captain of traders, greedy for profit.', cite: '8.159-164' },
  scheriaStone: { speaker: 'Odysseus', text: 'That was not well said. I am no novice at games. Give me a discus, a heavy one.', cite: '8.166-185' },
  scheriaFar: { speaker: 'Athena', text: 'Even a blind man, stranger, could find your mark by feeling. No Phaeacian will throw this far, or farther.', cite: '8.195-198' },
  scheriaShort: { speaker: 'Euryalus', text: 'Ha! A merchant\'s throw.' },
  euryalusSword: { speaker: 'Euryalus', text: 'Father stranger, if I said a hurtful word, let the storm winds take it. Here, this sword is all bronze, with a hilt of silver and a sheath of fresh-sawn ivory.', cite: '8.403-411' },
  scheriaEnd: { speaker: 'Narrator', text: 'The Phaeacians carried him home in their swift ship while he slept, and set him down on Ithaca.', cite: '13.70-124' },

  // ---- Ithaca, arrival (map) ----
  ithacaWake: { speaker: 'Odysseus', text: 'Where am I now? Whose land have I come to?', cite: '13.200' },
  athenaDisguise: { speaker: 'Narrator', text: 'Grey-eyed Athena withered his skin and dressed him in rags, so that no one would know him, and sent him to the hut of Eumaeus the swineherd.', cite: '13.429-438' },
  telemachusReturn: { speaker: 'Narrator', text: 'There he revealed himself to his son Telemachus, and the two of them wept and planned death for the suitors.', cite: '16.186-321' },
  argos: { speaker: 'Narrator', text: 'At the palace gate the old dog Argos knew him. He wagged his tail and dropped his ears, but had no strength to come to his master.', cite: '17.291-327' },

  // ---- 11 Irus ----
  irusChallenge: { speaker: 'Irus', text: 'Get away from the doorway, old man, before you are dragged out by the foot!', cite: '18.10-13' },
  antinousPrize: { speaker: 'Antinous', text: 'Friends, here is sport! The two beggars want to fight. Whoever wins may take his pick of the goat paunches on the fire.', cite: '18.36-49' },
  irusGird: { speaker: 'Narrator', text: 'Odysseus girded his rags about his waist and showed his strong thighs and broad shoulders. The suitors were amazed.', cite: '18.66-71' },
  irusBox: { speaker: 'Odysseus', text: 'Should I strike him dead, or only lay him out? Gently. They must not know me yet.', cite: '18.90-94' },
  irusDown: { speaker: 'Narrator', text: 'He struck him on the neck under the ear and broke the bones, and Irus fell in the dust, bleating and drumming his heels.', cite: '18.95-99' },
  irusEnd: { speaker: 'Odysseus', text: 'Sit there and scare off the pigs and dogs. And don\'t lord it over strangers and beggars again.', cite: '18.105-107' },

  // ---- Penelope (map) ----
  penelopeBow: { speaker: 'Narrator', text: 'Penelope brought out the great bow that Iphitus gave him long ago. Whoever strings it and shoots through the twelve axes, him she will marry.', cite: '21.1-79' },
  eurycleia: { speaker: 'Narrator', text: 'The old nurse Eurycleia, washing his feet, knew the scar the boar gave him on Parnassus. He held her throat: "Silence, nurse."', cite: '19.386-481' },

  // ---- 12 The Bow ----
  bowFail: { speaker: 'Narrator', text: 'One after another the suitors tried to bend the bow, and none could string it.', cite: '21.144-187' },
  bowAsk: { speaker: 'Odysseus', text: 'Give me the polished bow, so I may see whether there is still strength in my hands.', cite: '21.281-284' },
  bowString: { speaker: 'Narrator', text: 'As easily as a singer strings his lyre, Odysseus bent the great bow and strung it. He plucked the string, and it sang like a swallow.', cite: '21.405-411' },
  bowThunder: { speaker: 'Narrator', text: 'Zeus thundered loud, a sign.', cite: '21.413' },
  bowAim: { speaker: 'Odysseus', text: 'Sitting on the stool, I aim straight down the line of the axes.', cite: '21.420-421' },
  bowMiss: { speaker: 'Antinous', text: 'The beggar misses! Give the bow back.', },
  bowThrough: { speaker: 'Narrator', text: 'He missed not one of the axes. The bronze-weighted arrow passed through them all and out at the end.', cite: '21.421-423' },
  stripped: { speaker: 'Narrator', text: 'Then Odysseus of many wiles stripped off his rags and leapt onto the great threshold with the bow and the quiver full of arrows.', greek: 'ΑΥΤΑΡ Ο ΓΥΜΝΩΘΗ ΡΑΚΕΩΝ ΠΟΛΥΜΗΤΙΣ ΟΔΥΣΣΕΥΣ', cite: '22.1-2' },
  anotherMark: { speaker: 'Odysseus', text: 'This contest is done. Now for another mark, that no man yet has hit.', greek: 'ΟΥΤΟΣ ΜΕΝ ΔΗ ΑΕΘΛΟΣ ΑΑΑΤΟΣ ΕΚΤΕΤΕΛΕΣΤΑΙ', cite: '22.5-7' },
  antinousCup: { speaker: 'Narrator', text: 'Antinous was raising a fine golden cup to drink the wine. Death was far from his thoughts.', cite: '22.8-14' },
  dogs: { speaker: 'Odysseus', text: 'You dogs! You thought I would never come home from Troy. You wasted my house and wooed my wife while I lived.', greek: 'Ω ΚΥΝΕΣ, ΟΥ Μ’ ΕΤ’ ΕΦΑΣΚΕΘ’ ΥΠΟΤΡΟΠΟΝ ΟΙΚΑΔ’ ΙΚΕΣΘΑΙ', cite: '22.35-41' },
  eurymachus: { speaker: 'Eurymachus', text: 'Friends, this man will not hold his hands. Draw your swords, hold up the tables against his arrows, and rush him all together!', cite: '22.70-78' },
  arrowsOut: { speaker: 'Odysseus', text: 'The arrows are spent. Telemachus! The shields and spears from the storeroom!', cite: '22.101-115' },
  telemachusArms: { speaker: 'Telemachus', text: 'Here, father: shields, spears and helmets of bronze.', cite: '22.109-111' },
  melanthius: { speaker: 'Telemachus', text: 'Father, someone left the storeroom door open. Melanthius is bringing them armour!', cite: '22.151-156' },
  aegis: { speaker: 'Narrator', text: 'Then Athena held up the man-destroying aegis from the roof, and the suitors\' wits were scattered. They fled through the hall like cattle stung by the gadfly.', cite: '22.297-301' },
  hallEnd: { speaker: 'Narrator', text: 'They lay in heaps in the dust, like fish the fishermen have hauled onto the shore in their nets.', cite: '22.381-389' },

  // ---- Penelope's recognition (map) ----
  bed: { speaker: 'Narrator', text: 'Penelope tested him with the secret of the bed he built around the trunk of an olive tree, and she knew him, and threw her arms around his neck.', cite: '23.173-240' },

  // ---- 13 Laertes' farm ----
  laertesMeet: { speaker: 'Odysseus', text: 'Father, I am the man you ask about, home in the twentieth year.', cite: '24.321-322' },
  kinsmenCome: { speaker: 'Narrator', text: 'Eupeithes, father of Antinous, gathered the kinsmen of the suitors to avenge their sons and brothers.', cite: '24.422-437' },
  laertesJoy: { speaker: 'Laertes', text: 'What a day this is for me, dear gods! My son and my grandson vying with each other in courage!', cite: '24.514-515' },
  laertesSpear: { speaker: 'Narrator', text: 'Athena breathed great strength into the old man. He prayed, swung his long spear, and struck Eupeithes through the bronze cheek of his helmet.', cite: '24.520-525' },
  athena: { speaker: 'Athena', text: 'Hold back from grievous war, men of Ithaca, and part at once without more bloodshed.', greek: 'ΙΣΧΕΣΘΕ ΠΤΟΛΕΜΟΥ, ΙΘΑΚΗΣΙΟΙ, ΑΡΓΑΛΕΟΙΟ', cite: '24.531-532' },
  zeusBolt: { speaker: 'Narrator', text: 'Zeus hurled a smoking thunderbolt, and it fell before grey-eyed Athena.', cite: '24.539-540' },
  athenaPeace: { speaker: 'Athena', text: 'Son of Laertes, Odysseus of many devices, hold, stop the strife of war, lest Zeus be angry with you.', cite: '24.542-544' },
  peace: { speaker: 'Narrator', text: 'And Pallas Athena made a peace between the two sides for all time.', cite: '24.545-548' },

  // ---- Battle barks ----
  atThem: { speaker: 'Odysseus', text: 'At them!' },
  holdFast: { speaker: 'Eurylochus', text: 'Friends, be men, and take up a valiant heart!', greek: 'Ω ΦΙΛΟΙ, ΑΝΕΡΕΣ ΕΣΤΕ, ΚΑΙ ΑΛΚΙΜΟΝ ΗΤΟΡ ΕΛΕΣΘΕ' },
  endure: { speaker: 'Odysseus', text: 'Endure, my heart. You have endured worse than this.', greek: 'ΤΕΤΛΑΘΙ ΔΗ, ΚΡΑΔΙΗ· ΚΑΙ ΚΥΝΤΕΡΟΝ ΑΛΛΟ ΠΟΤ’ ΕΤΛΗΣ', cite: '20.18' },
};

/**
 * The chapters the player plays, in order. scene: world.setScene() config. loadout: the
 * player's gear at the start (player.setLoadout). intro: a card. Each chapter's script lives
 * in game/story.js under the same id.
 */
export const CHAPTERS = [
  { id: 'ismarus', title: 'Ismarus', book: 'Book IX', kicker: 'The Cicones', scene: { base: 'coast', sets: ['ismarus'], time: 'morning' }, tier: 1,
    loadout: { sword: true, shield: true, spears: 2, bow: true, arrows: 12, weapon: 'sword' } },
  { id: 'lotus', title: 'The Lotus-Eaters', book: 'Book IX', kicker: 'The land of forgetting', scene: { base: 'coast', sets: ['lotus'], time: 'noon' }, tier: 1,
    loadout: { sword: true, shield: true, spears: 0, bow: true, arrows: 12, weapon: 'sword' } },
  { id: 'cyclops', title: 'The Cyclops', book: 'Book IX', kicker: 'The cave of Polyphemus', scene: { base: 'interior', sets: ['cave'] }, tier: 1,
    loadout: { sword: true, shield: true, spears: 0, bow: false, arrows: 0, weapon: 'sword' } },
  { id: 'laestrygonians', title: 'The Laestrygonians', book: 'Book X', kicker: 'The harbour of Telepylus', scene: { base: 'coast', sets: ['harbour'], time: 'afternoon' }, tier: 2,
    loadout: { sword: true, shield: true, spears: 2, bow: true, arrows: 12, weapon: 'sword' } },
  { id: 'circe', title: 'Circe', book: 'Book X', kicker: 'The island of Aiaia', scene: { base: 'coast', sets: ['aiaia'], time: 'dusk' }, tier: 2,
    loadout: { sword: true, shield: true, spears: 0, bow: true, arrows: 12, weapon: 'sword' } },
  { id: 'hades', title: 'The House of Hades', book: 'Book XI', kicker: 'At the edge of the world', scene: { base: 'coast', sets: ['hades'], time: 'underworld' }, tier: 2,
    loadout: { sword: true, shield: true, spears: 0, bow: true, arrows: 12, weapon: 'sword' } },
  { id: 'sirens', title: 'The Sirens', book: 'Book XII', kicker: 'Bound to the mast', scene: { base: 'sea', sets: ['ship', 'sirens'], time: 'noon' }, tier: 2,
    loadout: { sword: false, shield: false, spears: 0, bow: false, arrows: 0, fists: true, weapon: 'fists' } },
  { id: 'scylla', title: 'Scylla and Charybdis', book: 'Book XII', kicker: 'The strait', scene: { base: 'sea', sets: ['ship', 'strait'], time: 'afternoon' }, tier: 2,
    loadout: { sword: true, shield: true, spears: 2, bow: false, arrows: 0, weapon: 'spear' } },
  { id: 'thrinacia', title: 'The Cattle of the Sun', book: 'Book XII', kicker: 'The island of Thrinacia', scene: { base: 'coast', sets: ['thrinacia'], time: 'dusk' }, tier: 2,
    loadout: { sword: true, shield: true, spears: 0, bow: true, arrows: 30, weapon: 'bow' }, prewarm: ['ship'],
    // "Fight again" after a death in the storm starts there (story.js checkpoint), not a month back.
    checkpoints: { storm: { scene: { base: 'sea', sets: ['ship'], time: 'afternoon' }, kicker: 'Zeus\' storm', place: 'seaCalm' } } },
  { id: 'scheria', title: 'Scheria', book: 'Book VIII', kicker: 'The games of the Phaeacians', scene: { base: 'coast', sets: ['scheria'], time: 'morning' }, tier: 2,
    loadout: { sword: false, shield: false, spears: 0, bow: false, arrows: 0, discus: true, weapon: 'discus' } },
  { id: 'irus', title: 'Irus', book: 'Book XVIII', kicker: 'A beggar at his own door', scene: { base: 'coast', sets: ['courtyard'], time: 'afternoon' }, tier: 3,
    loadout: { sword: false, shield: false, spears: 0, bow: false, arrows: 0, fists: true, weapon: 'fists' } },
  { id: 'bow', title: 'The Bow', book: 'Books XXI–XXII', kicker: 'The hall of Odysseus', scene: { base: 'interior', sets: ['megaron'] }, tier: 3,
    loadout: { sword: true, shield: false, spears: 0, bow: true, arrows: 1, weapon: 'bow' } },
  { id: 'laertes', title: 'Laertes', book: 'Book XXIV', kicker: 'The farm of Laertes', scene: { base: 'coast', sets: ['orchard'], time: 'afternoon' }, tier: 3,
    loadout: { sword: true, shield: true, spears: 2, bow: true, arrows: 16, weapon: 'sword' } },
];

/** Chapter by id, and its 1-based number. */
export const chapterById = (id) => CHAPTERS.find((c) => c.id === id) || null;
export const chapterNumber = (id) => CHAPTERS.findIndex((c) => c.id === id) + 1;

/**
 * The chapter the voyage has reached (1-based), from the saved progress (`odyssey.progress`:
 * { chapter, id, done }). Saves are read by `id`; a save made before Thrinacia became chapter 9
 * has only the number, in which Scheria was 9: those from 9 on move one later, so they still
 * name the chapter that was reached.
 */
/** Scheria's number in saves from before Thrinacia (no id). */
const OLD_SCHERIA = 9;
export function progressChapter(p) {
  if (!p || typeof p !== 'object') return 1;
  const byId = typeof p.id === 'string' ? chapterNumber(p.id) : 0;
  let n = byId > 0 ? byId : Math.floor(Number(p.chapter) || 1);
  if (!byId && n >= OLD_SCHERIA) n += 1;
  return Math.min(CHAPTERS.length, Math.max(1, n));
}
/** The progress to save once chapter n (1-based) is reached; past the last, the voyage is done. */
export function progressRecord(n) {
  const done = n > CHAPTERS.length;
  const chapter = Math.min(CHAPTERS.length, Math.max(1, Math.floor(n) || 1));
  return { chapter, id: CHAPTERS[chapter - 1].id, done };
}

/**
 * The end card of each chapter: the lines Homer closes the episode with.
 */
export const END_CARDS = {
  ismarus: { quote: 'From there we sailed on, grieving at heart, glad to escape death, but having lost our dear companions.', cite: 'Odyssey 9.62-63' },
  lotus: { quote: 'Whoever ate the honey-sweet fruit of the lotus no longer wished to bring back word, nor to go home.', cite: 'Odyssey 9.94-97' },
  cyclops: { quote: 'Cyclops, if anyone asks who blinded you, tell him Odysseus, sacker of cities, son of Laertes, whose home is on Ithaca.', cite: 'Odyssey 9.502-505' },
  laestrygonians: { quote: 'Gladly we fled the overhanging rocks out to sea. But the other ships were all destroyed there together.', cite: 'Odyssey 10.131-132' },
  circe: { quote: 'There we stayed day after day for a whole year, feasting on endless meat and sweet wine.', cite: 'Odyssey 10.467-468' },
  hades: { quote: 'I would rather be a hired man on earth, labouring for a poor farmer, than be king over all the perished dead.', cite: 'Odyssey 11.489-491' },
  sirens: { quote: 'When we had rowed past them, my trusty companions took the wax from their ears and set me free.', cite: 'Odyssey 12.197-200' },
  scylla: { quote: 'That was the most pitiful sight my eyes saw in all my toil, searching out the paths of the sea.', cite: 'Odyssey 12.258-259' },
  thrinacia: { quote: 'They perished by their own reckless folly, the fools, who devoured the cattle of Helios Hyperion, and he took from them the day of their return.', cite: 'Odyssey 1.7-9' },
  scheria: { quote: 'Even a blind man, stranger, could find your mark by feeling.', cite: 'Odyssey 8.195-196' },
  irus: { quote: 'He dragged him through the porch to the courtyard gate, and propped him against the wall.', cite: 'Odyssey 18.101-103' },
  bow: { quote: 'They lay in heaps in the dust, like fish the fishermen have hauled onto the shore in their nets.', cite: 'Odyssey 22.383-388' },
  laertes: { quote: 'And Pallas Athena made a peace between the two sides for all time.', cite: 'Odyssey 24.546-548' },
};

/**
 * Places on the voyage map, in map units (0–1000 across, 0–620 down: west left, north up).
 * Traditional identifications; Homer's geography is the poet's, not a sailor's.
 */
export const PLACES = {
  troy: { x: 901, y: 234, name: 'Troy', greek: 'ΙΛΙΟΣ' },
  ismarus: { x: 881, y: 198, name: 'Ismarus', greek: 'ΙΣΜΑΡΟΣ' },
  malea: { x: 821, y: 370, name: 'Cape Malea', greek: 'ΜΑΛΕΙΑ' },
  lotus: { x: 497, y: 473, name: 'Land of the Lotus-Eaters', greek: 'ΛΩΤΟΦΑΓΟΙ' },
  cyclops: { x: 608, y: 329, name: 'Land of the Cyclopes', greek: 'ΚΥΚΛΩΠΕΣ' },
  aeolia: { x: 604, y: 292, name: 'Aeolia', greek: 'ΑΙΟΛΙΗ' },
  laestrygonians: { x: 451, y: 178, name: 'Telepylus', greek: 'ΛΑΙΣΤΡΥΓΟΝΕΣ' },
  aiaia: { x: 554, y: 185, name: 'Aiaia', greek: 'ΑΙΑΙΗ' },
  hades: { x: 22, y: 395, name: 'The House of Hades', greek: 'ΑΙΔΗΣ' },
  sirens: { x: 590, y: 210, name: 'The Sirens', greek: 'ΣΕΙΡΗΝΕΣ' },
  strait: { x: 622, y: 300, name: 'Scylla and Charybdis', greek: 'ΣΚΥΛΛΗ' },
  thrinacia: { x: 592, y: 337, name: 'Thrinacia', greek: 'ΘΡΙΝΑΚΙΗ' },
  ogygia: { x: 585, y: 386, name: 'Ogygia', greek: 'ΩΓΥΓΙΗ' },
  scheria: { x: 734, y: 248, name: 'Scheria', greek: 'ΣΧΕΡΙΗ' },
  ithaca: { x: 754, y: 293, name: 'Ithaca', greek: 'ΙΘΑΚΗ' },
};

/**
 * The legs of the voyage map: shown before chapter `to` (or the end, to = 'home'). path: the
 * places the ship sails through. lines: what is told on the way. items: gear gained.
 */
export const LEGS = [
  { to: 'ismarus', title: 'From Troy', path: ['troy', 'ismarus'], lines: ['muse', 'iam', 'troyLeave'] },
  { to: 'lotus', title: 'Around Malea', path: ['ismarus', 'malea', 'lotus'], lines: ['wineGift', 'stormMalea'] },
  { to: 'cyclops', title: 'To the Cyclopes', path: ['lotus', 'cyclops'], lines: ['lotusEnd', 'cyclopsLand'] },
  { to: 'laestrygonians', title: 'Aeolus', path: ['cyclops', 'aeolia', 'ithaca', 'aeolia', 'laestrygonians'], lines: ['cyclopsCurse', 'aeolus', 'aeolusIthaca', 'aeolusBag'] },
  { to: 'circe', title: 'To Aiaia', path: ['laestrygonians', 'aiaia'], lines: ['harbourEnd', 'aiaiaLand'] },
  { to: 'hades', title: 'To the edge of the world', path: ['aiaia', 'hades'], lines: ['circeHades', 'oceanStream'] },
  { to: 'sirens', title: 'Back to Aiaia, and on', path: ['hades', 'aiaia', 'sirens'], lines: ['backToCirce', 'circeWarns'] },
  { to: 'scylla', title: 'The Wandering Rocks', path: ['sirens', 'strait'], lines: ['sirensPast', 'circeChoice'] },
  { to: 'thrinacia', title: 'The island of the Sun', path: ['strait', 'thrinacia'], lines: ['circeCattle'] },
  { to: 'scheria', title: 'Charybdis, Ogygia, the sea', path: ['thrinacia', 'strait', 'ogygia', 'scheria'], lines: ['figTree', 'calypso', 'calypsoShore', 'raft', 'poseidonStorm', 'thriceBlessed', 'ino', 'nausicaa'] },
  { to: 'irus', title: 'Home to Ithaca', path: ['scheria', 'ithaca'], lines: ['scheriaEnd', 'ithacaWake', 'athenaDisguise', 'telemachusReturn', 'argos'] },
  { to: 'bow', title: 'The contest', path: ['ithaca'], lines: ['eurycleia', 'penelopeBow'] },
  { to: 'laertes', title: 'The bed of olive wood', path: ['ithaca'], lines: ['bed'] },
  { to: 'home', title: 'Home', path: ['ithaca'], lines: ['peace'] },
];

// Lines only told on the map.
Object.assign(LINES, {
  stormMalea: { speaker: 'Odysseus', text: 'Zeus sent the North Wind against us. As I rounded Malea the current drove me off course, and for nine days deadly winds carried us over the fish-filled sea.', cite: '9.67-84' },
  cyclopsLand: { speaker: 'Odysseus', text: 'We came to the land of the Cyclopes, lawless and proud, who neither plant nor plough, and have no assemblies and no laws.', cite: '9.105-115' },
  aiaiaLand: { speaker: 'Odysseus', text: 'We came to the island of Aiaia, where lives Circe of the lovely hair, a dread goddess with a human voice.', cite: '10.135-136' },
  oceanStream: { speaker: 'Odysseus', text: 'The North Wind carried us to the deep-flowing Ocean, the land of the Cimmerians, shrouded in mist, where the shining sun never looks down.', cite: '11.13-16' },
  backToCirce: { speaker: 'Odysseus', text: 'We returned to Aiaia and buried Elpenor as he asked, and planted his oar on the mound.', cite: '12.8-15' },
  circeWarns: { speaker: 'Circe', text: 'First you will come to the Sirens, who bewitch all men. Stop your men\'s ears with wax. But if you wish to hear them, have them bind you to the mast.', cite: '12.39-54' },
  circeChoice: { speaker: 'Circe', text: 'Steer close to Scylla\'s rock. Better to mourn six men than all of them together.', cite: '12.108-110' },
  circeCattle: { speaker: 'Circe', text: 'Then you will come to the island of Thrinacia, where the cattle and fat sheep of Helios graze: seven herds of cattle and as many flocks of sheep, fifty in each. They bear no young, and they never die.', cite: '12.127-131' },
});

/** Short, after-chapter rewards (player.gear and items), shown on the map. */
export const REWARDS = {
  ismarus: { item: 'wine', name: 'Wine of Maron', desc: 'Twelve jars of sweet dark wine, unmixed. For a giant\'s thirst.' },
  circe: { gear: { maxHpBonus: 25 }, name: 'A year at Circe\'s table', desc: 'Rested and fed: +25 health.' },
  scheria: { gear: { swordMul: 1.3 }, name: 'The sword of Euryalus', desc: 'All bronze, with a silver hilt and an ivory sheath: +30% sword damage.' },
  bow: { gear: { armor: 0.2 }, name: 'Helmet and shield from the storeroom', desc: 'Bronze from the storeroom: −20% damage taken.' },
};
