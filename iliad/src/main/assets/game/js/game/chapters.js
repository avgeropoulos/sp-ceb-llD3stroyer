/**
 * The Iliad, chapter by chapter, in Homer's order (STORY.md). PURE data: the chapters the player
 * plays (as Achilles, Odysseus, Menelaus, Diomedes, Hector or Priam), the legs of the war map between them, and every spoken line.
 *
 * The English is our own rendering of Homer's sense. A line's `greek` (capitals without accents,
 * as on a vase) is Homer's own words where we quote him; `cite` gives book.line.
 */

/** Every spoken line: key → { speaker, text, greek?, cite?, shade? } (`shade`: a ghost speaks it, audio.js SHADE_PLACE). */
export const LINES = {
  // ---- Proem (map) ----
  menin: { speaker: 'Narrator', text: 'Sing, goddess, the wrath of Achilles, son of Peleus, the ruinous wrath that brought the Achaeans countless pains.', greek: 'ΜΗΝΙΝ ΑΕΙΔΕ, ΘΕΑ, ΠΗΛΗΙΑΔΕΩ ΑΧΙΛΗΟΣ', cite: '1.1-2' },
  chryses: { speaker: 'Narrator', text: 'In the tenth year of the war, Chryses, priest of Apollo, came to the ships to ransom his daughter. Agamemnon drove him away, and Apollo came down from Olympus like the night, and shot his arrows into the camp.', cite: '1.12-52' },
  plague: { speaker: 'Narrator', text: 'For nine days the god\'s arrows flew, and the pyres of the dead burned without end. On the tenth, Achilles called the army to assembly.', cite: '1.53-54' },

  // ---- 1 The Quarrel (Book I) ----
  quarrelOpen: { speaker: 'Narrator', text: 'The seer Calchas named the cause: the god would not relent until the girl was given back to her father. Agamemnon rose, black rage filling his heart, his eyes like blazing fire.', cite: '1.92-104' },
  agamemnonDemand: { speaker: 'Agamemnon', text: 'I will give her back, since it is better so. But find me another prize at once, so that I alone of the Argives am not without one.', cite: '1.116-120' },
  achillesAnswer: { speaker: 'Achilles', text: 'Most glorious son of Atreus, most greedy of all men, how should the Achaeans give you a prize? We will repay you three and four times over, when Zeus grants us to sack Troy.', cite: '1.122-129' },
  agamemnonThreat: { speaker: 'Agamemnon', text: 'Then I will come to your hut myself, and take fair-cheeked Briseis, your prize, so you may know how much greater I am than you.', cite: '1.184-187' },
  achillesWrath: { speaker: 'Narrator', text: 'Grief came over the son of Peleus, and his heart was torn two ways: to draw the sharp sword from his thigh and kill the son of Atreus, or to check his anger.', cite: '1.188-192' },
  athenaHair: { speaker: 'Narrator', text: 'As he drew the great sword from its sheath, Athena came from heaven. She stood behind him and caught him by his golden hair, seen by him alone.', cite: '1.194-198' },
  athenaStay: { speaker: 'Athena', text: 'I came from heaven to stop your fury, if you will obey. Hold off; do not draw the sword. Lash him with words. One day three times as many shining gifts will be yours for this insult.', cite: '1.207-214' },
  achillesObey: { speaker: 'Achilles', text: 'Goddess, a man must keep your word, however angry his heart. It is better so. The gods hear the man who obeys them.', cite: '1.216-218' },
  achillesOath: { speaker: 'Achilles', text: 'Wine-sodden, with a dog\'s eyes and a deer\'s heart! By this sceptre I swear: a day will come when the Achaeans miss Achilles, every one, and you will tear your heart that you shamed the best of them.', cite: '1.225-244' },
  sceptreDown: { speaker: 'Narrator', text: 'So he spoke, and dashed the sceptre, studded with golden nails, to the ground, and sat down.', cite: '1.245-246' },
  briseisLed: { speaker: 'Narrator', text: 'The heralds came to the hut of Achilles and led away Briseis, and she went with them unwilling.', cite: '1.327-348' },
  achillesShore: { speaker: 'Narrator', text: 'But Achilles wept, and sat apart from his companions by the shore of the grey sea, looking out over the boundless water.', cite: '1.348-350' },
  thetisRises: { speaker: 'Thetis', text: 'My child, why do you weep? What grief has come upon your heart? Tell me; do not hide it in your mind.', cite: '1.357-363' },
  thetisPromise: { speaker: 'Thetis', text: 'Stay by your ships, and rage at the Achaeans, and keep out of the fighting. I will go to Olympus and clasp the knees of Zeus.', cite: '1.421-427' },
  thetis: { speaker: 'Narrator', text: 'Silver-footed Thetis clasped the knees of Zeus and begged him to give the Trojans victory, until the Achaeans honoured her son. Zeus bowed his dark brow, and great Olympus shook.', cite: '1.495-530' },
  dream: { speaker: 'Narrator', text: 'Zeus sent a false dream to Agamemnon. At dawn the king tested the army: "Let us sail home," he said. And the army ran for the ships.', cite: '2.1-154' },

  // ---- 1 Thersites (Book II) ----
  fleeShips: { speaker: 'Narrator', text: 'The assembly heaved like the long waves of the sea. With a shout they ran for the ships, and the dust rose from under their feet.', cite: '2.144-151' },
  athenaOdysseus: { speaker: 'Athena', text: 'Son of Laertes, Odysseus of many devices, will you all fly home like this, and leave Helen to Priam? Go among the men and hold them back.', cite: '2.173-181' },
  turnBack: { speaker: 'Odysseus', text: 'Friend, it is not right to run like a coward. Sit down, and make the others sit.', cite: '2.190-191' },
  turnBack2: { speaker: 'Odysseus', text: 'Sit still and listen to your betters. Many kings is no good thing. Let there be one king.', greek: 'ΟΥΚ ΑΓΑΘΟΝ ΠΟΛΥΚΟΙΡΑΝΙΗ· ΕΙΣ ΚΟΙΡΑΝΟΣ ΕΣΤΩ', cite: '2.200-204' },
  turnBack3: { speaker: 'Odysseus', text: 'Back to the assembly! The king was only testing you.', cite: '2.193-194' },
  turnedOne: { speaker: 'Achaean', text: 'As you say, son of Laertes.' },
  thersitesRail: { speaker: 'Thersites', text: 'Son of Atreus, what more do you want? Your huts are full of bronze and women. Come, soft fools, let us go home and leave him here to gorge himself!', cite: '2.225-238' },
  thersitesWho: { speaker: 'Narrator', text: 'Only Thersites still railed on, the ugliest man who came to Troy: bandy-legged, lame in one foot, his shoulders hunched over his chest.', cite: '2.212-219' },
  thersitesWarn: { speaker: 'Odysseus', text: 'Thersites, hold your tongue. If I find you raving like this again, may my head no longer stand on my shoulders.', cite: '2.246-264' },
  thersitesStruck: { speaker: 'Narrator', text: 'He struck him on the back and shoulders with the sceptre. Thersites doubled over, and a bloody welt rose under the golden staff.', cite: '2.265-267' },
  thersitesLaugh: { speaker: 'Achaean', text: 'Odysseus has done a thousand fine things, but this is the best: he has shut the mouth of that babbler.', cite: '2.272-276' },
  thersitesEnd: { speaker: 'Narrator', text: 'So the army turned back from the ships, and Agamemnon marshalled them for battle, as many as the leaves and flowers in spring.', cite: '2.468' },

  // ---- Book III (map) ----
  parisBoast: { speaker: 'Narrator', text: 'The two armies came together on the plain. Out before the Trojans stepped Paris, beautiful as a god, a leopard skin on his shoulders, and called on the best of the Achaeans to fight him.', cite: '3.15-20' },
  menelausLion: { speaker: 'Narrator', text: 'Menelaus saw the man who stole his wife, and was glad, as a hungry lion is glad of a great stag. He leapt down from his chariot, and Paris shrank back among his friends.', cite: '3.21-37' },
  hectorShame: { speaker: 'Hector', text: 'Paris, so handsome, so mad for women, better you had never been born! Will you not stand and face Menelaus, and learn whose wife you keep?', cite: '3.39-53' },
  parisOffer: { speaker: 'Paris', text: 'Hector, you blame me fairly. Then make both armies sit, and let me fight Menelaus alone, in the middle, for Helen and all her treasure.', cite: '3.59-70' },

  // ---- The Duel (Books III-IV) ----
  hectorTerms: { speaker: 'Hector', text: 'Trojans and Achaeans, hear me. Let Paris and Menelaus fight alone for Helen. The man who wins shall take her home, and the rest of us shall swear peace.', cite: '3.86-94' },
  agamemnonOath: { speaker: 'Agamemnon', text: 'Zeus, our father, most glorious, most great, and you, bright Sun, who see all things: be our witnesses, and guard these oaths.', greek: 'ΖΕΥ ΠΑΤΕΡ, ΙΔΗΘΕΝ ΜΕΔΕΩΝ, ΚΥΔΙΣΤΕ ΜΕΓΙΣΤΕ', cite: '3.276-280' },
  duelLots: { speaker: 'Narrator', text: 'Hector shook the lots in a bronze helmet, looking away, and the lot of Paris leapt out. He would throw first.', cite: '3.324-325' },
  parisSpear: { speaker: 'Narrator', text: 'His long-shadowed spear struck the shield of Menelaus. But the bronze did not break through, and its point bent back.', cite: '3.346-349' },
  menelausPrays: { speaker: 'Menelaus', text: 'Lord Zeus, let me punish the man who wronged me first, so that men not yet born will fear to harm a host who was kind to them.', greek: 'ΖΕΥ ΑΝΑ, ΔΟΣ ΤΙΣΑΣΘΑΙ Ο ΜΕ ΠΡΟΤΕΡΟΣ ΚΑΚ’ ΕΟΡΓΕ', cite: '3.351-354' },
  parisSwerves: { speaker: 'Narrator', text: 'The spear went through the bright shield and through the corslet. But Paris swerved, and escaped black death.', cite: '3.357-360' },
  menelausCurse: { speaker: 'Menelaus', text: 'Zeus, no god is crueller than you! My blade is broken in my hand.', cite: '3.361-368' },
  crestDrag: { speaker: 'Narrator', text: 'He seized him by the horsehair crest, and swung him round, and dragged him toward the Achaeans, and the strap under his chin was choking him.', cite: '3.369-372' },
  helmetEmpty: { speaker: 'Narrator', text: 'But Aphrodite saw it, and broke the strap. The empty helmet came away in his strong hand, and Paris was gone.', cite: '3.373-382' },
  agamemnonWins: { speaker: 'Agamemnon', text: 'Hear me, Trojans! Menelaus has plainly won. Give back Helen of Argos, and all her treasure with her.', cite: '3.456-460' },
  pandarusTempted: { speaker: 'Narrator', text: 'But Athena, in the shape of a Trojan, tempted Pandarus the archer, fool that he was. He drew the string to his chest, and the arrow leapt out to break the oaths.', cite: '4.86-126' },
  athenaFly: { speaker: 'Narrator', text: 'Yet the gods did not forget you, Menelaus. Athena brushed the arrow aside from your flesh, as a mother brushes a fly from her sleeping child.', cite: '4.127-133' },
  menelausCourage: { speaker: 'Menelaus', text: 'Courage, brother. Do not frighten the army. The point found no deadly place. My belt turned it.', cite: '4.184-187' },
  agamemnonLiars: { speaker: 'Agamemnon', text: 'Achaeans, hold to your courage! Zeus will be no helper to liars. They broke their oaths, and vultures will eat their flesh.', greek: 'ΟΥ ΓΑΡ ΕΠΙ ΨΕΥΔΕΣΣΙ ΠΑΤΗΡ ΖΕΥΣ ΕΣΣΕΤ’ ΑΡΩΓΟΣ', cite: '4.234-237' },
  duelEnd: { speaker: 'Narrator', text: 'So the war went on. Many Trojans and Achaeans lay that day side by side, face down in the dust.', cite: '4.543-544' },

  // ---- Book IV (map) ----
  armiesMeet: { speaker: 'Narrator', text: 'So the truce was broken, and the two armies met with a crash of shield on shield and spear on spear, like two rivers in flood that hurl their waters together in a deep ravine.', cite: '4.446-456' },
  godsJoin: { speaker: 'Narrator', text: 'Ares drove the Trojans on, and grey-eyed Athena the Achaeans, and with them went Terror, and Rout, and Strife, who is small when she first lifts her head, and afterwards walks the earth with her head in the sky.', cite: '4.439-445' },

  // ---- Diomedes (Book V) ----
  dioOpen: { speaker: 'Narrator', text: 'Then Athena gave strength and daring to Diomedes, son of Tydeus. She made his helmet and his shield blaze with tireless fire, like the star of late summer, risen bright from the Ocean.', cite: '5.1-8' },
  pandarusShot: { speaker: 'Narrator', text: 'But Pandarus saw him storming over the plain, and bent his bow. The bitter arrow went through the plate of the corslet, at the right shoulder, and the bronze was wet with blood.', cite: '5.95-100' },
  pandarusBoast: { speaker: 'Pandarus', text: 'On, Trojans! The best of the Achaeans is hit. He will not stand long under my arrow.', cite: '5.102-105' },
  dioPrays: { speaker: 'Diomedes', text: 'Hear me, Athena, child of Zeus! If ever you stood by my father in the heat of war, stand by me now. Bring that man within reach of my spear.', greek: 'ΚΛΥΘΙ ΜΕΥ, ΑΙΓΙΟΧΟΙΟ ΔΙΟΣ ΤΕΚΟΣ, ΑΤΡΥΤΩΝΗ', cite: '5.115-120' },
  athenaMist: { speaker: 'Athena', text: 'Take heart, Diomedes, and fight. I have put your father\'s strength in your breast. And I have lifted the mist from your eyes, so that you may know a god from a man.', greek: 'ΑΧΛΥΝ Δ’ ΑΥ ΤΟΙ ΑΠ’ ΟΦΘΑΛΜΩΝ ΕΛΟΝ', cite: '5.124-128' },
  athenaWarn: { speaker: 'Athena', text: 'If a god comes here to try you, do not fight the deathless ones. But if Aphrodite comes into the war, wound her with the sharp bronze.', cite: '5.129-132' },
  dioLion: { speaker: 'Narrator', text: 'He had been eager before. Now three times that fury took him, like a lion the shepherd has grazed and not killed, that leaps the wall of the fold.', cite: '5.134-142' },
  pandarusFalls: { speaker: 'Narrator', text: 'So Pandarus fell, and his bright armour rang upon him, and his life and his strength were loosed.', cite: '5.294-296' },
  aeneasStands: { speaker: 'Narrator', text: 'But Aeneas sprang down with his shield and his long spear, and stood over the body like a lion that trusts in his strength, ready to kill any man who came against him.', cite: '5.297-302' },
  dioStone: { speaker: 'Narrator', text: 'Then the son of Tydeus caught up a stone, a great weight, that two men could not carry, such as men are now. It crushed the hip of Aeneas. He dropped to his knee, and black night covered his eyes.', cite: '5.302-310' },
  aphroditeShields: { speaker: 'Narrator', text: 'He would have died there. But his mother Aphrodite saw it. She threw her white arms about her dear son, and spread a fold of her shining robe before him.', cite: '5.311-317' },
  dioAphrodite: { speaker: 'Diomedes', text: 'Keep away from war, daughter of Zeus! Is it not enough for you to beguile weak women?', cite: '5.348-349' },
  aphroditeWound: { speaker: 'Narrator', text: 'The spear cut her soft hand above the palm, and the blood of the gods ran out. She cried aloud, and let her son fall. But Apollo caught him up in a dark cloud.', cite: '5.336-346' },
  apolloWarns: { speaker: 'Apollo', text: 'Think, son of Tydeus, and give way! Do not set yourself beside the gods. The deathless ones and the men who walk the earth are not of one kind.', greek: 'ΦΡΑΖΕΟ, ΤΥΔΕΙΔΗ, ΚΑΙ ΧΑΖΕΟ', cite: '5.440-442' },
  aresComes: { speaker: 'Narrator', text: 'Now Hector came on with a shout, and Ares went with him, shaking a huge spear, now before Hector and now behind. Diomedes saw him, and shuddered.', cite: '5.590-596' },
  dioGiveGround: { speaker: 'Diomedes', text: 'Friends, a god goes beside Hector, in the shape of a man. Give ground, but keep your faces to the Trojans. Do not fight the gods!', cite: '5.601-606' },
  athenaReins: { speaker: 'Athena', text: 'Son of Tydeus, joy of my heart, do not fear Ares, nor any other god, while I am with you. Drive straight at him. Strike him close at hand.', greek: 'ΜΗΤΕ ΣΥ Γ’ ΑΡΗΑ ΤΟ ΓΕ ΔΕΙΔΙΘΙ', cite: '5.826-830' },
  athenaCap: { speaker: 'Narrator', text: 'She took the reins herself, and the oak axle groaned under the terrible goddess and the best of men. And she put on the cap of Hades, so that huge Ares should not see her.', cite: '5.837-845' },
  athenaStrike: { speaker: 'Athena', text: 'Now! Strike him, close at hand!', cite: '5.830' },
  aresWound: { speaker: 'Narrator', text: 'Athena leaned on the spear, and drove it into his belly, under the belt. And Ares roared, as loud as the war cry of nine thousand men, or ten thousand. Fear took Trojans and Achaeans alike.', cite: '5.856-863' },
  aresRises: { speaker: 'Narrator', text: 'As a dark mist comes out of the clouds, when the hot wind rises after the heat, so Ares of the bronze went up into the wide sky.', cite: '5.864-867' },

  // ---- Book VI (map) ----
  glaucus: { speaker: 'Narrator', text: 'Glaucus and Diomedes met between the armies, and found that their grandfathers had been guests and friends. They clasped hands and traded armour: gold for bronze, the worth of a hundred oxen for nine.', cite: '6.119-236' },
  hectorSent: { speaker: 'Narrator', text: 'The Trojans were giving way. So Hector left the fighting and went up into the city, to bid his mother and the women of Troy pray to Athena for pity.', cite: '6.73-118' },
  andromacheWall: { speaker: 'Narrator', text: 'He came to his own house, but his wife was not there. She had heard that the Trojans were hard pressed, and had run to the wall like a woman out of her mind, and the nurse went with her, carrying the child.', cite: '6.370-389' },

  // ---- Farewell (Books VI-VII) ----
  andromacheMeets: { speaker: 'Narrator', text: 'At the Scaean gate his wife came running to meet him, and the nurse with his little son, lovely as a star. Hector looked at the boy, and smiled in silence.', cite: '6.392-404' },
  andromachePleads: { speaker: 'Andromache', text: 'Your own courage will destroy you. Have you no pity for your baby, or for me, who will soon be your widow? Stay here, by the wall.', cite: '6.405-434' },
  andromacheAll: { speaker: 'Andromache', text: 'Achilles killed my father, and my seven brothers. Hector, you are my father now, and my mother, and my brother, and you are my strong husband.', greek: 'ΕΚΤΟΡ, ΑΤΑΡ ΣΥ ΜΟΙ ΕΣΣΙ ΠΑΤΗΡ ΚΑΙ ΠΟΤΝΙΑ ΜΗΤΗΡ', cite: '6.413-430' },
  hectorAnswers: { speaker: 'Hector', text: 'All this is on my mind too, my wife. But I would be ashamed before the men and women of Troy, if I hid from the battle like a coward.', cite: '6.441-446' },
  hectorFears: { speaker: 'Hector', text: 'Yet no grief to come hurts me so much as yours, when some Achaean in bronze leads you away weeping. Let the earth cover me before I hear you cry.', cite: '6.450-465' },
  astyanaxCries: { speaker: 'Narrator', text: 'He held out his arms for his son. But the boy shrank back crying, frightened by the bronze, and by the horsehair crest nodding on the helmet.', cite: '6.466-470' },
  helmetOff: { speaker: 'Narrator', text: 'His father laughed aloud, and his mother too. He laid the shining helmet on the ground, and kissed his dear son, and rocked him in his arms.', cite: '6.471-474' },
  hectorPrays: { speaker: 'Hector', text: 'Zeus, and all you gods, let this boy be first among the Trojans, as I am. And let men say of him one day, when he comes home from war: he is a far better man than his father.', greek: 'ΚΑΙ ΠΟΤΕ ΤΙΣ ΕΙΠΟΙ· ΠΑΤΡΟΣ Γ’ ΟΔΕ ΠΟΛΛΟΝ ΑΜΕΙΝΩΝ', cite: '6.475-481' },
  andromacheTears: { speaker: 'Narrator', text: 'He laid the boy in his wife\'s arms, and she held him to her breast, smiling through her tears. And her husband saw it, and pitied her.', greek: 'ΔΑΚΡΥΟΕΝ ΓΕΛΑΣΑΣΑ', cite: '6.482-485' },
  hectorFate: { speaker: 'Hector', text: 'Do not grieve too much for me. No man will send me down to Hades before my day. But no one born, brave or coward, has ever escaped his fate. Go home now.', cite: '6.486-493' },
  hectorChallenge: { speaker: 'Hector', text: 'Achaeans! Let your best man come out and fight me. If he kills me, let him give my body back to my people. If I kill him, I will do the same.', cite: '7.67-86' },
  ajaxLot: { speaker: 'Narrator', text: 'The lot fell to Ajax. He came on with long strides, smiling grimly, and his shield was like a tower: seven ox-hides, and an eighth skin of bronze.', cite: '7.181-223' },
  ajaxDares: { speaker: 'Ajax', text: 'Hector, now you will learn what champions the Achaeans have, even without Achilles the lion-hearted. Begin the fight!', cite: '7.226-232' },
  hectorKnows: { speaker: 'Hector', text: 'Ajax, do not try me like a feeble child. I know war well. I know how to swing my shield to the right and to the left.', cite: '7.234-241' },
  idaeusNight: { speaker: 'Idaeus', text: 'Fight no more, dear sons. Zeus loves you both, and you are both fine spearmen. But night is here, and it is good to give way to the night.', greek: 'ΝΥΞ Δ’ ΗΔΗ ΤΕΛΕΘΕΙ· ΑΓΑΘΟΝ ΚΑΙ ΝΥΚΤΙ ΠΙΘΕΣΘΑΙ', cite: '7.279-282' },
  ajaxYields: { speaker: 'Ajax', text: 'Let Hector say it first. It was he who called out our best. If he will stop, so will I.', cite: '7.284-286' },
  hectorGifts: { speaker: 'Hector', text: 'Ajax, let us give each other gifts, so that men may say: they fought with all the anger in their hearts, and then they made peace, and went home friends.', cite: '7.288-302' },
  giftsGiven: { speaker: 'Narrator', text: 'Hector gave him a silver-studded sword, with its sheath and its belt, and Ajax gave a war belt bright with purple. So they parted.', cite: '7.303-307' },

  // ---- Books VIII–X (map) ----
  embassy: { speaker: 'Narrator', text: 'The Trojans camped on the plain, their thousand fires like stars. Odysseus, Ajax and old Phoenix went to Achilles with gifts. He refused them all.', cite: '8.553-563, 9.308-429' },
  achillesChoice: { speaker: 'Achilles', text: 'My mother tells me two fates carry me toward death. If I stay and fight at Troy, my homecoming is lost, but my glory will never die.', greek: 'ΚΛΕΟΣ ΑΦΘΙΤΟΝ ΕΣΤΑΙ', cite: '9.410-416' },
  nestorSpy: { speaker: 'Nestor', text: 'Is there no man who would trust his own daring and go among the Trojans tonight, to learn what they plan?', cite: '10.204-210' },
  diomedesPick: { speaker: 'Diomedes', text: 'If you would have me choose a comrade, how could I forget godlike Odysseus? With him at my side we would come back even out of blazing fire.', cite: '10.242-247' },

  // ---- 2 The Night Raid (Book X) ----
  nightOut: { speaker: 'Narrator', text: 'They went through the black night like two lions, among the slaughter and the corpses, over the armour and the dark blood.', cite: '10.297-298' },
  heron: { speaker: 'Odysseus', text: 'A heron on our right, sent by Athena. Hear me, daughter of Zeus, you who stand by me in all my labours.', cite: '10.274-280' },
  dolonComes: { speaker: 'Odysseus', text: 'Diomedes, a man is coming from the Trojan camp. A spy on our ships, or a looter of the dead. Let him pass us, then we run him down.', cite: '10.341-348' },
  dolonHide: { speaker: 'Narrator', text: 'They lay down among the corpses off the path, and he ran past them, unaware: Dolon, in a grey wolfskin and a cap of ferret hide.', cite: '10.334-350' },
  dolonRun: { speaker: 'Diomedes', text: 'Stop, or I will catch you with my spear!', cite: '10.370-371' },
  dolonCaught: { speaker: 'Dolon', text: 'Take me alive! I will ransom myself. My father has bronze and gold and hard-wrought iron.', cite: '10.378-381' },
  dolonAsk: { speaker: 'Odysseus', text: 'Courage. Do not think of death. But tell me true: where does Hector sleep, and where do the Trojans keep their watch?', cite: '10.383-389' },
  dolonTells: { speaker: 'Dolon', text: 'The Thracians have just come, apart from the rest, at the very end. Their king is Rhesus. His horses are the finest I have seen, whiter than snow and swift as the wind.', cite: '10.433-437' },
  dolonDeath: { speaker: 'Narrator', text: 'He reached to touch Diomedes\' chin in supplication, but Diomedes struck him on the neck with his sword, and his head was in the dust while he still spoke.', cite: '10.454-457' },
  thraciansAsleep: { speaker: 'Narrator', text: 'They came to the camp of the Thracians. The men slept, worn out with toil, their armour laid neatly by them, and each man\'s horses beside him.', cite: '10.469-473' },
  strikeSleepers: { speaker: 'Odysseus', text: 'There is the man, Diomedes, and there the horses Dolon told us of. Kill the men. Leave the horses to me.', cite: '10.477-481' },
  rhesus: { speaker: 'Narrator', text: 'The thirteenth was the king himself. He breathed hard in his sleep, for an evil dream stood over his head that night.', cite: '10.494-497' },
  thraciansWake: { speaker: 'Narrator', text: 'Apollo saw Athena by Diomedes, and in anger roused Hippocoon, counsellor of the Thracians. He woke, and cried aloud.', cite: '10.515-522' },
  horses: { speaker: 'Odysseus', text: 'The horses! Up, Diomedes, and away to the ships before a god rouses the Trojans.', cite: '10.498-511' },
  horsesTaken: { speaker: 'Narrator', text: 'Odysseus drove the horses out with his bow, for he had not thought to take the shining whip from the chariot, and they flew gladly toward the hollow ships.', cite: '10.498-514' },

  // ---- Book XI (map) ----
  agamemnonAristeia: { speaker: 'Narrator', text: 'At dawn Agamemnon put on his bronze and drove the Trojans back to the Scaean gate, until a spear tore his arm and he went back to the ships in pain.', cite: '11.15-283' },
  diomedesShot: { speaker: 'Narrator', text: 'Paris, hiding behind a grave mound, shot Diomedes through the foot. And Odysseus was left alone, with no Achaean beside him, for fear had taken them all.', cite: '11.369-402' },

  // ---- 3 Odysseus Alone (Book XI) ----
  aloneThink: { speaker: 'Odysseus', text: 'What will become of me? It is bad if I run in fear of their numbers, worse if I am caught alone. But why does my heart debate this? I know that cowards leave the fight.', greek: 'ΩΜΟΙ ΕΓΩ, ΤΙ ΠΑΘΩ;', cite: '11.404-410' },
  aloneJackals: { speaker: 'Narrator', text: 'The Trojans closed round him, as hounds and young men press round a wild boar that comes out of the thicket, whetting its white tusks.', cite: '11.414-418' },
  socus: { speaker: 'Socus', text: 'Famous Odysseus, today you will boast of killing both sons of Hippasus, or lose your life to my spear!', cite: '11.430-433' },
  socusWound: { speaker: 'Narrator', text: 'Socus struck his round shield. The spear drove through it and tore the skin from his side, but Athena did not let it reach his vitals.', cite: '11.434-438' },
  socusDead: { speaker: 'Odysseus', text: 'Socus, the end has come for you. No father or mother will close your eyes. The birds will tear you.', cite: '11.441-455' },
  aloneCall: { speaker: 'Odysseus', text: 'Menelaus! Ajax! To me!', cite: '11.461-463' },
  menelausHears: { speaker: 'Menelaus', text: 'Ajax, I hear Odysseus calling, like a man cut off alone. Come, let us go to him through the press.', cite: '11.465-471' },
  ajaxCome: { speaker: 'Narrator', text: 'Ajax came near, carrying his shield like a tower, and the Trojans scattered this way and that.', greek: 'ΦΕΡΩΝ ΣΑΚΟΣ ΗΥΤΕ ΠΥΡΓΟΝ', cite: '11.485-486' },
  aloneEnd: { speaker: 'Narrator', text: 'Menelaus took Odysseus by the hand and led him out of the throng, while his squire drove up the chariot.', cite: '11.487-488' },

  // ---- Books XII–XVIII (map) ----
  wall: { speaker: 'Narrator', text: 'Hector smashed the gate of the Achaean wall with a great stone. His eyes blazed like fire as he leapt through, and the Trojans poured in toward the ships.', cite: '12.445-471' },
  patroclusAsks: { speaker: 'Patroclus', text: 'Achilles, if you will not fight, then lend me your armour. The Trojans may take me for you, and draw back from the ships.', cite: '16.36-43' },
  patroclusDies: { speaker: 'Narrator', text: 'Patroclus drove the Trojans to the walls, until Apollo struck him, Euphorbus speared him, and Hector gave the last blow.', cite: '16.786-857' },
  antilochusNews: { speaker: 'Antilochus', text: 'Son of Peleus, Patroclus lies dead. They are fighting over his naked body. Hector has your armour.', cite: '18.18-21' },
  grief: { speaker: 'Narrator', text: 'A black cloud of grief came over Achilles. He poured dust over his head and lay in the dust, and tore his hair.', cite: '18.22-27' },

  // ---- 4 The Trench (Book XVIII) ----
  irisCome: { speaker: 'Iris', text: 'Rise, son of Peleus. Hector longs to cut off Patroclus\' head and set it on the palisade. Go to the trench as you are, and show yourself to the Trojans.', cite: '18.170-198' },
  aegisFlame: { speaker: 'Narrator', text: 'Athena threw the tasselled aegis round his mighty shoulders, and set a golden cloud about his head, and from it blazed a fire.', cite: '18.203-206' },
  shoutObj: { speaker: 'Narrator', text: 'He stood at the trench, and did not go among the Achaeans. There he shouted, and far off Pallas Athena raised her voice with his.', cite: '18.215-218' },
  shout1: { speaker: 'Narrator', text: 'Clear as a trumpet\'s note when an enemy besieges a city, so clear rang out the voice of the son of Aeacus.', cite: '18.219-221' },
  shout2: { speaker: 'Narrator', text: 'When the Trojans heard the brazen voice of Achilles, their hearts were shaken, and the horses swung the chariots round.', cite: '18.222-224' },
  shout3: { speaker: 'Narrator', text: 'Three times great Achilles shouted across the trench, and three times the Trojans and their allies were thrown into confusion.', cite: '18.228-229' },
  trojansCrush: { speaker: 'Narrator', text: 'Twelve of their best men died there among their own chariots and spears.', cite: '18.230-231' },
  carryPatroclus: { speaker: 'Achilles', text: 'Bring him out of the arrows. Lay him on the bier.', cite: '18.231-233' },
  achillesWeeps: { speaker: 'Achilles', text: 'I will not bury you, Patroclus, until I bring here the armour and the head of Hector, who killed you.', cite: '18.333-335' },

  // ---- Books XVIII–XX (map) ----
  shield: { speaker: 'Narrator', text: 'Hephaestus made him a shield, great and strong, and on it he wrought the earth and sky and sea, the sun and moon, and two cities of mortal men.', cite: '18.478-490' },
  reconcile: { speaker: 'Achilles', text: 'Son of Atreus, let it be done with. I end my anger now.', cite: '19.56-68' },
  xanthus: { speaker: 'Xanthus', text: 'This time we will bring you home alive, mighty Achilles. But the day of your death is near.', cite: '19.408-417' },
  arming: { speaker: 'Narrator', text: 'His teeth gnashed, his eyes blazed like fire, and unbearable grief entered his heart as he put on the gifts of the god. The helmet shone like a star, and the golden plumes Hephaestus set about the crest waved.', cite: '19.365-383' },

  // ---- 6 Achilles Returns (Book XX) ----
  returnsOpen: { speaker: 'Narrator', text: 'So the Achaeans armed beside the beaked ships around you, son of Peleus, insatiate of war. And Zeus let the gods go down to the battle, each to the side he loved.', cite: '20.1-4, 20.22-31' },
  myrmidonsForm: { speaker: 'Achilles', text: 'Myrmidons! Let no man forget the threats you made against the Trojans while I raged. Now the fight is here. Close up, and with me!', cite: '16.200-209' },
  iphition: { speaker: 'Narrator', text: 'First he killed Iphition, a brave leader of many men, born of a river nymph beneath snowy Tmolus.', cite: '20.382-392' },
  aeneasFaces: { speaker: 'Aeneas', text: 'Son of Peleus, do not think to frighten me with words, like a child. We know each other\'s birth and parents. Come, let us taste each other with bronze spears.', cite: '20.200-258' },
  aeneasSaved: { speaker: 'Narrator', text: 'Then Poseidon shed a mist over the eyes of Achilles, and lifted Aeneas high off the ground and over the ranks of men, and set him down at the edge of the battle.', cite: '20.318-329' },
  achillesWonder: { speaker: 'Achilles', text: 'What great marvel is this? My spear lies on the ground, and the man I threw it at is gone. So Aeneas too was dear to the gods. Let him go.', cite: '20.344-350' },
  polydorus: { speaker: 'Narrator', text: 'Polydorus, youngest of Priam\'s sons, the swiftest of foot, his father forbade to fight. In his folly he ran out through the front ranks to show his speed.', cite: '20.407-412' },
  hectorComes: { speaker: 'Hector', text: 'Son of Peleus, do not think to frighten me with words. I know you are mighty, and I far weaker. But this lies on the knees of the gods.', cite: '20.431-437' },
  achillesHector: { speaker: 'Achilles', text: 'Here is the man who has most wounded my heart, who killed my beloved friend. Come closer, so you may reach your death the sooner!', cite: '20.425-429' },
  apolloHector: { speaker: 'Narrator', text: 'But Apollo snatched Hector away, easily, as a god can, and hid him in a thick mist. Three times swift Achilles rushed at him, and three times he struck the deep mist.', cite: '20.443-447' },
  dogEscaped: { speaker: 'Achilles', text: 'Dog, you have escaped death again. Phoebus Apollo saved you. But I will finish you when we meet, if a god stands by me too.', cite: '20.449-453' },
  fireRage: { speaker: 'Narrator', text: 'As a monstrous fire rages through the deep glens of a dry mountain, so Achilles raged everywhere with his spear, like a god, and the black earth ran with blood.', cite: '20.490-494' },

  // ---- 5 The River (Book XXI) ----
  riverDrive: { speaker: 'Narrator', text: 'When they came to the ford of the fair-flowing Xanthus, Achilles split the Trojans. Half fled to the city; half were penned in the deep river.', cite: '21.1-11' },
  riverFight: { speaker: 'Achilles', text: 'Into the river, then. Let Scamander take them.' },
  lycaon: { speaker: 'Lycaon', text: 'I clasp your knees, Achilles. Respect me and pity me. I am not of the same womb as Hector, who killed your friend.', cite: '21.74-96' },
  achillesLycaon: { speaker: 'Achilles', text: 'Come, friend, you must die too. Why lament like this? Patroclus died, a far better man than you.', greek: 'ΑΛΛΑ, ΦΙΛΟΣ, ΘΑΝΕ ΚΑΙ ΣΥ', cite: '21.106-107' },
  asteropaeus: { speaker: 'Asteropaeus', text: 'Son of Peleus, why ask my birth? I come from deep-soiled Paeonia, and I am the grandson of the river Axius.', cite: '21.153-160' },
  scamanderSpeaks: { speaker: 'Scamander', text: 'Achilles, my lovely streams are full of corpses. I cannot pour my water into the bright sea. Drive them onto the plain. Stop!', cite: '21.214-221' },
  achillesDefies: { speaker: 'Achilles', text: 'It will be as you say, Scamander. But I will not stop killing Trojans until I have penned them in their city and faced Hector.', cite: '21.223-226' },
  riverRises: { speaker: 'Narrator', text: 'The river rushed at him, swelling high and roaring like a bull. The great wave stood over Achilles and beat on his shield.', cite: '21.234-242' },
  riverPray: { speaker: 'Achilles', text: 'Father Zeus, will no god save me from the river? Let me not die like a herdsman\'s boy swept off by a winter torrent.', cite: '21.273-283' },
  hephaestus: { speaker: 'Narrator', text: 'Hera cried out to Hephaestus, and he turned a wondrous fire on the river. The elms and willows burned, and the eels and fishes writhed in the boiling water.', cite: '21.328-355' },
  riverYield: { speaker: 'Scamander', text: 'Hephaestus, no god can stand against you. Let it be. Let Achilles drive the Trojans from their city. What is the strife to me?', cite: '21.357-360' },

  // ---- Book XXI–XXII (map) ----
  agenor: { speaker: 'Narrator', text: 'Apollo took the shape of Agenor and led Achilles away across the plain, while the routed Trojans crowded gladly into the city like fawns.', cite: '21.595-611' },
  priamBegs: { speaker: 'Priam', text: 'Hector, my child, do not wait for that man alone, outside the walls. Come inside, and save the men and women of Troy.', cite: '22.38-57' },
  hecuba: { speaker: 'Hecuba', text: 'Hector, my son, pity me. Remember the breast I gave you. Fight him from inside the wall.', cite: '22.82-89' },

  // ---- 6 Hector (Book XXII) ----
  hectorWaits: { speaker: 'Narrator', text: 'Hector stood before the Scaean gate, as a snake waits at its hole for a man, swollen with poison.', cite: '22.93-97' },
  hectorThinks: { speaker: 'Hector', text: 'Better to meet him in battle at once, and see to which of us Zeus gives the glory.', cite: '22.129-130' },
  hectorFlees: { speaker: 'Narrator', text: 'But trembling took Hector when he saw him, and he could no longer stand. He left the gate behind him, and ran.', cite: '22.136-137' },
  chaseFalcon: { speaker: 'Narrator', text: 'As a falcon in the mountains swoops on a trembling dove, so Achilles flew straight at him.', cite: '22.139-142' },
  chaseSprings: { speaker: 'Narrator', text: 'Past the lookout and the wind-blown fig tree they ran, to the two springs of Scamander, one warm, one cold as snow, where Trojan wives once washed their shining clothes.', cite: '22.145-156' },
  chaseLap: { speaker: 'Narrator', text: 'Three times they circled the city of Priam on their swift feet, and all the gods looked on.', cite: '22.165-166' },
  chaseDream: { speaker: 'Narrator', text: 'As in a dream a man cannot catch the one he chases, nor can the other escape, so Achilles could not catch him, nor Hector get away.', cite: '22.199-201' },
  deiphobus: { speaker: 'Hector', text: 'Deiphobus! You came out for me, brother, when the others stayed inside. Let us stand and fight him together.', cite: '22.229-237' },
  hectorTurns: { speaker: 'Hector', text: 'I will not run from you any longer, son of Peleus. Let us swear by the gods: if Zeus gives me the victory, I will not shame your body.', cite: '22.250-259' },
  achillesRefuse: { speaker: 'Achilles', text: 'Hector, do not talk to me of oaths. There are no oaths between lions and men, nor do wolves and lambs agree.', greek: 'ΩΣ ΟΥΚ ΕΣΤΙ ΛΕΟΥΣΙ ΚΑΙ ΑΝΔΡΑΣΙΝ ΟΡΚΙΑ ΠΙΣΤΑ', cite: '22.261-264' },
  hectorAlone: { speaker: 'Hector', text: 'Deiphobus! A spear! ... He is gone. The gods have called me to my death. Athena deceived me.', cite: '22.294-299' },
  hectorCharge: { speaker: 'Hector', text: 'Let me not die without a fight and without glory, but do some great thing first, for men to come to hear of.', greek: 'ΜΗ ΜΑΝ ΑΣΠΟΥΔΙ ΓΕ ΚΑΙ ΑΚΛΕΙΩΣ ΑΠΟΛΟΙΜΗΝ', cite: '22.304-305' },
  hectorThroat: { speaker: 'Narrator', text: 'His bronze armour covered all of him, but at the collarbone, where the throat joins the shoulder, there was an opening. There Achilles drove his spear.', cite: '22.322-327' },
  hectorDying: { speaker: 'Hector', text: 'I know you well. Your heart is iron. But beware, lest I become the gods\' anger on you, on the day when Paris and Phoebus Apollo kill you at the Scaean gate.', cite: '22.356-360' },
  hectorEnd: { speaker: 'Achilles', text: 'Die. I will take my own death whenever Zeus and the other gods wish to bring it.', cite: '22.365-366' },

  // ---- Book XXIII (map) ----
  ghost: { speaker: 'Patroclus', text: 'You sleep, Achilles, and have forgotten me. Bury me quickly, so I may pass the gates of Hades. And let one urn hold both our bones.', cite: '23.69-92', shade: true },
  pyre: { speaker: 'Narrator', text: 'They built a pyre a hundred feet each way and laid Patroclus on top. All night Achilles poured wine on the ground and called on the soul of his friend.', cite: '23.163-225' },

  // ---- 7 The Games (Book XXIII) ----
  gamesOpen: { speaker: 'Achilles', text: 'Now the footrace. Here is the prize: a silver mixing bowl, the loveliest in all the world, made by the skilled Sidonians.', cite: '23.740-749' },
  runners: { speaker: 'Narrator', text: 'Up rose swift Ajax, son of Oileus, and Odysseus of many devices, and after them Antilochus, who outran all the young men.', cite: '23.754-756' },
  raceGo: { speaker: 'Achilles', text: 'To the post and back. Go!', cite: '23.757-758' },
  raceClose: { speaker: 'Narrator', text: 'Close behind Ajax ran Odysseus, as close as the rod to a woman\'s breast when she draws it to the weaving. His feet trod in Ajax\'s tracks before the dust settled.', cite: '23.759-765' },
  racePray: { speaker: 'Odysseus', text: 'Hear me, goddess, grey-eyed Athena. Be kind, and come to help my feet!', cite: '23.770' },
  raceAthena: { speaker: 'Narrator', text: 'Pallas Athena heard him, and made his limbs light, his feet and his hands.', cite: '23.771-772' },
  raceSlip: { speaker: 'Narrator', text: 'As they were about to dart up for the prize, Ajax slipped as he ran, for Athena tripped him, where the dung was spread from the slaughtered bulls.', cite: '23.773-777' },
  ajaxDung: { speaker: 'Ajax', text: 'Curse it! The goddess tripped my feet, the one who always stands by Odysseus like a mother!', cite: '23.782-783' },
  raceWin: { speaker: 'Antilochus', text: 'You know it well, friends: the immortals still honour the older men. It is hard for any Achaean to race him, except Achilles.', cite: '23.787-792' },
  raceLost: { speaker: 'Antilochus', text: 'The bowl is mine, son of Laertes!' },

  // ---- Book XXIV (map) ----
  hectorDragged: { speaker: 'Narrator', text: 'Still Achilles could not rest. Each dawn he tied Hector behind his chariot, and dragged him three times round the tomb of Patroclus. But Apollo pitied the dead man, and kept his body whole.', cite: '24.3-21' },
  zeusRansom: { speaker: 'Narrator', text: 'On the twelfth day Zeus sent Thetis to her son: let him give back the body, for the gods were angry. And he sent Iris to Priam: let him go to the ships with a ransom, alone.', cite: '24.104-158' },
  priamSets: { speaker: 'Narrator', text: 'Hecuba wept and begged him to stay. But the old king loaded a wagon with robes and gold, and drove out of the gate, and his people followed him in tears, as if he were going to his death.', cite: '24.200-328' },

  // ---- The Ransom (Book XXIV) ----
  priamNight: { speaker: 'Narrator', text: 'Darkness had come down over the earth when Priam and his herald stopped by the river. And out of the dark a stranger came toward them.', cite: '24.349-353' },
  idaeusFear: { speaker: 'Idaeus', text: 'Think quickly, my king. I see a man, and I fear he will cut us to pieces. Shall we run, or clasp his knees and beg for pity?', cite: '24.354-357' },
  hermesAsks: { speaker: 'Hermes', text: 'Father, where are you driving through the night, when other men are asleep? The Achaeans hate you, and they are close. But I will not harm you. You are like my own dear father.', cite: '24.362-371' },
  hermesLeads: { speaker: 'Hermes', text: 'Come. I will be your guide, and no one will dare to touch you while I am near.', cite: '24.437-439' },
  priamSon: { speaker: 'Priam', text: 'Tell me the truth. Is my son still by the ships? Or has Achilles cut him up already, and thrown him to his dogs?', cite: '24.406-409' },
  hermesBody: { speaker: 'Hermes', text: 'No dogs have touched him, old man, and no birds. He lies there fresh as dew, and all his wounds have closed. The blessed gods care for your son, even in death.', cite: '24.411-423' },
  hermesStill: { speaker: 'Hermes', text: 'The watch is coming. Do not move.' },
  hermesNear: { speaker: 'Hermes', text: 'Stay close to me, father.' },
  sentryCall: { speaker: 'Achaean', text: 'Who is there? Stop that man!' },
  guardsSleep: { speaker: 'Narrator', text: 'The guards at the trench were busy with their supper. Hermes poured sleep over them all, and pushed back the bars, and opened the gates.', cite: '24.443-447' },
  hermesGod: { speaker: 'Hermes', text: 'Old man, I am a god. I am Hermes, and my father sent me to guide you. Now I must go. Go in, and clasp the knees of Achilles, and beg him by his father.', cite: '24.460-467' },
  priamKneels: { speaker: 'Narrator', text: 'Great Priam came in, and no one saw him. He came up close, and clasped the knees of Achilles, and kissed his hands, those terrible hands that had killed so many of his sons.', greek: 'ΧΕΙΡΑΣ ΔΕΙΝΑΣ ΑΝΔΡΟΦΟΝΟΥΣ', cite: '24.477-479' },
  priamKiss: { speaker: 'Priam', text: 'Remember your own father, Achilles. I have endured what no man on earth has endured before: I have put to my lips the hand of the man who killed my son.', greek: 'ΜΝΗΣΑΙ ΠΑΤΡΟΣ ΣΟΙΟ, ΘΕΟΙΣ ΕΠΙΕΙΚΕΛ’ ΑΧΙΛΛΕΥ', cite: '24.486-506' },
  bothWeep: { speaker: 'Narrator', text: 'The two of them remembered. Priam wept for Hector, crouched at Achilles\' feet, and Achilles wept for his father, and again for Patroclus.', cite: '24.509-512' },
  achillesPity: { speaker: 'Achilles', text: 'Poor man, how did you dare to come here alone, to look at the man who killed so many of your sons? Your heart must be iron. Come, sit. Let us leave our sorrow in our hearts, deep as it is.', cite: '24.515-524' },
  achillesJars: { speaker: 'Achilles', text: 'Two great clay jars stand on the floor of Zeus. One holds evils, and the other holds blessings. He mixes them for every man. My father had his share of both, and so, old man, have you.', greek: 'ΔΟΙΟΙ ΓΑΡ ΤΕ ΠΙΘΟΙ ΚΑΤΑΚΕΙΑΤΑΙ ΕΝ ΔΙΟΣ ΟΥΔΕΙ', cite: '24.527-548' },
  hectorLifted: { speaker: 'Narrator', text: 'The women washed the body, and wrapped it in a fine cloak. Then Achilles lifted him in his own arms, and his friends helped him lay Hector on the wagon.', cite: '24.587-590' },
  achillesPatroclus: { speaker: 'Achilles', text: 'Patroclus, do not be angry with me, if you hear, even in the house of Hades, that I gave Hector back to his father.', cite: '24.591-595' },
  priamDays: { speaker: 'Priam', text: 'Give us nine days to weep for Hector in our halls. On the tenth we will bury him, and on the eleventh we will raise his mound. And on the twelfth we will fight, if we must.', greek: 'ΤΗΙ ΔΕ ΔΥΩΔΕΚΑΤΗΙ ΠΟΛΕΜΙΞΟΜΕΝ, ΕΙ ΠΕΡ ΑΝΑΓΚΗ', cite: '24.660-667' },
  achillesTruce: { speaker: 'Achilles', text: 'It will be as you ask, old Priam. I will hold back the war for as long as you say.', cite: '24.669-670' },

  // ---- The burial of Hector (map) ----
  cassandraSees: { speaker: 'Narrator', text: 'At dawn Cassandra saw them from the heights of Troy: her father in his chariot, and her brother on the wagon. She cried out to the whole city, and not a man or woman stayed behind the walls.', cite: '24.695-709' },
  helenMourns: { speaker: 'Narrator', text: 'His wife wept for him, and his mother. And last of all Helen: in all her years at Troy, she said, she had never heard one harsh word from Hector.', cite: '24.723-775' },
  hectorPyre: { speaker: 'Narrator', text: 'For nine days they brought in wood from the hills. On the tenth they carried him out, weeping, and laid him on the pyre. And they gathered his white bones in a golden chest, and wrapped it in soft purple robes.', cite: '24.783-796' },
  hectorBuried: { speaker: 'Narrator', text: 'So they held the funeral of Hector, tamer of horses.', greek: 'ΩΣ ΟΙ Γ’ ΑΜΦΙΕΠΟΝ ΤΑΦΟΝ ΕΚΤΟΡΟΣ ΙΠΠΟΔΑΜΟΙΟ', cite: '24.804' },

  // ---- before the River (map) ----
  toTheFord: { speaker: 'Narrator', text: 'As oxen trample white barley on a threshing floor, so the horses of Achilles trampled the dead and the shields, and the axle beneath was spattered with blood.', cite: '20.495-502' },

  // ---- Battle barks ----
  atThem: { speaker: 'Odysseus', text: 'At them!' },
  atThemA: { speaker: 'Achilles', text: 'Now, Trojans!' },
  atThemM: { speaker: 'Menelaus', text: 'At them, oath-breakers!' },
  holdFast: { speaker: 'Achaean', text: 'Friends, be men, and take up a valiant heart!', greek: 'Ω ΦΙΛΟΙ, ΑΝΕΡΕΣ ΕΣΤΕ, ΚΑΙ ΑΛΚΙΜΟΝ ΗΤΟΡ ΕΛΕΣΘΕ', cite: '15.561' },
  endure: { speaker: 'Odysseus', text: 'Endure, my heart. You have endured worse than this.', greek: 'ΤΕΤΛΑΘΙ ΔΗ, ΚΡΑΔΙΗ' },
};

