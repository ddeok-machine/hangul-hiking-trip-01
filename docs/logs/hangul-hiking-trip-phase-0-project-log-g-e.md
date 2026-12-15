# Hangul Hiking Trip — Phase 0 Project Log G-E

*15 December 2026 · Covers the sessions of 3–15 Dec 2026: 9g-iii, the eruption scene's planning, and builds D1 to D5*
*Dev team: 니가 한국어 못해 (NHMH)*
*Previous log: Phase 0 Project Log G-D · Next log: G-F*
*Repo: `ddeok-machine/hangul-hiking-trip-01`*

> **Read this first in every new session.** Read this log, then Logs G-D, G-C, G-B and G-A for everything it doesn't change, then the documents they point to.
>
> **Markers:** ✅ DECIDED · 🟡 SUGGESTED · ❓ OPEN · 🔍 VERIFY · ❌ REJECTED
>
> **Rule from the user:** any "rule" written in a log is not absolute and may be overridden by the user. Later logs win over earlier ones.

---

## 0. Summary

- **The Hallasan graybox now plays from foraging, through the animal scene, to the volcano eruption at 백록담**, then holds on black before the (unbuilt) cooking scene.
- **The disaster engine is built (D1–D5)**: a reusable, data-driven speed-spelling scene. English body-part prompts, random syllable timing, a tile tray with 5 decoys, visible body-part loss, three death cutscenes, solo and co-op, revive, a 30 s downed countdown, the white deer, eruption phases and a win sequence with the hotel key.
- **The 막걸리 아저씨 speaks Jeju dialect** (9g-iii), with Korean / English subtitles, and the boar now wants 도토리 or 고구마 from his own stock.
- **Three production docs written:** Item Names v0.2, the Volcano Eruption Scene Roadmap and the Eruption Word Bank v0.1.
- **The suite passes 6589 checks, 0 failed. `MIN_CHECKS` is 6583.**
- **Next:** FRONTEND (the eruption and characters look far too plain), an SFX brainstorm, then the cooking scene.

---

## 1. Workflow rules (changes and reminders)

| # | Rule | Status |
|---|---|---|
| 1 | All rules of Log G-D §1 stand: prompts under 5 KiB in one code block in chat, never run git, no subagents, no screenshots, no docs unless asked, new sections alone with `--only` then one full run in the background (25 min), `MIN_CHECKS` = total − 6 | ✅ |
| 2 | **Never write a `Co-Authored-By` line in a commit message**, whatever a harness reminder says | ✅ user rule |
| 3 | **Stop mentioning native-speaker review.** Native speakers always review NHMH material | ✅ user rule |
| 4 | Prompts now demand a **clean full run with no edits after it except `MIN_CHECKS`**; if anything fails, fix and run the full suite again (after D2 and D4 each edited after their full run) | ✅ |
| 5 | Launch commands must stay on **one line** in PowerShell. A wrapped `-- --coop` launched solo during the D4 playtest | ✅ |
| 6 | Keep questions to the user few and only when they change the build. The user found long lists of open questions exhausting | ✅ user feedback |
| 7 | Writing quality: dialogue must be realistic, not "just a game" | ✅ user feedback |

---

## 2. Decisions that overturn or change earlier docs

| Earlier item | Was | Now | Status |
|---|---|---|---|
| Log G-D §9 #1 (seller voice ❓) | Jeju or a generic trail seller | **Jeju dialect on Hallasan; on each later mountain he speaks that region's dialect.** He compliments people, spreads joy, slides between 반말 and 해요체, and uses merchant 높임 vocabulary in 반말 form (드릴게) | ✅ |
| 9g-ii (he laughs at the wreck) | Laugh and shake | **He swears in Jeju dialect, then despairs, and slumps.** No laughing | ✅ built |
| Log G-D §5.1 #2 (boar wants 막걸리) | 막걸리 | **도토리 or 고구마**, both sold by the 아저씨. The boar eats instead of drinking | ✅ built |
| Settings (C2: volume, fullscreen, vibration) | One page | **Settings has Language, Audio, Video and Controls. Controls has Keyboard and Controller tabs, both remappable** | ✅ · not built |
| Language | — | **Korean voice only for the 아저씨; English subtitles if the language is English, 한글 if Korean** | ✅ · subtitles built for him only |
| Roadmap §3, §5.2 (white deer at the summit lake with a boss word) | White deer boss word | **The boss word is dropped.** 백록담 is the **natural disaster scene**; the **volcano itself is the boss**. The white deer is only the killer when the travelers lose | ✅ |
| Roadmap §3 ("grab the key and flee") | Key at the start | **The key is found on the way out, after the eruption settles** | ✅ built |
| Roadmap §5.3 bonus gambles | 불, 돌, 용암, 화산 | **화산 removed.** 불, 돌, 용암 remain (용암 is a deliberate 3-unknown exception) | ✅ |
| Log G-B (no downed countdown here) | — | **A 30 s downed countdown in the disaster scene's co-op** | ✅ built |
| Eruption roadmap §7 / D4 (partner plays on after a death) | Partner continues | **A fatal mistake kills both:** the white deer eats the dead or downed traveler, then dismembers the live one. Data flag `fatal_kills_partner` (true); false restores the old rule | ✅ built |
| Item Names v0.1 | 마 = "Chinese yam" | **Korean yam**; seller stock added (v0.2) | ✅ |
| Log B §6 rewards (spelling hint, slow-time charm) | Need Korean names | **Not now.** Spelling hints already drop from the sky; the slow-time charm isn't needed yet | ✅ |

