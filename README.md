<img width="1312" height="736" alt="ServitudeNetImg" src="https://github.com/user-attachments/assets/39b74e92-fe55-4e06-99d6-fc3bbe91d0ec" />

**ServitudeNet — an AI owner for Mothra's Petplay, on SkyrimNet.**  
*A bridge between submissive-roleplay mods and SkyrimNet: the owner NPC decides, the mod makes it happen.*

**Contents:**\
[What this mod is](#what-this-mod-is)\
[Purposes of this mod](#purposes-of-this-mod)\
[Requirements](#requirements)\
[Important](#important)\
[How it works](#how-it-works)\
[Tutorial](#tutorial)\
[Getting started](#getting-started)\
[Settings](#settings)\
[What is taken from Mothra's Petplay](#what-is-taken-from-mothras-petplay)\
[Known bugs](#known-bugs)\
[Plans](#plans-for-the-next-patch)\
[AI transparency](#ai-transparency)\
[Credits](#credits)

---

## What this mod is

ServitudeNet is an aggregator, or a bridge: it takes the events and mechanics of submissive-roleplay mods (for now just Mothra's
Petplay; Submissive Lola is planned for later) and hands them to one owner NPC, played by SkyrimNet. It does not contain content from other mods (but may patch them). It just points SkyrimNet at the necessary events.

The events are sorted into groups the owner thinks in: **Rules**, **Scenes**, **Errands** and **Tricks**. In game the
owner chooses from them, and you get flexible control over which events exist for the owner at all. Also there's a small script that creates quiet events for SkyrimNet when a character is locked into a bondage contraption.

In short: your chosen owner now decides what happens and when — not on random triggers, but according to the roleplay.

## Purposes of this mod

- **Integrate submissive mods with SkyrimNet.** If the owner is bored, you may expect an event; angered — a punishment; and so on. The events are now triggered when the owner wants them.
- **Make submissive mods work together**, instead of headbutting each other.
- **Provide a single interface** for the settings of those mods.
- **Give you, the player, agency** over how big or small you want the prompts to be.

## Requirements

|  |  |
| --- | --- |
| __Required__ | SKSE · powerofthree's Papyrus Extender · SkyrimNet 0.25.0 or newer · Mothra's Petplay **5.16.2** — the only version this works with so far (<https://www.loverslab.com/files/file/52820-mothras-pets-and-owners-follower-survival-devious-enhancement/> — the old Petplay and its description are still there). Not the 7.x.x: that is a full rebuild under another name, *Mothra's Pets and Owners*! You also need everything Mothra's Petplay 5.16.2 needs (SexLab, SLO Aroused NG, Devious Devices / DD NG, ZaZ, PapyrusUtil, SkyUI and so on) |
| __For the settings panel__ | Magelight UI 1.3.0 or newer. Very much recommended! Without it the mod runs on its defaults and can only be switched on and off in the MCM |
| __Optional__ | Devious Devices: Contraptions — the scene *A night on display* · More Nasty Critters — the errand *Breeding* · Milk Mod Economy — the rule *Lactacid*. Without the mod an event needs, the event is simply not shown, and that is normal |

## Important

- **This is a beta.**
- Tested on one game version only: Skyrim AE 1.6.1170.
- Not tested together with these optional Mothra's Petplay mods: Public Whore, Inari's Ears, Private Needs, Milk Mod
  Economy.
- For now this is consensual petplay, as far as the roleplay goes.
- **ServitudeNet takes over the settings of Mothra's Petplay.** While the AI owner is on, do not change anything in
  Mothra's Petplay's own MCM — the mod may then behave not as intended. If you did, or something looks off, press
  **Fix other MP settings** (the panel: Mothra's Petplay → Settings, at the bottom of the page; also in MCM → ServitudeNet). The settings you are meant to touch are on the panel.

## How it works

__Short version.__ The owner is told what is going on — a rule is broken, an errand is done, the pet asks for
attention — and from time to time the owner gets a nudge (an "urge") to do something new. Everything the owner decides
happens through the owner's actions. The owner can also pick an event with no nudge at all.

The lists in the owner's prompt are a sample. Usually more events are available to the owner than are written there,
but most likely the owner will reach for exactly what is written.

__The prompts__ (by the number their files start with): **345** and **350** — the owner's roleplay prompts (how the owner
keeps the pet, and the live picture: bond, rules on the pet, the lists); **355** — the prompt for
guards; **665** — the technical one (what the actions are for).

Worth knowing: AI is often afraid to initiate anything. I tried to solve it with the owner nudge, but
understand that you should also try different models for the roleplay. I've tested this with `deepseek/deepseek-v4.1-flash` for dialogue and `google/gemma-4-31b-it` for Action evaluation and it works better than expected.

### The owner's actions

| Action | What it does |
| --- | --- |
| __ServitudeNetRule__ | Sets a standing rule for a stretch of time, usually twelve hours: a gag, a hood, shackles, a rule of dress or of food; a few set an ongoing task. The mod locks the device or starts the task; the owner's words say what it is |
| __ServitudeNetCompleteRule__ | Closes a rule that has run out: the devices come off, the pet gets a small reward, the bond grows |
| __ServitudeNetEndRule__ | Ends a running rule by the owner's own decision: the devices come off, nothing is held against the pet |
| __ServitudeNetScene__ | Starts a scene from the owner's scene list. It begins in the place and at the time its description names; until then the owner says where you two are going. One scene at a time |
| __ServitudeNetErrand__ | Sends the pet on an errand. It runs its course without the owner, and the pet comes back to report. One errand at a time |
| __ServitudeNetTrick__ | Has the pet do a trick right now |
| __ServitudeNetPunishPet__ | Carries out a punishment: the bond drops by the amount the owner chooses |
| __ServitudeNetAdjustBond__ | A quiet small judgment: the bond shifts a little and the reason is remembered. At most once every few hours |

Only the owner can use them, never in combat.

### What Mothra's Petplay stops doing

While the AI owner is on, Mothra's Petplay's random rule offers, random events and automatic punishments are silent.
Its ready-made story lines are not shown either: what they had to say reaches the owner instead, and the owner puts it in
their own words.

Mothra's Petplay still does on its own: choosing the owner through its own dialogue, the arrest and jail flow, the
dialogue lines inside its scenes, and a few topics the pet starts (begging for food or clothes, for example).

## Tutorial

### Events

An event is anything the owner can do with the pet through the mod. I handpicked the events from Mothra's Petplay and organized them in four kinds:

| Kind | What it is | Examples | Action |
| --- | --- | --- | --- |
| __Rule__ | A standing order for a stretch of time | *Gag*, *Naked* | ServitudeNetRule |
| __Scene__ | An occasion that takes time: hours on display, a day in the city, a visit to the court | *Time in the Kennel*, *Meeting with the Jarl* | ServitudeNetScene |
| __Errand__ | A small job the pet goes off to do alone and reports back from | *Delivery*, *Fetch*, *Breeding* | ServitudeNetErrand |
| __Trick__ | A one-off act, over at once | *Solo show* | ServitudeNetTrick |

### Scope

Every event of the owner is in one of three states. On the panel the colour shows it.

- __In the owner's lists__ (green): the event is in the owner's prompt.
- __Not drawn this time__ (yellow): available, but the sample left it out this time. The owner can still use it.
- __Blocked__ (red): not in the prompt. If the owner calls it anyway, the answer is a refusal that says why — whether
  it may come later or is out of the question here.

An event is blocked when it mechanically cannot start here and now (a scene in the wrong place or at the wrong hour),
when it makes no sense where you are (an errand in the wild), while another scene or errand is running, in a dungeon,
during a cooldown, or when the limit of rules is reached. Most blocks lift by themselves; the card of the event says
which kind you are looking at. The events for the owner lists are redrawn automatically (for example after the successful completion of the previous event or at the location change).

The __View__ sub-tab of Core shows the same lists the prompt gets, with the counts. You tune them with:

- __The owner sees at most__ — how many events go into the owner's lists in total.
- __Show owner at least 1 event from each group if able__.
- __Don't repeat past__ — how many recent events the lists avoid.
- __Enabled__ and __Cooldown__ on the card of each event.
- __Redraw what the owner sees__ — to redraw the events for the owner's prompt.

### What the owner is told

From the game:

- __A failed task.__ A rule with a count or a deadline that the pet does not keep is closed at once; the owner is told and decides whether to punish.
- __A rule is being broken.__ The first time it calls for a remark; if it goes on or happens again, for a reprimand and a
  punishment. The rule itself stays in force until it runs out.
- __A rule has run out.__ The devices stay on until the owner frees the pet.
- __An errand is done__ and the pet is back.
- __The pet asks__ for time together, for an errand or for a task.
- __The court:__ whether the pet is registered in the hold yet, when a pledge to the Jarl is due, and how the visit went.
- __Bondage furniture.__ When a character is locked into a Devious Devices NG contraption, or you into a ZaZ device, a
  quiet event says so — and says when they get out.

Guards get the pet laws of the hold you are in (Mothra's Petplay mechanic).

### Failed scenes

Some scenes of Mothra's Petplay may be incompatible with mods that change locations: *A stop at an inn* and
*A stop at an inn with company*, for example, will most likely fail in a non-vanilla tavern. This is accounted for.
If a scene dies at start, it is switched off for that place for good. I would recommend turning the failed event off
altogether (especially these two if you modified taverns). But there's a way to re-enable it if you really need it — open
its card and press __Try again here__, or press __Re-enable all failed scenes__ on the Blocks sub-tab of Core.
The mod's own scene *A night on display* is meant as the replacement for these two.

### Own content

The mod has a small core of its own, with one scene so far: __A night on display__. The owner has their own contraption
set up in an inn's common room and leaves the pet locked on it until morning. It needs Devious Devices: Contraptions;
without it the scene is not offered.

## Getting started

1. __Install.__ Install the archive with a mod manager, as any other mod. It must win the conflict with Mothra's Petplay.
2. Choose your owner through Mothra's Petplay's own dialogue. (Later there will be a way without this step.)
3. Check ServitudeNet MCM and choose a hotkey for the Magelight UI.
4. Press the hotkey — or open Magelight UI's mod list and pick ServitudeNet — and switch __Owner decided by AI__ on.
   The same switch is in the MCM.
5. Look through __Events__ and switch off the events that are not to your taste. Also configure other settings.
6. Play.

## Settings

The panel is where the settings live. It opens on __Pause/Break__ by default; change the key in MCM → ServitudeNet →
__Events panel key__. The game is paused while the panel is open. Numbers are
typed on the keyboard. The panel has three tabs: __Core__, __ServitudeNet Events__ and __Mothra's Petplay__.

### Core

The tab has four sub-tabs: __Core__, __View__, __Blocks__ and __Devices__.

__Core__

|  |  |
| --- | --- |
| __Owner decided by AI__ | The main switch. Off — Mothra's Petplay works as without ServitudeNet, with its own settings back |
| __Suspend the mod__ | On hold while on: nothing starts, the owner is told nothing. What already runs (a scene, an errand) plays out. Mothra's Petplay's laws are all allowed meanwhile and come back with the switch off. SkyrimNet's own switches for the actions are not touched |
| __Bond__ | The owner's bond as Mothra's Petplay counts it, beside the owner's name |
| __Choose owner…__ / __Change owner…__ | Lists the people nearby who can be the owner, the nearest first; pick one |
| __End servitude…__ | Ends the relationship with the current owner |
| __Owner initiative: an urge every__ | How often the owner feels like doing something new with the pet, in game hours. 0 to disable |
| __Active rules__ | The rules standing on the pet, with their status |

__View__

|  |  |
| --- | --- |
| __The owner sees at most__ | How many events go into the owner's lists in total (1–20) |
| __Show owner at least 1 event from each group if able__ | One event of each group is guaranteed a place in the lists |
| __Redraw what the owner sees__ | Draws the lists anew |

__Blocks__

|  |  |
| --- | --- |
| __Block all events in dungeons__ | Nothing begins between the owner and the pet in a dungeon |
| __Town events need a town or a home__ | Town events are blocked when you are neither in a town nor in a home |
| __Disable heavy bondage outside towns__ | Heavy bondage (an armbinder, a yoke, a straitjacket and the like) is not set outside a city, a town or a home |
| __Don't repeat past__ | How many recent events the lists avoid. 0 to disable |
| __Maximum rules__ | The mod's own limit of rules at once. 0 = no rules |
| __Global cooldown__ | After any of the owner's events nothing new begins for this many game hours (a scene counts from its end). 0 to disable |
| __Re-enable all failed scenes__ | Switches on every scene that failed at start somewhere |

__Devices__

|  |  |
| --- | --- |
| __Collar__ | The collar the owner puts on you: one of the Devious Devices collars, or __No collar__. The sub-tab is there only while there is a collar to choose |

### Mothra's Petplay

- __Events__ — the events of Mothra's Petplay as tiles, by kind: Rules, Scenes, Errands, Tricks. A tile shows the state
  by colour. The card of an event has its description, where it starts, its status, __Enabled__, __Cooldown__ (days;
  0 to disable), __Try again here__ for a scene that failed in this place, and __Trigger now__ (debug: asks the owner
  to start this event here and now).
- __Settings__ — the category __ServitudeNet__ first (narration, the laws and registration switch, the switch of the court
  visit), then the settings of Mothra's Petplay that shape how its events play out. Those edit the same values as its own
  MCM: Waiting, Time in the pillory, Reward after an event, Walkies, Registration, Rules, Errands, Laws. Under all the
  categories stands __Fix other MP settings__.

### ServitudeNet Events

The core's own scene, __A night on display__, under Scenes.

### MCM

One page, ServitudeNet → AI Owner: Owner decided by AI · SkyrimNet version · Mothra's Petplay installed · Bridge
script · Fix other MP settings · Nudge the owner now (debug) · Events panel key.

## What is taken from Mothra's Petplay

- The __laws__ mechanic — with a separate prompt for guards.
- __Most of the deals__ — they became rules.
- __Most of the scenes.__ The visit to the Jarl's court is one of them: *Meeting with the Jarl*.
- Where it was possible, those scenes go through __SkyrimNet's free dialogue__: the mod speaks with the owner's voice,
  not with ready-made lines.
- __Free narration__ when the pet eats from the pet bowl.
- The __pet quests__ became errands; a few one-off acts became tricks.

## Known bugs

- *Time in the pillory*: Adjusted timescale does not work — this is due to Mothra's Petplay 5.16.2 technicalities.

## Plans for the next patch

- Choosing the owner in this mod.
- A bond mechanic of the mod's own, with its own settings.
- A way to switch off the laws mechanic and the registration.
- The collar, configured by this mod.
- Mothra's Petplay stops being a hard requirement.

## Plans for later patches

- Development of the punishment and reward mechanics.
- Integration with Submissive Lola.
- Integration with the add-ons of Submissive Lola.
- Possibly integration with Binding.
- Events and mechanics of the mod's own.
- Support of Mothra's Petplay 7+ is postponed for now since it is in active development.

## AI transparency

All of the code was written by GLM. I made the design decisions on the mechanics and the settings.

## Credits

- __SkyrimNet__ — this mod is built on it.
- __Mothra's Petplay and its author__ — the mod bridged here; most of its content is used as is.
- __GLM__ — wrote the code.