/**
 * The chapters the player plays, in order. hero: who the player is (a HEROES key).
 * scene: world.setScene() config. loadout: the player's gear at the start (player.setLoadout).
 * Each chapter's script lives in game/story.js under the same id.
 */
export const CHAPTERS = [
  { id: 'quarrel', title: 'The Quarrel', book: 'Book I', kicker: 'The wrath of Achilles', hero: 'achilles', scene: { base: 'coast', sets: ['camp'], time: 'morning' }, tier: 1,
    loadout: { sword: true, shield: false, spears: 0, bow: false, arrows: 0, weapon: 'sword' } },
  { id: 'thersites', title: 'Thersites', book: 'Book II', kicker: 'The army runs for the ships', hero: 'odysseus', scene: { base: 'coast', sets: ['camp'], time: 'morning' }, tier: 1,
    loadout: { sword: false, shield: false, spears: 0, bow: false, arrows: 0, fists: true, weapon: 'fists' } },
  // One spear, as each man had in the duel (3.338-339): the throw, then the sword. The truce part gives two.
  { id: 'duel', title: 'The Duel', book: 'Book III', kicker: 'Menelaus and Paris', hero: 'menelaus', scene: { base: 'coast', sets: ['plain'], time: 'morning' }, tier: 1, combat: true,
    loadout: { sword: true, shield: true, spears: 1, bow: false, arrows: 0, weapon: 'spear' },
    // "Fight again" after a fall in the battle starts at Pandarus' arrow, the duel already won.
    checkpoints: { truce: { scene: { base: 'coast', sets: ['plain'], time: 'morning' }, kicker: 'The truce is broken', place: 'coastBattle' } } },
  // The day of Diomedes (Book V). The fight with Ares is its second part: "Fight again" starts there.
  { id: 'diomedes', title: 'Diomedes', book: 'Book V', kicker: 'The man who wounded the gods', hero: 'diomedes', scene: { base: 'coast', sets: ['plain'], time: 'noon' }, tier: 2, combat: true,
    loadout: { sword: true, shield: true, spears: 2, bow: false, arrows: 0, weapon: 'spear' },
    checkpoints: { ares: { scene: { base: 'coast', sets: ['plain'], time: 'noon' }, kicker: 'Ares', place: 'coastBattle' } } },
  { id: 'farewell', title: 'Farewell', book: 'Book VI', kicker: 'Hector and Andromache', hero: 'hector', scene: { base: 'coast', sets: ['walls'], time: 'morning' }, tier: 2, combat: true,
    loadout: { sword: true, shield: true, spears: 2, bow: false, arrows: 0, weapon: 'spear' },
    prewarm: ['plain'], // the duel with Ajax (Book VII) is out on the plain
    // "Fight again" after a fall in the duel starts at the duel, the farewell already said.
    checkpoints: { duelAjax: { scene: { base: 'coast', sets: ['plain'], time: 'dusk' }, kicker: 'The duel with Ajax', place: 'coastCalm' } } },
  { id: 'dolon', title: 'The Night Raid', book: 'Book X', kicker: 'Odysseus and Diomedes', hero: 'odysseus', scene: { base: 'coast', sets: ['plain'], time: 'moonlit' }, tier: 1, combat: true,
    loadout: { sword: true, shield: true, spears: 2, bow: true, arrows: 12, weapon: 'sword' },
    // "Fight again" after a fall among the Thracians starts at their camp, Dolon already dead.
    checkpoints: { camp: { scene: { base: 'coast', sets: ['plain'], time: 'moonlit' }, kicker: 'The Thracian camp', place: 'coastCalm' } } },
  { id: 'alone', title: 'Odysseus Alone', book: 'Book XI', kicker: 'Cut off on the plain', hero: 'odysseus', scene: { base: 'coast', sets: ['plain'], time: 'afternoon' }, tier: 2, combat: true,
    loadout: { sword: true, shield: true, spears: 2, bow: true, arrows: 12, weapon: 'sword' },
    checkpoints: { ajax: { scene: { base: 'coast', sets: ['plain'], time: 'afternoon' }, kicker: 'Hold your ground', place: 'coastBattle' } } },
  { id: 'trench', title: 'The Trench', book: 'Book XVIII', kicker: 'Achilles shows himself', hero: 'achilles', scene: { base: 'coast', sets: ['camp'], time: 'dusk' }, tier: 2,
    loadout: { sword: false, shield: false, spears: 0, bow: false, arrows: 0, fists: true, weapon: 'fists' },
    checkpoints: { carry: { scene: { base: 'coast', sets: ['camp'], time: 'dusk' }, kicker: 'Patroclus', place: 'coastBattle' } } },
  { id: 'returns', title: 'Achilles Returns', book: 'Book XX', kicker: 'The Myrmidons go to war', hero: 'achilles', scene: { base: 'coast', sets: ['plain'], time: 'morning' }, tier: 2, combat: true,
    loadout: { sword: true, shield: true, spears: 2, bow: false, arrows: 0, weapon: 'spear' },
    checkpoints: { hector: { scene: { base: 'coast', sets: ['plain'], time: 'morning' }, kicker: 'Hector', place: 'coastBattle' } } },
  { id: 'river', title: 'The River', book: 'Book XXI', kicker: 'Achilles and Scamander', hero: 'achilles', scene: { base: 'coast', sets: ['river'], time: 'noon' }, tier: 2, combat: true,
    loadout: { sword: true, shield: true, spears: 2, bow: false, arrows: 0, weapon: 'sword' },
    // "Fight again" after a fall in the flood starts at the flood, not back in the fighting.
    checkpoints: { flood: { scene: { base: 'coast', sets: ['river'], time: 'noon' }, kicker: 'The river rises', place: 'coastBattle' } } },
  { id: 'hector', title: 'Hector', book: 'Book XXII', kicker: 'Before the Scaean gate', hero: 'achilles', scene: { base: 'coast', sets: ['walls'], time: 'afternoon' }, tier: 3, combat: true,
    loadout: { sword: true, shield: true, spears: 1, bow: false, arrows: 0, weapon: 'sword' },
    checkpoints: { duel: { scene: { base: 'coast', sets: ['walls'], time: 'afternoon' }, kicker: 'The duel', place: 'coastBattle' } } },
  { id: 'games', title: 'The Games', book: 'Book XXIII', kicker: 'The footrace', hero: 'odysseus', scene: { base: 'coast', sets: ['camp'], time: 'morning' }, tier: 1,
    loadout: { sword: false, shield: false, spears: 0, bow: false, arrows: 0, fists: true, weapon: 'fists' } },
  { id: 'priam', title: 'The Ransom', book: 'Book XXIV', kicker: 'Priam and Achilles', hero: 'priam', scene: { base: 'coast', sets: ['plain'], time: 'moonlit' }, tier: 1,
    // An old man come to beg: he carries nothing and strikes no one (noAttack, player.js setLoadout).
    loadout: { sword: false, shield: false, spears: 0, bow: false, arrows: 0, fists: true, weapon: 'fists', noAttack: true },
    prewarm: ['camp'], // the gate of the camp and the hut of Achilles
    checkpoints: { hut: { scene: { base: 'coast', sets: ['camp'], time: 'moonlit' }, kicker: 'The hut of Achilles', place: 'coastCalm' } } },
];