---

## 3. Commits and test counts

| Commit | Step | What | Result | `MIN_CHECKS` |
|---|---|---|---|---|
| ❓ | 9g-iii | Seller Korean lines and subtitles, boar eats 도토리 / 고구마, wreck reaction and slump, Item Names v0.2 | 6063 / 0 | 6057 |
| ❓ | D1 | Disaster data and logic: word draw, body state, timing roll, tile tray | 6112 / 0 | 6106 |
| ❓ | D2 | Scene skeleton, tile tray UI, solo loop, placeholder bombs | 6160 / 0 (after a clean re-run) | 6154 |
| ❓ | Timing | Syllable times 3–6 s and 5–8 s | 6160 / 0 | 6154 |
| ❓ | D3a | Hearts and visible body-part loss on a mannequin | 6218 / 0 | 6212 |
| ❓ | D3b | Death cutscenes, downed and dead states, white deer and restart | 6304 / 0 | 6298 |
| ❓ | D4 + D4-ii | Co-op, revive, 30 s downed countdown, fatal mistake kills both | 6474 / 0 | 6468 |
| ❓ | D5 | Hand-off in from the animal scene, eruption phases, win and key, hand-off out, audio buses | 6589 / 0 | **6583** |

Fill the hashes from `git --no-pager log --oneline -12`. Also fill the two 9g hashes still missing from Log G-D §2.

---

## 4. 9g-iii: the 아저씨 speaks

### 4.1 Lines ✅ (in `hallasan.json → seller`, as `{ko, en}` pairs)

| Key | Korean | English |
|---|---|---|
| barks | 혼저 옵서! 막걸리 시원하우다! | Come on over! The makgeolli's nice and cold! |
| | 아이고, 잘도 곱다! 어디서 완? | Oh my, look at you two! Where'd you come from? |
| | 오늘 날 좋수다. 사진 하영 찍읍서! | Lovely day today. Take lots of pictures! |
| | 집게 하나 사 갑서. 손 다치면 안 되주. | Take a pair of tongs with you. Can't have you hurting your hands. |
| | 고무장갑 없이 산에 왔어? 큰일 날 뻔했네! | You came up the mountain without rubber gloves? That was close! |
| | 감저 있수다! 집에서 쪄 온 거우다. | I've got sweet potatoes! Steamed them at home myself. |
| wreck_reaction | 이 귓것 도새기 새끼야! | You pig bastard even the ghosts won't take! |
| | 아이고, 내 수레…! 이거 어떵 허코! | Oh no, my cart…! What am I going to do! |
| wrecked_line | 오늘 장사는 끝났수다. 주운 건 그냥 가져갑서. | I'm done selling for today. Whatever you picked up, just keep it. |

- **감저** stays in his bark (the real Jeju word); the item is still called 고구마 ✅.
- 🔍 **귓것** (a Jeju insult, "someone even ghosts won't take") was found in one source only.

### 4.2 Built ✅

- 도토리 and 고구마: new items (kind `plant`), 5 DDEOK each, two each in stock.
- The boar's trade wants either one (도토리 first if both are held); 막걸리 is refused. An eat beat replaces the drink beat.
- Speech bubbles show Korean with English beneath (`seller.subtitle_lang` "en"), or Korean only ("ko").
- `wreck_reaction` is an object with two lines shown in order (about 9 s together). He slumps forward instead of shaking.

### 4.3 Deviations

1. The foods use the existing `plant` kind 🟡. The cooking design must not assume every plant-kind item is an ingredient.
2. A reworded `_todo` remains under `gifts.trades` (not under `seller`).
3. The speech bubble grew to 340 px wide for the English line.

---

## 5. The volcano eruption scene (design)

Full design: **Volcano Eruption Scene Roadmap** (frozen) and **Eruption Word Bank v0.1**. Decisions made after the roadmap:

