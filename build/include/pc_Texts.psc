Scriptname pc_Texts Hidden
{Mothra's Petplay - tone variants for the story boxes.
 tone: 0 Cruel, 1 Apathetic, 2 Teasing, 3 Wholesome, 4 Adoring (more tones can be
 added - see pc_Owner.ToneCount; a new tone's missing texts fall back to the tone
 pc_Owner.ToneFallback names, and from there to Teasing).
 Teasing is the original text (in pc_DealsQuest.TalkText) and never comes from here.
 Return "" when there's no variant for that tone - the original text is used then.
 New variants go here (one block per event step, one If per tone).}

; Event story boxes (the same mode numbers as pc_DealsQuest.TalkText):
;   8-10 Kennel, 11 Jarl intro, 12-14 Pillory, 15-18 I Need a Drink
String Function EventText(Int mode, Int tone, String who, String title, String his, String him, String girl, String innkeeper) Global
	If mode == 8          ; Kennel - intro
		If tone == 0
			Return who + " doesn't bother looking at you.\n\n\"I have errands. You'd only get in the way, so you're going in the kennel with the other animals. Where you belong.\"\n\nThe leash snaps on hard enough to jerk your head forward.\n\n\"Yes, " + title + ".\"\n\n\"Move.\""
		ElseIf tone == 1
			Return who + " checks a list and sighs.\n\n\"Temple, then errands. You'll wait in the kennel.\"\n\nThe leash clicks on. No discussion.\n\n\"Okay, I understand, " + title + ".\"\n\n\"Mm. Come.\""
		ElseIf tone == 3
			Return who + " crouches down to your level.\n\n\"I've got to stop by the temple and run a few errands, and it's no fun for you trailing after me. How about a couple of hours with the other pets? They're lovely, I promise.\"\n\nThe leash clicks on gently.\n\n\"Okay, I understand, " + title + ".\"\n\n\"That's my good " + girl + ". Come on.\""
		ElseIf tone == 4
			Return who + " sighs dramatically and squishes your cheeks.\n\n\"I have to go to the temple and do SO many boring errands, and I'll miss you every single second. But you'll have friends to play with! The other pets will adore you. Everyone adores you.\"\n\n\"Okay, I understand, " + title + ".\"\n\n\"Ohh, so obedient. Come here, come here - leash on - follow me!\""
		EndIf
	ElseIf mode == 12     ; Pillory - intro
		If tone == 0
			Return "\"Pet.\"\n\nOne word, and you're already at heel. " + who + " is looking at the market, not at you.\n\n\"I'm shopping. You'll be locked up in the square so you can't embarrass me. Anyone who wants to look, can.\"\n\n\"Yes, " + title + ".\"\n\nThe leash goes taut without another word."
		ElseIf tone == 1
			Return who + " glances at the market stalls.\n\n\"Shopping. Maybe the tavern. You'll wait somewhere you can't wander off.\"\n\n\"Yes, " + title + ".\"\n\n\"Good. This way.\""
		ElseIf tone == 3
			Return "\"Pet!\" " + who + " smiles and ruffles your hair.\n\n\"I've got some shopping to do, and I'd rather know you're somewhere safe while I'm busy. You'll be locked up right in the square - lots of people around, nobody will bother you. I won't be long.\"\n\n\"Yes, " + title + ".\"\n\n\"Come on, then.\""
		ElseIf tone == 4
			Return "\"Pet! My darling pet!\" " + who + " practically bounces.\n\n\"Shopping day! And I know exactly where you'll wait - right in the middle of town, so EVERYONE can see how pretty my pet is while I'm gone.\"\n\n\"Yes, " + title + ".\"\n\n\"Eee. Follow me!\""
		EndIf
	ElseIf mode == 9      ; Kennel - goodbye at the gate
		If tone == 0
			Return "Past the gate the air is thick with straw and musk. " + who + " unclips the leash and shoves you forward with a foot.\n\n\"In. Stay with the rest of the animals. Try not to make a mess of yourself - or do. I don't care.\"\n\nThe gate slams. The lock turns. Footsteps, and then nothing but breathing in the dark."
		ElseIf tone == 1
			Return who + " unclips the leash at the gate.\n\n\"Two hours. Behave.\"\n\nThe gate closes behind " + him + ", the lock turns, and the footsteps fade up the stairs without a backward glance.\n\nIt's just you and the beasts now."
		ElseIf tone == 3
			Return "Past the gate it's warm and smells of straw. " + who + " unclips the leash and scratches behind your ear.\n\n\"Be a good " + girl + " and make some friends. I'll be back before you know it.\"\n\nThe gate closes softly. The lock turns. \"Two hours. I promise.\""
		ElseIf tone == 4
			Return who + " hugs you at the gate for far longer than necessary.\n\n\"I'll miss you SO much. Be good, make friends, don't let the wolves boss you around - you're the cutest one here and they all know it.\"\n\nOne last kiss on the top of your head, and the gate closes. You can hear " + him + " sighing all the way up the stairs."
		EndIf
	ElseIf mode == 10     ; Kennel - coming back
		If tone == 0
			Return "The lock grinds open. " + who + " looks at you - filthy, flushed, straw in your hair - with open contempt.\n\n\"Look at you. Rolling around with beasts and enjoying it. You really are just an animal.\"\n\nThe leash clips back on.\n\n\"Up. You stink. We're leaving.\""
		ElseIf tone == 1
			Return "The lock clunks open. " + who + " glances over you.\n\n\"You're a mess.\" A shrug. \"Fine. Let's go.\"\n\nThe leash clicks on."
		ElseIf tone == 3
			Return "The lock clunks open and " + who + " kneels to pick the straw out of your hair.\n\n\"There you are! Did you have a nice time with the other pets? You look like you did.\"\n\nA warm smile.\n\n\"Come on, let's get you cleaned up and fed. I'm proud of you, sweetheart.\""
		ElseIf tone == 4
			Return "The gate flies open and " + who + " scoops you into a hug, straw and all.\n\n\"I'm SO proud of you, darling! Look at you - all messy and happy! Did the beasts love you? Of course they did. Everyone loves you!\"\n\nKisses all over your face.\n\n\"My adorable little beast. Let's go home.\""
		EndIf
	ElseIf mode == 11     ; Jarl - intro
		If tone == 0
			Return who + " yanks the leash and you stop at heel.\n\n\"I'm speaking with the Jarl. You'll be silent. If you embarrass me in front of the court, you'll regret it.\"\n\nEvery gaze in the hall slides over your collar as you are dragged forward."
		ElseIf tone == 1
			Return who + " stops you with a short tug.\n\n\"I need to talk to the Jarl. Be quiet.\"\n\nThat's all. You are led forward, and the whole court watches you go."
		ElseIf tone == 3
			Return who + " squeezes your shoulder before you go in.\n\n\"I need to have a word with the Jarl. Just stay close and stay quiet, and it'll all be fine. You're doing so well.\"\n\nThe court turns to look, but " + who + "'s hand on your leash is steady."
		ElseIf tone == 4
			Return who + " straightens your collar and beams at you.\n\n\"I'm going to talk to the Jarl. Be my perfect, silent little pet - show them how wonderful you are.\"\n\nYou are led forward, and " + who + " looks prouder than anyone in the hall."
		EndIf
	ElseIf mode == 13     ; Pillory - locked in
		If tone == 0
			Return "Wood and iron close around you. " + who + " checks the lock twice, then leans down so only you can hear.\n\n\"Stay. Let them stare. Let them do whatever they like. You're furniture until I come back.\"\n\nAnd " + who + " walks away without looking back."
		ElseIf tone == 1
			Return "The contraption locks around you with a heavy click. " + who + " tests it once.\n\n\"That'll hold. I'll be back later.\"\n\nThen " + who + " is gone, and you're alone on display."
		ElseIf tone == 3
			Return "The lock clicks shut. " + who + " checks you're not pinched anywhere, then tucks a stray hair behind your ear.\n\n\"You're perfectly safe here. Everyone can see you, and I'll be back soon. Be brave for me, okay?\"\n\nA last squeeze of your hand before " + him + " goes."
		ElseIf tone == 4
			Return "The lock clicks shut and " + who + " steps back to admire you, hands clasped.\n\n\"Oh, look at you! The prettiest thing in the whole square. Everybody's going to be SO jealous.\"\n\nA kiss on your forehead.\n\n\"I'll hurry. I'll miss you the entire time.\""
		EndIf
	ElseIf mode == 14     ; Pillory - released
		If tone == 0
			Return "Hours later. " + who + " finally returns, takes " + his + " time, and only then unlocks you.\n\n\"Still here? Good. I hope the whole town got a good look at what you are.\"\n\nYour legs buckle. The leash yanks you upright.\n\n\"Walk.\""
		ElseIf tone == 1
			Return who + " comes back with the shopping and unlocks you.\n\n\"Done. Let's go.\"\n\nYour legs are stiff. The leash goes back on."
		ElseIf tone == 3
			Return who + " hurries back and unlocks you, rubbing feeling back into your wrists.\n\n\"There you go. You did so well. Here - lean on me for a minute.\"\n\nThe leash clicks on gently.\n\n\"Let's get you home.\""
		ElseIf tone == 4
			Return who + " practically runs back across the square.\n\n\"I'm back, I'm back! Did you miss me? I missed you!\" The lock comes open and you're wrapped in a hug.\n\n\"You were so good! Everyone was staring at my beautiful pet. Come on, I bought you a treat.\""
		EndIf
	ElseIf mode == 15     ; I Need a Drink - at the door
		If tone == 0
			Return who + " stops inside the door and doesn't even look at you.\n\n\"" + MomDad(title) + " needs some mead. You'll stay out of my way.\"\n\nYou're shoved to the spot beside the entrance - where every drunk who walks in will see you first."
		ElseIf tone == 1
			Return who + " glances at the bar.\n\n\"" + MomDad(title) + " needs some mead. Behave yourself while I quench my thirst.\"\n\nYou're steered to the spot by the entrance without another word."
		ElseIf tone == 3
			Return who + " ruffles your hair as you come in from the cold.\n\n\"" + MomDad(title) + " needs some mead. Behave yourself while I quench my thirst - I won't be long, and I'll be right over there where I can see you.\"\n\nYou're led gently to the spot beside the entrance."
		ElseIf tone == 4
			Return who + " sweeps you into the warm inn with a happy little squeeze.\n\n\"" + MomDad(title) + " needs some mead! Behave yourself while I quench my thirst, my sweet thing - I'll be watching you the whole time, you're far too pretty not to.\"\n\nYou're settled into the spot beside the entrance with a kiss."
		EndIf
	ElseIf mode == 16     ; I Need a Drink - released
		If tone == 0
			Return ShareLine(who + " comes back reeking of mead and takes " + his + " time unlocking you.\n\n\"Up. My tab won't settle itself, and I'm not paying it.\"", tone, who)
		ElseIf tone == 1
			Return ShareLine(who + " comes back from the bar and lets you out.\n\n\"Right. Tab. Come on.\"", tone, who)
		ElseIf tone == 3
			Return ShareLine(who + " comes back flushed and happy and lets you out.\n\n\"Thank you for waiting so nicely. Now - one small thing about my tab. Come along, sweetheart.\"", tone, who)
		ElseIf tone == 4
			Return ShareLine(who + " skips back from the bar and lets you out with a kiss.\n\n\"You waited SO nicely! You're the best pet in the whole inn! Now come with me - we have a tiny little tab to settle.\"", tone, who)
		EndIf
	ElseIf mode == 17     ; I Need a Drink - the offer
		If tone == 0
			Return who + " drops a hand on the counter.\n\n\"I'm not paying. Take it out of my pet.\"\n\nA shove between your shoulders sends you toward " + innkeeper + ".\n\n\"Use it however you like. That's what it's for.\""
		ElseIf tone == 1
			Return who + " shrugs at " + innkeeper + ".\n\n\"I'm short. The pet will cover it.\"\n\nA hand on your neck pushes you forward."
		ElseIf tone == 3
			Return who + " gives " + innkeeper + " an apologetic smile.\n\n\"I'm a little short tonight. My pet's offered to help - haven't you, love?\"\n\nA gentle nudge forward.\n\n\"Go on. I'll be right here.\""
		ElseIf tone == 4
			Return who + " leans on the counter, beaming.\n\n\"I'm a teensy bit short on coin - BUT, I have the most wonderful pet in Skyrim, and you are going to LOVE my pet.\"\n\nA proud little push forward.\n\n\"Go on, darling. Show them how good you are.\""
		EndIf
	ElseIf mode == 18     ; I Need a Drink - done
		If tone == 0
			Return "When it's over, " + who + " doesn't look up from " + his + " mead.\n\n\"Finished? Good. That's the only thing you're worth tonight.\"\n\nThe leash yanks. \"Home.\""
		ElseIf tone == 1
			Return "When it's over, " + who + " finishes " + his + " drink.\n\n\"Tab's settled. Let's go.\""
		ElseIf tone == 3
			Return "When it's over, " + who + " wraps you in " + his + " cloak.\n\n\"Thank you, sweetheart. You were wonderful. Let's get you home and warm.\""
		ElseIf tone == 4
			Return "When it's over, " + who + " throws " + his + " arms around you.\n\n\"You were PERFECT! My clever, generous pet! Everyone in here is so jealous of me right now.\"\n\nYou are kissed all the way to the door."
		EndIf
	EndIf
	Return ""