/** Display names of the heroes. */
export const HEROES = Object.freeze({
  odysseus: { name: 'Odysseus', epithet: 'of many devices', greek: 'ΟΔΥΣΣΕΥΣ' },
  achilles: { name: 'Achilles', epithet: 'swift-footed', greek: 'ΑΧΙΛΛΕΥΣ' },
  menelaus: { name: 'Menelaus', epithet: 'of the loud war cry', greek: 'ΜΕΝΕΛΑΟΣ' },
  diomedes: { name: 'Diomedes', epithet: 'of the great war cry', greek: 'ΔΙΟΜΗΔΗΣ' },
  ajax: { name: 'Ajax', epithet: 'bulwark of the Achaeans', greek: 'ΑΙΑΣ' },
  patroclus: { name: 'Patroclus', epithet: 'of the horsemen', greek: 'ΠΑΤΡΟΚΛΟΣ' },
  hector: { name: 'Hector', epithet: 'of the shining helm', greek: 'ΕΚΤΩΡ' },
  priam: { name: 'Priam', epithet: 'the old king', greek: 'ΠΡΙΑΜΟΣ' },
});
/** The hero of chapter `c` (a CHAPTERS entry), 'odysseus' if it names none. */
export const heroOf = (c) => (c && c.hero) || 'odysseus';
/**
 * The heroes whose third-person bodies are built at boot (gfx/thirdperson.js prebuild): those of
 * the chapters reached (1-based) and of the next one, Achilles first (he is the Palaestra's hero).
 */