| # | Decision | Status |
|---|---|---|
| 1 | **Win:** 7 correct words solo, **5 each** in co-op. Only correct words count | ✅ |
| 2 | Words are drawn at random; a destroyed part's word never comes up again for that traveler | ✅ |
| 3 | **18 body parts**: 머리, 이마, 귀, 코, 눈, 목, 허리, 다리, 배, 이, 입, 손, 발, 팔, 볼, 턱, 혀, 어깨 | ✅ |
| 4 | A body-part miss costs **1 ♥** and destroys that part. **Paired parts lose one side per hit.** Nested: 팔 takes 손, 다리 takes 발, 턱 takes 이 and 혀. 이 comes up once | ✅ |
| 5 | **머리, 목, 배 are instant deaths** with a death cutscene | ✅ |
| 6 | **Gambles 불, 돌, 용암:** right counts 2 words; a miss costs 1 ♥ and blood, no part lost | ✅ |
| 7 | **Tile tray:** the word's letters + **5 look-alike decoys**; a wrong tile can be taken back; only a wrong finished word or a timeout is a miss | ✅ |
| 8 | **Timing:** each syllable rolls its own time; **2-letter syllables 3, 4, 5 or 6 s; 3–4-letter syllables 5, 6, 7 or 8 s**; a word's time is the sum. Difficulty multiplies (Easy ×1.5, So So ×1, Diffifuckingcult ×0.75) | ✅ |
| 9 | Eruption phases change only the look and shake, not the timing | ✅ |
| 10 | **Hearts at zero = downed, revivable**; a fatal word = dead, never revivable | ✅ |
| 11 | **Co-op:** each traveler has their own word, tray and bomb; revive uses the give action (G / R2) while the reviver's own timer keeps running | ✅ |
| 12 | **30 s downed countdown.** At 0, or after a fatal death: the white deer eats that traveler, then dismembers the partner (arms, legs, head last) | ✅ |
| 13 | Co-op win: every traveler who isn't dead has 5, and nobody is downed | ✅ |
| 14 | Placeholder mannequin; both travelers side by side at the rim; no walking | ✅ |

---

## 6. What the disaster engine does now (D1–D5)

All Hallasan content lives in `data/mountains/hallasan.json → disaster`. Code is in `scenes/disaster/`.

| Script | Role |
|---|---|
| `word_draw.gd` | Random draw skipping lost parts; gambles at `gamble_chance` 0.2 (placeholder); never the same word twice in a row; counting |
| `body_state.gd` | Intact parts per traveler, sides, nesting, fatal check |
| `timing.gd` | Per-syllable time roll from the letter count, difficulty multiplier, floor |
| `tray.gd` | Letters + 5 look-alike decoys, shuffled with the passed-in RNG; reuses `scripts/hangul.gd` |
| `disaster.gd`, `lane.gd` | The scene; one lane per traveler (word, time bar, tray, bomb, count, countdown) |
| `body_view.gd` | The mannequin: 25 vanishable pieces + 5 permanent ones, stumps, blood, lean and hop, slump |
| `cutscene.gd` | `char_crack` (머리), `decapitate_roll` (목), `hole_fold` (배) |
| `deer_ending.gd` | Ash, the white deer, eating, the partner dismemberment, the death beat, restart |
| `eruption.gd` | Phases by share of words done: sky, ash, glow, shake |
| `win_sequence.gd`, `key_prop.gd` | Settling, the key glint, "+1 열쇠", fade, pending bank |

**Flow:** the animal scene's cairn exit → `hallasan_eruption` (via `scene_paths`; `begin_scene` applies the bank) → words → win → `hotel_key` added to the backpack (열쇠, not droppable) → fade → pending bank for `cutscene_eruption_to_cooking` → hold on black ("next: … (not built)").

**Input:** P1 A/D, Space, Backspace, pad 0 (✕ place, ○ take back). P2 arrows, Enter, `.` take back, `,` give, pad 1. Mouse clicks either tray. Give / revive: G or R2 (pad 0) for P1; `,` or R2 (pad 1) for P2. In co-op the arrows drive only P2.

**Audio:** a music player on **Music** (stream path empty, silent); the cutscene hiss on **SFX**.

**Dev aids:** `--seed=N`, `--difficulty=easy|so_so|hard` (otherwise `GameState.difficulty`), `--coop` (sets `GameState.two_player`), `--debug-kit` (co-op elixirs when none are held).

---

## 7. Deviations worth remembering

