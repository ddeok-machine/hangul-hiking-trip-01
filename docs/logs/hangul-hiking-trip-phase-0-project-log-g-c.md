# Hangul Hiking Trip — Phase 0 Project Log G-C

Dec 1, 2026 · @Smeef

The backpack, giving and dropping bugs from Log G-B §7 are fixed in four commits (B1a to B1c-ii, 30 Nov to 1 Dec 2026), and the suite stands at 5804 passed, 0 failed, at `451bcfb`. Next: the test cleanup, then 9g.

*Covers the build sessions of 30 Nov to 1 Dec 2026 · Dev team: 니가 한국어 못해 (NHMH) · Previous log: G-B (23 Nov) · Repo: `ddeok-machine/hangul-hiking-trip-01`*

> **Read this first in every new session.** Read this log, then Log G-B, G-A and Logs F to A for everything it doesn't change, then the documents they point to. **Markers:** ✅ DECIDED · 🟡 SUGGESTED · ❓ OPEN · 🔍 VERIFY · ❌ REJECTED. Later logs win over earlier ones; any rule here may be overridden by the user.

## 1. Workflow rules

The Log G-B §1 rules stand. These were added or confirmed this session.

| # | Rule | Status |
| --- | --- | --- |
| 1 | **Commit messages carry no `Co-Authored-By` line**, whatever a tool reminder says | ✅ user rule |
| 2 | **Claude Code prompts are shown in a code block in chat, never saved as a file** | ✅ user rule |
| 3 | Big work is split into prompts under 5 KiB, each with its own playtest and commit (B1a, B1b, B1c-i, B1c-ii) | ✅ |
| 4 | New sections are run alone first through a scratchpad runner (nothing to revert in `_ready()`), then ONE full run in the background | ✅ |
| 5 | Claude Code must not rewrite or hide a known flake: it reports it, and the cleanup prompt pins it | ✅ |
| 6 | Environment art (rocks, props) is **FRONTEND** work, not ANIMATOR | ✅ |

## 2. Decisions that overturn or change earlier docs