export function prebuildHeroes(reached) {
  const last = Math.min(CHAPTERS.length, Math.max(1, Math.floor(Number(reached) || 1)) + 1);
  const out = ['achilles'];
  for (let i = 0; i < last; i++) {
    const h = heroOf(CHAPTERS[i]);
    if (!out.includes(h)) out.push(h);
  }
  return out;
}

/** Chapter by id, and its 1-based number. */
export const chapterById = (id) => CHAPTERS.find((c) => c.id === id) || null;
export const chapterNumber = (id) => CHAPTERS.findIndex((c) => c.id === id) + 1;

/** The chapter the war has reached (1-based), from the saved progress (`iliad.progress`: { chapter, id, done }). */
export function progressChapter(p) {
  if (!p || typeof p !== 'object') return 1;
  let byId = typeof p.id === 'string' ? chapterNumber(p.id) : 0;
  // Finished when this was the last chapter: the poem has gone on since, and the next is reached.
  if (byId > 0 && p.done === true) byId++;
  const n = byId > 0 ? byId : Math.floor(Number(p.chapter) || 1);
  return Math.min(CHAPTERS.length, Math.max(1, n));
}
/** The progress to save once chapter n (1-based) is reached; past the last, the poem is done. */
export function progressRecord(n) {
  const done = n > CHAPTERS.length;
  const chapter = Math.min(CHAPTERS.length, Math.max(1, Math.floor(n) || 1));
  return { chapter, id: CHAPTERS[chapter - 1].id, done };
}