EndFunction

; I Need a Drink: a drunk or wasted owner shares a mead (the drinking itself happens in
; pc_DealsQuest.ShareADrink)
String Function ShareLine(String t, Int tone, String who) Global
	Quest q = Game.GetFormFromFile(0x00199B45, "MothrasPetplay.esp") as Quest
	ppc_customEvent07 dr = q.GetAlias(6) as ppc_customEvent07
	If !dr || dr.OwnerTier < 2
		Return t
	EndIf
	If tone == 0
		Return t + "\n\nA tankard is shoved at your mouth. \"Drink. I'm not wasting it.\""
	ElseIf tone == 1
		Return t + "\n\nA half-full tankard is pushed into your hands. \"Finish that.\""
	ElseIf tone == 3
		Return t + "\n\n\"Oh - I saved you one! Just a little one. You've earned it.\""
	ElseIf tone == 4
		Return t + "\n\n\"And I brought you a drink! Cheers, my darling! To the best pet ever!\""
	EndIf
	Return t
EndFunction

; ---------------------------------------------------------------------------
; Walkies (ppc_customEvent06)
; ---------------------------------------------------------------------------
String Function WalkIntro(Int tone, String o, String title, String girl) Global
	If tone == 0
		Return o + " clips the leash on without a word and pulls.\n\n\"Walk. And keep up - if I have to drag you through the market, I will.\""
	ElseIf tone == 1
		Return o + " picks up the leash.\n\n\"Walk. Come on.\"\n\nThe clip snaps onto your collar, and that's the whole explanation you get."
	ElseIf tone == 3
		Return o + " smiles and holds up the leash.\n\n\"It's a beautiful day. Want to come for a walk with me? Of course you do.\"\n\nThe clip goes on gently. \"Stay close, sweetheart.\""
	ElseIf tone == 4
		Return o + " jingles the leash and gasps in delight when you look up.\n\n\"WALKIES! Who wants walkies? You do! Yes you do!\"\n\nYou are clipped on and covered in kisses before you've even stood up."
	EndIf
	Return ""