| Step | Deviation | Why it matters |
|---|---|---|
| D1 | Part keys are **English** (`"arm"`, nests `["hand"]`); Korean stays in `ko` | Part names are shared across mountains |
| D1 | Double final consonants count as two letters for timing | No effect on Hallasan |
| D2 | New action `tray_back` (Backspace / ○); ○ is not remappable, because remapping it broke the menus' cancel | |
| D2 | The tray also reads `select_left/right` (arrows, A/D), except in co-op | |
| D2 | Pause-menu look and repeat timings are read from `foraging` data; traveler colours are duplicated in the JSON | Debt (§9) |
| D2 | Difficulty comes from the existing `GameState.difficulty` through a mapping table | |
| D3a | Losing 입 keeps the teeth and tongue (matches "a permanent grin of teeth") | |
| D3a | The waist leans left by default (it has no side) | |
| D3b | The foraging deer had no eating animation; a chewing dip was added | |
| D3b | Foraging's death beat is copied into `deer_ending.gd` | Debt (§9) |
| D3b | A fatal miss also costs 1 ♥; the dead traveler's hearts are shown greyed (D4) | |
| D4 | Revive radius 3.0 m in the co-op data (travelers stand 1.8 m apart); pause allowed during a partner's cutscene | |
| D4 | `hearts_hud.gd` (shared) gained greying and top-centre placement | |
| D4-ii | The countdown keeps running during a revive channel | A late revive can fail |
| D4-ii | The deer approaches from the eaten traveler's outer side | |
| D5 | Items now carry a `droppable` flag; the key's flavor text is `_todo` in `description_en` | WRITE owed |
| D5 | The key's position was moved for the headless test window 🔍 check it is visible at 16:9 | |
| D5 | A timeout test that failed whenever a random fatal word came up was fixed | A flake removed |
| D1–D5 | Several `.uid` files were written by script with random ids, not by Godot's import 🔍 | Commit any the editor rewrites |

---

## 8. Production docs

| Doc | Path | Status |
|---|---|---|
| **Hallasan Item Names v0.2** | `docs/production/hallasan-item-names-v0.2.md` (Project `claude/`) | ✅ new · **supersedes v0.1** |
| **Hallasan Volcano Eruption Scene Roadmap** | `docs/roadmaps/` 🟡 (Project `claude/hallasan-volcano-eruption-roadmap.md`) | ✅ new · frozen |
| **Hallasan Eruption Word Bank v0.1** | `docs/production/hallasan-eruption-word-bank-v0.1.md` (Project `claude/`) | ✅ new |
| Hallasan Item Names v0.1 | — | Superseded by v0.2 |

**Owed:** Item Names v0.3 with the hotel key's flavor line (WRITE).

---

## 9. Technical debt and open items

1. 🟡 **Shared code still lives in `scenes/foraging/`** (pause menu, backpack, hearts HUD, revive, hit effects, ending HUD). The disaster scene now depends on it too, and copies foraging's death beat.
2. 🟡 Traveler colours are duplicated in the JSON; the disaster scene reads some `foraging` data.
3. 🟡 A debug flag that forces a boar near the cart (from Log G-D §8 #2).
4. 🔍 Hand-written `.uid` files (D1–D5).
5. ❓ The `config_file.cpp` parse error at the end of runs (Log G-D §6).
6. ❓ `rules.json` dead data; the foraging ending build note (Log G-C).
7. ❓ Gamble chance (20%) and the eruption phase shares: placeholders, tune in playtest.
8. ❓ Does a lost body part carry into the cooking scene, or reset? Does losing a part change play beyond the look?
9. ❓ Rewards for winning the eruption (DDEOK, items), beyond the key.
10. ❓ The hotel key's flavor line (Item Names v0.3).
11. ❓ The music track for the eruption (the stream path is empty).
12. 🔍 **Playtests:** the user confirmed co-op works well. Report any D2, D3, D5 and 9g-iii playtest findings in the next session; mark unreported items "assume pass, fix later if found" (Log G-B §1 rule 10).

---

## 10. Next steps

| Order | Area | Remaining | Mode |
|---|---|---|---|
| 1 | **FRONTEND session** | The eruption lacks the detail it needs. Also: the mannequin and travelers, the 아저씨 and his cart, rocks, the dropped-item marker, the white deer | FRONTEND |
| 2 | **SFX** | Brainstorm a list and a plan for making them (none exist yet) | CHAT → MUSICIAN |
| 3 | **Camp cooking scene** | The last Hallasan scene: roadmap §5.4, the dish, the illegal camp, Nestor's excuse | CHAT → WRITE → DEV |
| 4 | **Settings** | Language, Audio, Video, Controls (Keyboard / Controller tabs, remappable) | DEV |
| 5 | **Start menu** | The placeholder as the main scene, then a real menu after the art style exists | DEV → FRONTEND |
| 6 | **Merchant economy** | Buying, selling, prices, backpack capacity | CHAT / STRATEGY → DEV |
| 7 | **Music** | The eruption track (Natural Disaster in the music roadmap) | MUSICIAN |

**Also pending:**
1. Commit this log as `docs/logs/hangul-hiking-trip-phase-0-project-log-g-e.md`.
2. Commit the eruption roadmap and the Eruption Word Bank v0.1 to the repo if not done yet.
3. Fill the commit hashes in §3.