/** The end card of each chapter: the lines Homer closes the episode with. */
export const END_CARDS = {
  quarrel: { quote: 'So he sat by his swift ships and raged, Achilles, son of Peleus, and never went to the assembly where men win glory, nor ever to war.', cite: 'Iliad 1.488-492' },
  returns: { quote: 'So Achilles raged everywhere with his spear, like a god, and his invincible hands were spattered with blood.', cite: 'Iliad 20.490-503' },
  thersites: { quote: 'Odysseus has done a thousand fine things, but this is the best thing he has done among the Argives.', cite: 'Iliad 2.272-274' },
  duel: { quote: 'But Aphrodite snatched him up, easily, as a god can, and hid him in thick mist.', cite: 'Iliad 3.380-382' },
  diomedes: { quote: 'Then Ares of the bronze bellowed, as loud as nine thousand men, or ten thousand, cry out in battle when they join in the strife of war.', cite: 'Iliad 5.859-861' },
  farewell: { quote: 'I am sure of it, heart and mind: holy Troy will be destroyed one day, and Priam the great spearman, and all his people with him.', cite: 'Iliad 6.447-449' },
  dolon: { quote: 'They drove the horses to the hollow ships, and Odysseus hung the bloody spoils of Dolon on the stern, for Athena.', cite: 'Iliad 10.570-571' },
  alone: { quote: 'Ajax came near, carrying his shield like a tower, and the Trojans scattered.', cite: 'Iliad 11.485-486' },
  trench: { quote: 'Three times great Achilles shouted across the trench, and three times the Trojans were thrown into confusion.', cite: 'Iliad 18.228-229' },
  river: { quote: 'So the river\'s fair streams were held back, for Hera stopped them, angry as she was.', cite: 'Iliad 21.383-384' },
  hector: { quote: 'His soul flew from his limbs and went down to the house of Hades, wailing its fate, leaving its manhood and youth.', cite: 'Iliad 22.362-363' },
  games: { quote: 'Antilochus took the last prize, smiling, and spoke to the Argives.', cite: 'Iliad 23.785-786' },
  priam: { quote: 'So he spoke, and he took the old king by the wrist of his right hand, so that there should be no fear in his heart.', cite: 'Iliad 24.671-672' },
};