| Earlier item | Was | Now | Status |
| --- | --- | --- | --- |
| G-B §7 bug 1 (backpack) | Selection moved off screen | The list **scrolls to the selected row**. Closing keeps the selection; Restart clears it. Reopening acts on the kept row at once (Log F §4.3's "first press shows the cursor" no longer holds after a close) | ✅ built |
| G-B §7 bug 2, §5 table (give with an A trigger) | "A trigger", key open | **Give = G (shared, remappable) or R2 (any pad, fixed, read-only in Controls).** Range: the nearest animal within `grab_radius` (1.2 m) wanting an item you hold | ✅ built |
| G-B §4 item 4 (E / △ gives items) | E opened word selection over items too | E / △ on an item need only closes selection and shows "Give with G / R2 near the \<animal>". Words still spell with E | ✅ built |
| (new) Ducks | Within 1.2 m | **Shore toss:** within 1.2 m of the water's edge, give reaches a duck on the water at any distance. A swimming duck never came closer than 1.86 m in 200 measured visits. **Not yet playtested with a real duck** | ✅ built · 🔍 |
| (new) Give messages | — | "No animal in reach" when none is in range; **"This animal doesn't want anything you have!"** when one is but nothing it wants is held. The "It needs: \<item>" hint was dropped | ✅ |
| G-B §7 bug 3 (grey boxes) | Box rocks, cylinder stones, trees | **Box rocks removed** (103 slots now empty, 72 stones and trees keep their exact old transforms, pinned by a fixture). The backdrop ridge stays. Real rock art comes in a FRONTEND session | ✅ built |
| G-B §6 (selectable rows) | Elixirs, 수첩, tool rows | **Every row is selectable except DDEOK, trophies and notes.** Place on a new kind does nothing; only dropping uses it | ✅ built |
| (new) Dropping | — | In the backpack, E / △ asks "Drop \<name>? Press E again"; a second press within 4 s drops **one**. The 수첩 cannot be dropped; DDEOK, trophies and 도감 pages are not selectable, so they never drop | ✅ built |
| (new) Ground items | — | Dropped items lie at the traveler's feet (0.25–0.5 m away) and are taken back with Space / ✕; the nearest target wins, a ground item wins a tie. They belong to the scene: **exit, Restart, a death restart and `new_hike()` clear them**. Placement uses no gameplay RNG | ✅ built |
| (new) Tools on the ground | — | A dropped tool keeps its remaining uses and comes back unequipped. Tools can only be dropped in the animal scene (foraging's backpack lists none) | ✅ built |
| (new) DDEOK | — | DDEOK is currency: **one stacked row with a total, not droppable, not selectable.** It is the Inventory item `ddeok` | ✅ |
| Controls | `spell_open` on pad 1 only; label "Spell / give" | `spell_open` on **any pad**; label "Spell / drop" (give has its own row) | ✅ built |
| (new) Held direction | Stick: one step per push | In the backpack list a held key, D-pad or stick **repeats** after 0.35 s, then every 0.10 s (data). Menus and the notebook are unchanged | ✅ built |
| G-B §7 (dead-end item needs) | Open | A need for an item you later used cannot be met. Dropped items can now be picked up, so it hurts less. **Left alone for now** | ❓ |

## 3. Commits and test counts

HEAD is `451bcfb`. Counts are full-suite results. `MIN_CHECKS` is the observed total minus 6.

| Commit | Date | Step | What it added | Result | `MIN_CHECKS` |
| --- | --- | --- | --- | --- | --- |
| `451bcfb` | 1 Dec | B1c-ii | Drop with E / △ twice, ground items, pickup in both scenes, `spell_open` on any pad, new `ground_items.gd` | 5804 passed, 0 failed | 5798 |
| `0ccf0f5` | 1 Dec | B1c-i | Every non-currency row selectable, repeat while held, new give message | 5485 passed, 1 failed (the known flake) | 5480 |
| `00802ec` | 30 Nov | B1b | Give action (G / R2), shore toss for ducks, E on an item need shows the hint | 5301 passed, 0 failed | 5295 |
| `2444b0f` | 30 Nov | B1a | Backpack scroll-follow, selection kept on close, foraging box rocks removed | 5238 passed, 1 failed (the known flake) | 5233 |
| `19441ca` | 23 Nov | Docs | Log G-B | — | — |

The suite grew from 5180 (Log G-B) to 5804 checks.

## 4. What the backpack, giving and dropping do now

1. **Open and move.** Tab / □ opens the backpack in both scenes. Rows are the 수첩, then items in inventory order, then tool rows. Keys, D-pad and stick step with wrap; a held direction repeats (0.35 s, then 0.10 s). The highlighted row always scrolls into view.
2. **Select.** Every row can be highlighted except DDEOK, trophies and notes. Space / ✕ acts only on elixirs (drink question), the 수첩 (opens) and tools (equips).
3. **Heal.** The animal-scene bug is fixed: 쌀화탕 and 공진단 are reachable however many rows sit above them.
4. **Give.** G or R2 gives one item to the nearest animal in reach that wants something you hold (the oldest need first when one animal has several). It finishes the need through the normal completion path, so rewards, gifts and the counter are unchanged. Messages: "No animal in reach"; "This animal doesn't want anything you have!". A downed traveler, the pause menu, the backpack and the spelling view block it.
5. **Drop.** E / △ on a droppable row asks, a second press within 4 s drops one. Any other key, a move, Esc, a mouse click or closing cancels. A tool drops unequipped with its remaining uses; an emptied stack moves the selection to the nearest row.
6. **Pick up.** Space / ✕ takes the nearest thing in reach among plants, decoys, piles, bottles, letter grabs and ground items; revive, a waiting duck's thank-you and the exit note keep priority. The reach ring also marks the ground item Space would take.
7. **Foraging.** No grey box rocks remain. The 72 stones and trees are where they were; the backdrop ridge is unchanged.

Everything above lives in `scenes/foraging/backpack.gd`, `backpack_hud.gd`, `ground_items.gd` (new), `scenes/animals/animals.gd`, `scripts/tool_belt.gd` and `data/mountains/hallasan.json` (drop question, 4 s window, repeat timings, ground-item look, message texts).

## 5. Deviations worth remembering

| Step | Deviation | Why it matters |
| --- | --- | --- |
| B1a | Cause of bug 1 confirmed: nothing scrolled the list to the selected row. The left stick "one step only" seen in a test was the test's fault | The fix is `ensure_control_visible` for 3 frames after each redraw; the API was checked through a search summary, not the documentation page 🔍 |
| B1a | The alpine zone's tree slots were already becoming box rocks, so they are empty too | The 구상나무 scenery is separate and unchanged |
| B1a | Closing the backpack now keeps the selection (it used to forget it) | Seven older test expectations changed, each with a reason in the report |
| B1b | **The silent failure was earlier than `give_item()`**: E / △ only opened word selection with the highlight on the first word; pressing it again closed it silently. Giving worked only after moving down to the item and pressing Space, which nothing said. P2's △ did nothing because `spell_open` was bound to pad 1 | Why a separate give action was the right fix |
| B1b | "Oldest need first" applies only between one animal's own needs: the nearest animal wins. The data gives each kind one item, so the two-need case is built by hand in a test |  |
| B1b | Word selection open does not block give; give closes the selection. The Controls label "Spell / give" became "Spell" |  |
| B1b | Messages use the existing bottom-left note, which stays 1.5 s | May be short for the longer hint |
| B1c-i | Selectability is a list in `backpack.gd` (`UNSELECTABLE_KINDS`: currency, trophy, note), not a data flag |  |
| B1c-i | The list uses its own repeat timer and ignores OS key echo. The most recent direction wins; releasing it stops the repeat. Losing window focus stops it too. The drink question does not repeat on a D-pad or stick |  |
| B1c-i | `press_give()` returns `nothing_wanted` instead of `needs`; the data key `needs_text` became `nothing_wanted_text` |  |
| B1c-ii | **Remap swaps:** because Drop is on any pad, swapping a binding with it moves both players' bindings | Minor |
| B1c-ii | P2's backpack and notebook buttons cannot be remapped (C2). Moving Drop onto one gives that button two jobs; in the list the backpack button wins | Minor |
| B1c-ii | The spelling hint and the slow-time charm have no `name_ko`, so a drop shows the English name | Needs Item Names v0.2 (WRITE) |
| B1c-ii | While the exit note is in reach no ground item is taken, even a closer one. With a tool in hand a ground item in reach is taken before the tool grabs, as bottles already behave |  |
| B1c-ii | The marker is a coloured disc and a name, with no icon. A `GameState.hike_started` signal was added so `new_hike()` can clear items | Placeholder; FRONTEND replaces it |
| B1c-ii | A headless `--import` made `.uid` files for 10 older scripts; Claude Code deleted them (they were untracked). Those 10 scripts still have no `.uid` in the repo | Against G-B §1 rule 9; fix in the cleanup |

## 6. Technical debt, updated

The test cleanup is owed **before 9g**. It will likely be two prompts: A (test infrastructure) and B (chores).

| Item | Detail | Status |
| --- | --- | --- |
| Six static test switches | `tools_enabled`, `hints_enabled`, `predators_enabled`, `timer_enabled`, `exit_enabled`, `gifts_enabled` on `animals.gd`; `_ready()` sets all six off and older sections switch them on and off by hand (about 30 places) | 🟡 cleanup A |
| Suite runtime and memory | Over 10 minutes; 5804 checks in a 19,000-line `tests/test_runner.gd` with about 180 `test_` functions; scenes left alive; Claude Code once killed a run on low memory; two stray Godot processes were found on 30 Nov | 🟡 cleanup A |
| Single-section runs | Claude Code uses a private scratchpad runner (`--only=`) because the repo has none | 🟡 cleanup A |
| **Known flake** | `test_gamepad_scenes`, "(setup) an isolated target and decoy": the map uses a random layout and some seeds (e.g. 3103014238337348926) have no isolated decoy; about 3 in 60 seeds. It failed in B1a and B1c-i. Fix: pin a seed | 🟡 cleanup B |
| Possible second flake | An older decoy gore section failed in one large batch of sections and not in the full run | 🔍 watch |
| `GameState.ddeok` | A second DDEOK counter that nothing shows; only `score_word()` feeds it and nothing calls that. It still travels in the pending bank (always 0). The real DDEOK is the Inventory item `ddeok` | 🟡 remove in cleanup B |
| 10 scripts without `.uid` | `gift_fx`, `gifts`, `controls_menu`, `quit_menu`, `settings_menu`, `main_menu`, `input_prompts`, `pad_debug`, `remap`, `vibration` | 🟡 generate and commit in cleanup B |
| Line endings | LF/CRLF warnings on `project.godot` and `tests/test_runner.gd` | 🟡 `.gitattributes` in cleanup B |
| Shared code in `scenes/foraging/` | The animal scene and menus still use foraging's HUD scripts, and `ground_items.gd` joined them | 🟡 later |
| Remap clashes | Drop on any pad moves both players' bindings when swapped; P2's backpack and notebook buttons are not remappable | 🟡 later |
| Unused data | `animals.ground_color`, `animals.lake.color`, `lake.height` (a test needs it) | later |
| Temporary hand-off | `scene_paths` maps `cutscene_foraging_to_animals` straight to the animal scene | later |

## 7. Open questions

Resolved this session: G-B questions 1 (R2 gives, within reach), 2 (drop exists) and 3 (box rocks only).

1. ❓ Should the placeholder main menu become the project's main scene? (G-B #4, still open)
2. ❓ Bleed-out timer, option B: keep it off? (G-B #5)
3. ❓ 우산 auto-block, so a crow dive needs no tool swap within the 1.2 s telegraph. (G-B #6)
4. ❓ The three people at the stone tower (Exit Note 2 §7): a cameo in the next scene, or a mystery? (G-B #7)
5. ❓ Hint letters with audio of the target word; how to hint unreadable words on later mountains. (G-B #8, #9)
6. ❓ Dead-end item needs: an item need whose item you used up cannot be met. Is a fix wanted? (G-B §7)
7. ❓ Backpack capacity limits and backpack upgrades bought with DDEOK from merchants. Not built; waits for the economy design.
8. ❓ Carried from G-A: who writes the silent ㅇ note; tool scenarios before the scene; the 백록담 boss bonus; the timer range after playtests ⏰.
9. 🔍 Playtests still owed: the shore toss with a real duck; a duck's thank-you winning over a ground item; a real scene exit with items on the ground; dropping a tool during its wind-up; R2's resting value and the greyed Controls slot on a real DualSense; 도감 pages and trophies; the Quit flows; the 수첩 key on a real pad; live fullscreen; rumble.
10. 🔍 Native-speaker review of everything in G-B §10 plus the new item names, "Drop \<name>? Press E again" and "This animal doesn't want anything you have!".

## 8. Next steps

Production docs: none written or superseded this session. Hint Letters v0.1 (60 s trigger) and Item Names v0.1 (to become v0.2) are as in Log G-B §10.

| # | Work | Mode | Status |
| --- | --- | --- | --- |
| 1 | **Test cleanup A:** one helper replaces the six switches; free test scenes after each section; shorter simulations; single-section runs from the command line | DEV | next |
| 2 | **Test cleanup B:** pin the flake's seed; remove `GameState.ddeok`; generate and commit the 10 missing `.uid` files; add `.gitattributes` | DEV | after A |
| 3 | **9g:** the 막걸리 아저씨, a 수레 cart that sells 집게, 우산 and 고무장갑 at ridiculous prices and 막걸리 (dizzy, heals ½ ♥); the 멧돼지 gift knocks his cart over and loot rains | DEV | after 2 |
| 4 | **백록담:** the white deer's boss word, the three at the tower, the boss bonus, the timer range | CHAT → WRITE → DEV | recommended next mission after 9g |
| 5 | **Environment, character and animal art** (rocks first; the marker for dropped items) | FRONTEND | after 백록담 is graybox-complete, so one pass covers the whole mountain; a style-guide session may start earlier |
| 6 | **Start menu:** make the placeholder the main scene (small), then the real menu once the art style exists | DEV, then FRONTEND | later |
| 7 | **Merchant economy:** buying, selling, recipes, backpack upgrades. 9g builds only the seller | CHAT / STRATEGY → DEV | after the economy is designed |
| 8 | Trees as trunk colliders that block travelers only | DEV | later |
| 9 | Owed playtests (§7 #9) | User | any time |
| 10 | Content: Item Names v0.2 (incl. the spelling hint and the slow-time charm), tool scenarios, the silent ㅇ note, native-speaker review | WRITE | pending |
| 11 | Save this log as `docs/logs/hangul-hiking-trip-phase-0-project-log-g-c.md` (export as Markdown) and commit it. Also save Log G-B to the Project, where it is missing | User | now |
| 12 | Clean up duplicate Project docs, after confirmation | User | pending |