EndFunction

String Function WalkEnd(Int tone, String o) Global
	If tone == 0
		Return "The leash comes off at last.\n\n\"Adequate. Barely.\" " + o + " doesn't look at you. \"Next time, don't pull.\""
	ElseIf tone == 1
		Return o + " unclips the leash.\n\n\"That's enough walking.\""
	ElseIf tone == 3
		Return o + " unclips the leash and gives you a hug.\n\n\"Thank you for the lovely walk. You were wonderful company.\""
	ElseIf tone == 4
		Return o + " unclips the leash, then immediately hugs you.\n\n\"Best walk EVER. Everyone wanted to meet you. Everyone! I'm the luckiest owner in Skyrim.\""
	EndIf
	Return ""
EndFunction

; ---------------------------------------------------------------------------
; Feeding (pc_DealsQuest)
; ---------------------------------------------------------------------------
String Function CaughtEating(Int tone, String o, String what, Bool again) Global
	If again
		If tone == 0
			Return o + " knocks the " + what + " out of your hand.\n\n\"Again. You thieving little animal.\" Cold, quiet fury. \"Next time we're in town, everyone is going to see exactly what happens to greedy pets.\""
		ElseIf tone == 1
			Return o + " takes the " + what + " away.\n\n\"I told you already.\" A tired sigh. \"You'll be tied up in town next time we're there. Your choice.\""
		ElseIf tone == 3
			Return o + " gently takes the " + what + " from your hand and looks genuinely sad.\n\n\"Sweetheart... we talked about this. I don't like doing it, but rules are rules. Next time we're in town, you'll spend the day tied up.\""
		ElseIf tone == 4
			Return o + " gasps and plucks the " + what + " from your fingers.\n\n\"Again? Oh, my naughty little thing.\" A pout. \"I HATE punishing you. But I have to, or you'll never learn. Next time we're in town... I'm so sorry.\""
		EndIf
		Return ""
	EndIf
	If tone == 0
		Return o + " grabs your wrist before the " + what + " reaches your mouth.\n\n\"Did I say you could eat? Animals eat when they're fed. Do that again and you'll regret it.\""
	ElseIf tone == 1
		Return o + " notices the " + what + ".\n\n\"Not without asking.\" That's all. It's a warning."
	ElseIf tone == 3
		Return o + " catches your hand softly.\n\n\"Ah - wait, love. Ask me first, remember? I'll always feed you. Let's not make a habit of sneaking.\""
	ElseIf tone == 4
		Return "\"Ah-ah! Sneaky, sneaky!\" " + o + " giggles and boops your nose.\n\n\"You know I feed you, silly. Just ask! Don't make me tell you twice.\""
	EndIf
	Return ""