/**
 * Places on the war map, in map units (0–1000 across, 0–620 down: west left, north up): the
 * Troad, from the Hellespont down to Tenedos. Traditional identifications; Homer's Troy is the
 * mound of Hisarlik.
 */
export const PLACES = {
  ships: { x: 446, y: 214, name: 'The ships', greek: 'ΝΗΕΣ' },
  scamander: { x: 470, y: 330, name: 'The ford of Scamander', greek: 'ΣΚΑΜΑΝΔΡΟΣ' },
  plain: { x: 560, y: 300, name: 'The plain', greek: 'ΠΕΔΙΟΝ' },
  thracians: { x: 640, y: 262, name: 'The Thracian camp', greek: 'ΘΡΗΙΚΕΣ' },
  troy: { x: 654, y: 380, name: 'Troy', greek: 'ΙΛΙΟΣ' },
  ida: { x: 900, y: 560, name: 'Mount Ida', greek: 'ΙΔΗ' },
  tenedos: { x: 150, y: 520, name: 'Tenedos', greek: 'ΤΕΝΕΔΟΣ' },
  hellespont: { x: 360, y: 90, name: 'The Hellespont', greek: 'ΕΛΛΗΣΠΟΝΤΟΣ' },
};

/**
 * The legs of the war map: shown before chapter `to` (or the end, to = 'home'). path: the places
 * the marker moves through. lines: what is told on the way. items: gear gained.
 */
