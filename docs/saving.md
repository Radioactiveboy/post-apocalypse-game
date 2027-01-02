# Saving and loading

`scripts/save/` holds all of it:

| File | What it does |
| --- | --- |
| `save_game.gd` | Reads and writes slots, gathers the run, clears it for a new one |
| `save_restorer.gd` | Puts the world back after a load, behind a black screen |
| `auto_save.gd` | Autosaves at milestones, keeps your place on quitting, and counts time played |
| `save_panel.gd` | The Save Game and Load Game window |

A save is `user://saves/<slot>.sav`: a summary for the menus, then the run.
Loading restarts `main.tscn`: `World` calls `SaveGame.begin_run()` before it
builds anything, the player is restored next, and once the level is up
`SaveRestorer` hands each saved thing its state back.

## When it saves by itself

- **Autosave** (`SaveGame.AUTO_SLOT`): milestones only. A quest moving on or
  getting to another of `AutoSave.PLACES` does it; for anything else worth
  coming back to after dying, call `AutoSave.request(get_tree())`. Not for
  small steps: each one writes over the last milestone. It waits till nobody's
  after you and your feet are on the floor. Loading a save, falling off a floor
  and starting again after dying aren't milestones.
- **Where you left off** (`SaveGame.LEFT_SLOT`): on quitting, and every five
  minutes in case of a crash or a closed browser tab.
- **Dying** goes back to `SaveGame.last_slot`, the last autosave or save of the
  player's own, or the one they loaded; never to where they left off, unless
  that's all there is.
- A new run's first save to either moves the last run's to a `_previous` slot.

## Making something new get saved

- **A dialogue flag** (`DialogueState`) or a **quest stage** is saved already.
- **A thing in the world that changes** (a door forced, a machine emptied):
  add it to `SaveGame.GROUP` in `_ready()` and give it `save_key()` (the same
  every run; `SaveGame.place_key()` suits anything that stays put),
  `save_state()` (`{}` for nothing changed) and `load_state(state)`.
  `load_state()` runs on a freshly built level and should be quiet: no sounds,
  messages or rewards. `Stash` and `Thug` are examples.
- **A `static var`**: add it to `_capture_statics()` and `_apply_statics()` in
  `save_game.gd`. The second also clears it for a new run.
- **Clothes the tailor's worked on** are items made up as they're needed
  (`Tailoring.make()`), so their ids aren't in `Items.DEFS` when the game
  starts. `SaveGame` saves the list of them and makes them again before
  anything that holds items is loaded.
- **Something about the survivor**: `save_state()` and `load_state()` in `player.gd`.
- **Wounds**: the survivor's and those on bodies left lying are saved, through
  `Wounds.save_of()` and `load_onto()`. Blood on the floor isn't.
- **How a body lies**: `Reactions.save_state()` and `load_state()`, in with the
  rest of whoever it is. Older saves without it use the old death pose.
- **A back door or an office door** (`BoothDoor` and its kind, such as
  `LiftOfficeDoor`) is kept in `Apartments.state` with the flats' doors.
- **Being let into a flat** is `invited` in that flat's `Apartments.state`, with
  whether whoever lives there is angry or dead.
- **A new interior** opened with `AreaLoader.travel()` works as it is: loading
  goes back in through its door. Nodes in an interior aren't saved themselves
  (it's rebuilt on each visit), so keep what lasts in static state. `FloorTwo`
  (like `FloorThree` and `FloorFour`) does it for all its boxes and guards at once, from their own `save_state()`,
  and `Sabos`, the shop up there, keeps its own in the same place. Gates
  (`KingsGate`) are in there too, under their `state_key`. On Floor 4 what's
  switched on, opened or already happened is in `DialogueState` flags that
  start `four_`; `NightWatch` puts the floor right from them, and keeps where
  the dead fell in `FloorFour.state`, as `PlantGas` does what's left in the
  respirator's filter.
- **Lift 1** (`PassengerLift`) saves which floor it's at. Everything else about
  it, and about *Hold the doors*, is in `DialogueState` flags: `lift_running`,
  `lift_power_heating`, `_lab` or `_floor_six` (where the power came from, and
  `heating_mended` for when it's put right), `lift_queue`, `kings_lift_paid`
  and `lift_cut_three` (each floor letting it stop), `motor_*`, `tech_found`,
  `pell_told`, `drax_visit` and `drax_gone`, and `three_war_over`, which Floor
  3 stands down from when it's built (`WarCrew`). Where Drax's people have got
  to on their walk in isn't kept: load, and they're at the lifts (`DraxVisit`).
- **Floor 1's service ways** (`TunnelLife`) keep everything in `DialogueState`
  flags that start `tun_`: what's been found and done in the four quests, who's
  out or gone, `tun_steam_shut`, `tun_panel_off`, and where the market's been
  sent (`tun_market_false`). Where everybody is follows from the hour
  (`TunnelFolk`), so it isn't saved, nor is a raid on the market half way
  through. Wen on his way out with you isn't either: load, and he's back behind
  the shrine.
- **A quest's waypoint** should be worked out again on `QuestLog.restored`.
- **Evidence** is the flag each piece goes with (`Evidence.DEFS`), and
  `evidence:` and its id once it's in the journal. A save from before that gets
  its pieces written up quietly when it's loaded.
- **The current quest**, if the player picked one, and the steps each quest has
  been through are in `QuestLog.save_choice()`. Without that (an older save) it's
  the last in `QuestLog`'s order, and every step up to now counts as done.

Men-ya's wall of masks is worked out from how many times you've been
(`MaskWall`), and which mask a shopkeeper was robbed by is in
`DialogueState.words` (`Disguise`), so both come back with the flags.

Not saved: where townsfolk are (nor the crowd in the lift hall, nor how far
up the cargo lift is, nor who was in Lift 1 with you), who else is asleep in the pods, the curfew
thugs (there are fresh ones each night), a raid on the sleep pods that's half
way through (that it's happened, and what Dozer owes you, are), a guard on his
way to or from his shift (who's on follows from the hour and who's alive; only
a post left empty by a killing is saved, by `GuardRota`), half-finished
recycler visits, and an atrium event that's half way through (Kin of yours that
it's holding is given back, see `AtriumEvent.owed()`). A body that's fallen
down the shaft is.
`GameMusic._next_start` is a `static var` on purpose left out of saves and
not reset for a new run: it only keeps the music rotating across loads.

Read saved values with a default (`state.get("thing", 0)`) so old saves keep
loading. For a change that can't be handled that way, raise `SaveGame.VERSION`
and convert in `_upgrade()`.

## Checking it

    godot --headless --path . --script res://tools/save/check_autosave.gd --fixed-fps 20

checks when the game saves by itself and what dying goes back to. CI runs it.

    godot --headless --path . --script res://tools/save/round_trip.gd [-- part=world or part=items]

plays a run forward in code, saves, starts a new run, loads and compares (CI runs
its two parts side by side, as it's slow). Then it
carries every item in `Items.DEFS` and a purse of Kin through a save, a slot
to each packful, and loads the slots one after another. CI runs it too.