EndFunction

String Function PetBowl(Int tone, String o, String girl, Bool watched) Global
	If tone == 0
		If watched
			Return "You kneel in the dirt and eat from the bowl while strangers watch. " + o + " lets them.\n\n\"See? Trained.\" Someone laughs. " + o + " doesn't stop them."
		EndIf
		Return "On your knees, face in the bowl. " + o + " watches you eat like someone watching a dog.\n\n\"Don't spill. You'll lick it up if you do.\""
	ElseIf tone == 1
		Return "You kneel and eat from the bowl. " + o + " barely glances over.\n\n\"Finish it.\""
	ElseIf tone == 3
		If watched
			Return "You kneel to eat from your bowl, right there in the street. A few people smile, and " + o + " smiles right back.\n\n\"Doesn't my pet eat beautifully?\" A gentle hand strokes your hair the whole time."
		EndIf
		Return o + " sets the bowl down and sits beside you while you eat.\n\n\"There you go. Eat it all up, " + girl + ". You earned it.\""
	ElseIf tone == 4
		If watched
			Return "You kneel to eat from your bowl in the street, and " + o + " can't help showing you off.\n\n\"Look how cute! Look at my pet eating! Isn't that the sweetest thing you've ever seen?\"\n\nPassers-by agree. Your face burns."
		EndIf
		Return o + " watches you eat from the bowl with hearts in their eyes.\n\n\"Who's a good, hungry pet? You are! Ohh, you've got stew on your nose. I'm not wiping it. It's too cute.\""
	EndIf
	Return ""