export const LEGS = [
  { to: 'quarrel', title: 'The plague', path: ['tenedos', 'ships'], lines: ['menin', 'chryses', 'plague'] },
  { to: 'thersites', title: 'Thetis on Olympus', path: ['ships', 'hellespont', 'ships'], lines: ['thetis', 'dream'] },
  { to: 'duel', title: 'The oaths', path: ['ships', 'scamander', 'plain'], lines: ['parisBoast', 'menelausLion', 'hectorShame', 'parisOffer'] },
  { to: 'diomedes', title: 'The battle joined', path: ['plain', 'scamander', 'plain'], lines: ['armiesMeet', 'godsJoin'] },
  { to: 'farewell', title: 'Inside the walls', path: ['plain', 'troy'], lines: ['glaucus', 'hectorSent', 'andromacheWall'] },
  { to: 'dolon', title: 'Ten thousand fires', path: ['troy', 'plain', 'ships'], lines: ['embassy', 'achillesChoice', 'nestorSpy', 'diomedesPick'] },
  { to: 'alone', title: 'Dawn on the plain', path: ['thracians', 'ships', 'plain'], lines: ['agamemnonAristeia', 'diomedesShot'] },
  { to: 'trench', title: 'The ships burn', path: ['plain', 'ships', 'troy', 'ships'], lines: ['wall', 'patroclusAsks', 'patroclusDies', 'antilochusNews', 'grief'] },
  { to: 'returns', title: 'The shield', path: ['ships', 'plain'], lines: ['shield', 'reconcile', 'arming', 'xanthus'] },
  { to: 'river', title: 'To the ford', path: ['plain', 'scamander'], lines: ['toTheFord'] },
  { to: 'hector', title: 'To the walls', path: ['scamander', 'plain', 'troy'], lines: ['agenor', 'priamBegs', 'hecuba'] },
  { to: 'games', title: 'The pyre', path: ['troy', 'ships'], lines: ['ghost', 'pyre'] },
  { to: 'priam', title: 'The anger of Achilles', path: ['ships', 'troy', 'plain'], lines: ['hectorDragged', 'zeusRansom', 'priamSets'] },
  { to: 'home', title: 'The burial of Hector', path: ['ships', 'plain', 'troy'], lines: ['cassandraSees', 'helenMourns', 'hectorPyre', 'hectorBuried'] },
];

/**
 * Short, after-chapter rewards (player.gear and items), shown on the map. hero: the one hero who
 * carries it on (earnedGear); a reward with none is everyone's.
 */
export const REWARDS = {
  dolon: { hero: 'odysseus', gear: { armor: 0.1 }, name: 'The boar\'s-tusk helmet', desc: 'Meriones\' leather helmet, ranked with white boar\'s tusks (Iliad 10.261-265): −10% damage taken.' },
  alone: { gear: { maxHpBonus: 20 }, name: 'Athena\'s care', desc: 'The spear did not reach your vitals: +20 health.' },
  trench: { hero: 'achilles', gear: { armor: 0.25, swordMul: 1.3 }, name: 'The arms of Hephaestus', desc: 'A divine shield, breastplate, helmet and greaves: −25% damage taken, +30% sword damage.' },
  returns: { hero: 'achilles', gear: { maxHpBonus: 30 }, name: 'The ash spear of Pelion', desc: 'His father\'s spear, which no other Achaean could wield (16.140-144): +30 health.' },
};

/** The REWARDS of the chapters before CHAPTERS[index] that `hero` carries: his own and the shared ones. */
export function earnedGear(index, hero) {
  const out = [];
  for (let i = 0; i < index && i < CHAPTERS.length; i++) {
    const r = REWARDS[CHAPTERS[i].id];
    if (r && (!r.hero || r.hero === hero)) out.push(r);
  }
  return out;
}