EndFunction

String Function FeedOffer(Int tone, String o, Int hungerTier) Global
	If tone == 0
		Return "Your stomach growls. " + o + " hears it and smiles thinly.\n\n\"Hungry? Good. Hunger makes animals obedient. Earn your food.\""
	ElseIf tone == 1
		Return o + " notices you staring at food.\n\n\"Hungry. Fine. Do something useful first.\""
	ElseIf tone == 3
		Return o + " hears your stomach rumble and looks concerned.\n\n\"Oh, you're hungry! Let's get you fed - help me with something first, and then there's a warm bowl waiting for you. I promise.\""
	ElseIf tone == 4
		Return "\"Is my poor baby HUNGRY?\" " + o + " looks devastated.\n\n\"Let's fix that right away! Just one teeny little job for me first - and then the biggest bowl of stew you've ever seen.\""
	EndIf
	Return ""
EndFunction

String Function Hangover(Int tone, String o) Global
	If tone == 0
		Return "Your head is splitting. " + o + " opens every shutter in the room.\n\n\"Up. You were pathetic last night. I'm not waiting for you to feel better.\""
	ElseIf tone == 1
		Return o + " glances at you, curled up and miserable.\n\n\"Hungover. Drink some water. We're still leaving.\""
	ElseIf tone == 3
		Return o + " sits beside you with a cup of water and a cold cloth.\n\n\"Poor thing. Too much last night? Drink this, slowly. We'll take it easy today.\""
	ElseIf tone == 4
		Return o + " climbs in next to you and strokes your hair.\n\n\"Oh no, my poor little pet has a sore head! I'll take care of you ALL day. Water, food, cuddles - whatever you need.\""
	EndIf
	Return ""
EndFunction

; ---------------------------------------------------------------------------
; Meeting with the Jarl: your owner's own lines at court (n = pc_JarlLine number)
;   5 "Little whore, can you behave for 4 hours please?"   9 "You owe me, little whore."
; ---------------------------------------------------------------------------
; "Four hours" / "One hour" - the court observation length (Registration page slider)
String Function HoursWord(Int h, Bool cap = False) Global
	String[] w = new String[13]
	w[1] = "one"
	w[2] = "two"
	w[3] = "three"
	w[4] = "four"
	w[5] = "five"
	w[6] = "six"
	w[7] = "seven"
	w[8] = "eight"
	w[9] = "nine"
	w[10] = "ten"
	w[11] = "eleven"
	w[12] = "twelve"
	String s = h as String
	If h >= 1 && h <= 12
		s = w[h]
	EndIf
	If cap && h >= 1 && h <= 12
		w[1] = "One"
		w[2] = "Two"
		w[3] = "Three"
		w[4] = "Four"
		w[5] = "Five"
		w[6] = "Six"
		w[7] = "Seven"
		w[8] = "Eight"
		w[9] = "Nine"
		w[10] = "Ten"
		w[11] = "Eleven"
		w[12] = "Twelve"
		s = w[h]
	EndIf
	If h == 1
		Return s + " hour"
	EndIf
	Return s + " hours"
EndFunction

String Function JarlLine(Int n, Int tone, Int hours = 4) Global
	String hCap = HoursWord(hours, True)
	String hLow = HoursWord(hours, False)
	If n == 5
		If tone == 0
			Return hCap + ". If you shame me in front of this court, little whore, I'll make you wish you'd stayed in the kennel."
		ElseIf tone == 1
			Return hCap + ". Behave."
		ElseIf tone == 3
			Return "It's only " + hLow + ", sweetheart. Be good for them - I know you can."
		ElseIf tone == 4
			Return hCap + ", my darling! Show them how perfect you are. I'll be back the moment it's done!"
		EndIf
	ElseIf n == 9
		If tone == 0
			Return "Three thousand gold. You'll be paying that back for a very long time, little whore."
		ElseIf tone == 1
			Return "That was expensive. You owe me."
		ElseIf tone == 3
			Return "Worth every coin. You did so well."
		ElseIf tone == 4
			Return "Three thousand gold and I'd pay it ten times over. You're officially mine here!"
		EndIf
	EndIf
	Return ""
EndFunction

; "Mommy" for a Mistress, "Daddy" for a Master (Spouse MCM: You call your spouse)
String Function MomDad(String title) Global
	If title == "Master"
		Return "Daddy"
	EndIf
	Return "Mommy"
EndFunction

; ---------------------------------------------------------------------------
; Private Needs - Orgasm: potty breaks (pc_DealsQuest.PeeEvent). Teasing = built-in default.
; ---------------------------------------------------------------------------
String Function PeeCall(Int tone, String o, String girl) Global
	If tone == 0
		Return o + " sees you squirming and doesn't bother hiding the contempt.\n\n\"Then squat. Here. Animals don't get a privy.\" A jerk on your collar. \"Go - and let them watch.\""
	ElseIf tone == 1
		Return o + " glances at you squirming.\n\n\"Need to go? Then go. Here's fine.\""
	ElseIf tone == 3
		Return o + " notices you fidgeting and gives you a kind smile.\n\n\"Need a potty break, sweetheart? It's alright - go on, right here. Good " + girl + ". I'll keep watch.\""
	ElseIf tone == 4
		Return "\"Oh! Does my little pet need to go?\" " + o + " crouches beside you, beaming.\n\n\"Go on, go pee for me - such a good " + girl + "! I'm so proud of you.\""
	EndIf
	Return ""
EndFunction

String Function PeeDone(Int tone, String o, String girl) Global
	If tone == 0
		Return o + ": \"Finished? Disgusting little animal.\""
	ElseIf tone == 1
		Return o + ": \"Done. Come on.\""
	ElseIf tone == 3
		Return o + ": \"Good " + girl + ". All better now?\""
	ElseIf tone == 4
		Return o + ": \"Such a good " + girl + "! Best pet in Skyrim!\""
	EndIf
	Return ""
EndFunction
