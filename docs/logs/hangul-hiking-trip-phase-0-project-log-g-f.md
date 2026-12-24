# Hangul Hiking Trip — Phase 0 Project Log G-F

*24 December 2026 · Covers the sessions of 16–24 Dec 2026: fix F1, the camp cooking scene's design, the Camp Cooking Scene Roadmap, Camp Notes v0.1 and Camp Voice Lines v0.1*
*Dev team: 니가 한국어 못해 (NHMH)*
*Previous log: Phase 0 Project Log G-E · Next log: G-G*
*Repo: `ddeok-machine/hangul-hiking-trip-01`*

> **Read this first in every new session.** Read this log, then Logs G-E, G-D, G-C, G-B and G-A for everything it doesn't change, then the documents they point to.
>
> **Markers:** ✅ DECIDED · 🟡 SUGGESTED · ❓ OPEN · 🔍 VERIFY · ❌ REJECTED
>
> **Rule from the user:** any "rule" written in a log is not absolute and may be overridden by the user. Later logs win over earlier ones.

---

## 0. Summary

- **Fix F1 is built and playtested:** animal item needs (오소리 → 머루, 오리 → 미나리) can now be **spelled**; giving is an optional shortcut. The animal scene can be finished again.
- **The suite passes 6634 checks, 0 failed. `MIN_CHECKS` is 6628.**
- **The camp cooking scene is fully designed** and written up as the **Hallasan Camp Cooking Scene Roadmap** (frozen), with a build plan K0–K7.
- **Two production docs written:** **Hallasan Camp Notes v0.1** (seven notes) and **Hallasan Camp Voice Lines v0.1** (the drunk 아줌마, 15 lines, with a recording sheet).
- **Next:** commit the docs, then DEV K0 (carry-over body state), or the remaining WRITE items (Nestor's excuse, the PA line, Item Names v0.3).

---

## 1. Workflow rules (changes and reminders)

| # | Rule | Status |
|---|---|---|
| 1 | All rules of Log G-E §1 stand (prompts under 5 KiB in one code block, no git, no subagents, no screenshots, `--only` then one clean full run, `MIN_CHECKS` = total − 6, no `Co-Authored-By`, no mention of native-speaker review) | ✅ |
| 2 | **One thing at a time in brainstorming.** Don't put several topics in one reply; settle one, then move to the next | ✅ user feedback |
| 3 | **Everything the user must paste goes inside the code box**, including ids, writers, metadata and doc headers. Nothing to paste may sit outside it | ✅ user feedback |
| 4 | **Build from what the game already has.** Research is welcome, but designs must start from the items, characters and systems that exist (the recipe bank first went "out to left field") | ✅ user feedback |
| 5 | The user often types from a phone; replies should be short and easy to answer | ✅ |
| 6 | WRITE batches: **at most 3 notes at a time**, with where to save them | ✅ user rule |

---

## 2. Decisions that overturn or change earlier docs

| Earlier item | Was | Now | Status |
|---|---|---|---|
| Log G-C §2 (E / △ on an item need shows "Give with…") and the 9b item-need path | An item need could be met only by giving | **Every need can be spelled; giving is an optional shortcut** (F1) | ✅ built |
| Log G-E §10 order (FRONTEND, SFX, then cooking) | FRONTEND first | **Cooking scene design first**; FRONTEND and SFX later | ✅ |
| Game Roadmap §5.4 dish (🟡 고사리육개장) | One traditional dish | **Eight makeshift recipes from what the travelers carry** (+ one in additions) | ✅ |
| Game Roadmap §5.4, §6 (cooking earns points) | Points | **Dishes are items**: eaten to heal, or kept to **sell for DDEOK** at the Jirisan merchant | ✅ |
| Game Roadmap §5.4 gore (food poisoning, stove explosion) | Cooking gore | **No cooking gore.** Carried-over wounds bleed; the only new gore is the helicopter's | ✅ |
| Log G-E §9 #8, Eruption Roadmap §6 (do lost parts carry?) | ❓ | **Yes.** Lost parts and a dead co-op traveler carry into the camp; the camp heals them | ✅ |
| Every earlier scene's top-down camera | Top-down only | The camp opens top-down, then **drops to sitting level with lots of sky** when the fire is lit | ✅ |
| Exit Note v0.1 §3 (notes mostly English) vs camp direction A (recipes Korean only) | Conflict | **Notes stay mostly English; ingredients, dishes and body parts are Korean only and never translated** | ✅ |

---

## 3. Commits and test counts

| Commit | Step | What | Result | `MIN_CHECKS` |
|---|---|---|---|---|
| ❓ | Docs | Log G-E | — | — |
| ❓ | F1 | Item needs can be spelled; item needs count for letter weighting, the spell prompt and hint letters; placeholder hint scraps for 머루 and 미나리 | 6634 / 0 | **6628** |
| ❓ | Docs | Hallasan Camp Cooking Scene Roadmap | — | — |
| ❓ | Docs | Hallasan Camp Notes v0.1 | — | — |
| — | Docs | Hallasan Camp Voice Lines v0.1 (not yet committed) | — | — |

Fill the hashes from `git --no-pager log --oneline -8`. The Log G-E §3 hashes are still owed too.

---

## 4. F1: spelling item needs

### 4.1 Built ✅

- Spelling, giving and F9 all end in `Spelling.complete_word` → `_on_word_completed` → `needs.mark_done`, then the reward and gift. A need can be met only once.
- `open_spelling` no longer special-cases item needs; E / △ opens spelling for 머루 or 미나리 with no animal near.
- `Needs.missing_letters` and `Needs.word_ready` now count item needs, so 머루 and 미나리 get the missing-letter boost and the "spell" guide prompt.
- Hint letters now include item needs (`plant_meoru`, `plant_minari`); the data holds 11 hint letters.
- Files: `scenes/animals/animals.gd`, `needs.gd`, `hint_letters.gd`, `data/mountains/hallasan.json`, `tests/test_runner.gd`. New section `test_animals_f1_item_needs` (44 checks).
- Playtest passed (user).

### 4.2 Deviations

1. The guide prompt now reads "Spell it, or give it with {give}."
2. **The two hint scraps (머루, 미나리) are Claude Code's placeholder text.** Hallasan Hint Letters v0.2 is owed (11 letters, and the 60 s trigger from Log G-B).
3. The runner's hint test now expects 11 letters, not 9.
4. 🔍 **The full run prints `ERROR:` lines** (unknown item `bogus`, decoy placement, an empty chaos-pile table, the ConfigFile parse error). Claude Code assumed they come from older negative-case tests and did not check. Check: `git --no-pager grep -n "bogus" HEAD -- tests/test_runner.gd`.

---

## 5. The camp cooking scene (design)

Full design: **Hallasan Camp Cooking Scene Roadmap** (frozen). Content: **Camp Notes v0.1** and **Camp Voice Lines v0.1**. The decisions in brief:

| # | Decision | Status |
|---|---|---|
| 1 | **Flow:** walking phase (find the 이형보형 note, 동철수's 양은냄비 and fuel) → interact lights the fire → **camera drops to sitting level** → cook, eat or keep → **sleep** (or night falls) → hold on black before the hotel ending | ✅ |
| 2 | **Sky** goes from dusk to night over time; Hallasan smoking in the background 🟡 | ✅ |
| 3 | **Pot:** 동철수's dented 양은냄비 at his old campsite, every run. **Second method:** stone boiling with the 집게. **Rare:** the 아저씨's warming pot from the wreck. **No pot:** 빙떡 on a hot volcanic rock, 군고구마 on the 꼬치 | ✅ |
| 4 | **Recipes 1–9** approved: 고사리국, 도토리묵, (고사리 녹말떡 → additions), Hallasan 빙떡, 고구마범벅, 군고구마, 머루 막걸리, 시로미차, 쌍화탕 나물국 (쌍화탕 as a soup base) | ✅ |
| 5 | **Step system:** 넣기, 갈기, 끓이기, 젓기, 굽기, 우리기; 2–4 steps per dish; a done gauge (raw → done → burnt) | ✅ |
| 6 | **Mistakes:** done → part + ♥; raw, slightly burnt or a wrong guess → ♥ only; charred → charcoal (a joke item to sell) | ✅ |
| 7 | **Healing by 이형보형 (以形補形):** each dish restores one part (one side for pairs) plus ♥; anchor 고사리 → 손 (고사리손). **Parts grow back from the body outward** (팔 before 손, 다리 before 발, 턱 before 이 and 혀) | ✅ |
| 8 | **A dead co-op traveler** arrives as a corpse; **only 시로미차 revives them.** The 시로미 tag is **guaranteed whenever someone is dead** (the user may remove this later) | ✅ |
| 9 | **The 이형보형 note** must be found early in the scene | ✅ |
| 10 | **Fire:** one shared fire with a fuel level; wooden tools can be burned 🟡 | ✅ |
| 11 | **Solo:** one pair of hands; the partner sits and talks. **Co-op:** two pairs of hands | ✅ |
| 12 | **Helicopter:** a pass about every 30 s; about **1 in 3** sweeps the camp, telegraphed; **30 s** to cover or put out the fire. **Cover** (우산 etc., easier) or **put out** (fetch ~2 fuel items, relight). Dishes pause | ✅ |
| 13 | **Death from above:** the travelers are taken for possible foreign terrorists. **1st and 2nd death: railgun. 3rd: siren, PA, nuclear bombardment.** Both die; restart with the hearts at scene start | ✅ |
| 14 | **Gore at camp:** carried-over wounds bleed messily; otherwise only the helicopter's | ✅ |
| 15 | **Recipe sources:** the drunk 아줌마 performs one recipe (subtitles show stage directions only) and leaves a scrap; others come from 수민, 동철수, the 아저씨's receipt ledger and unknown writers | ✅ |
| 16 | **Spawns:** the 아줌마's scrap always; **3–4 random notes** per run | ✅ |
| 17 | **Unfinished recipes:** players guess the missing part (easy to infer); a correct guess makes **Fernanda write the full recipe into the 수첩** | ✅ |
| 18 | **Learning:** reading only in the first build (direction A). B (Fernanda's mystery bag) and E (naming a dish) are later options 🟡; C and D unused | ✅ |
| 19 | **Additions:** bracken roots come with 고사리 when foraged (a foraging change) and unlock 고사리 녹말떡; 메밀 from 오라동 and others are Fernanda's forgotten bag 🟡 | ✅ direction |
| 20 | **Ending:** the players choose sleep; uneaten dishes go to the backpack. The hotel ending (likely a cutscene bringing the key back) is decided later | ✅ · ❓ |

---

## 6. Production docs

| Doc | Path | Status |
|---|---|---|
| **Hallasan Camp Cooking Scene Roadmap** | `docs/roadmaps/hallasan-camp-cooking-roadmap.md` (Project `claude/`) | ✅ new · frozen |
| **Hallasan Camp Notes v0.1** | `docs/production/hallasan-camp-notes-v0.1.md` (user's copy) | ✅ new · 7 notes |
| **Hallasan Camp Voice Lines v0.1** | `docs/production/hallasan-camp-voice-lines-v0.1.md` (Project `claude/`) | ✅ new · not yet reviewed by the user |

**Owed:**
- **Item Names v0.3:** dish names (the 이형보형 note's names suggested: 고구마범벅, 머루 막걸리, 쌍화탕 나물국, 시로미차), charcoal, the hotel key's flavor line.
- **Hallasan Hint Letters v0.2:** the 머루 and 미나리 letters (F1 placeholders), the 60 s trigger.
- **Camp WRITE (roadmap §17):** Nestor's excuse and the partner's seated lines, Fernanda's completion line, the PA announcement before the nuke.

---

## 7. Camp Notes v0.1 in brief

| Id | Writer | Recipe | Missing part | Spawn |
|---|---|---|---|---|
| `camp_note_ihyeong` | 동철수 | — (healing index; the p.p.s. points to the pot) | — | Always |
| `camp_recipe_dotorimuk` | The 아줌마 | 2 | — | Always |
| `camp_recipe_gosariguk` | 송수민 | 1 | Thickener: 마 or 도토리 | Random |
| `camp_recipe_bingtteok` | Unknown | 4 | Filling: 고사리 or 미나리 | Random |
| `camp_recipe_ledger` | The 막걸리 아저씨 | 5, 6, 7 | Starch: 도토리 or 마; berry: 머루 or 시로미 | Random |
| `camp_recipe_ssanghwatang` | 동철수 | 9 | Both greens: 미나리 and 고비 | Random |
| `camp_recipe_sirocha` | Unknown, signed 徐 🟡 | 8 | — | Random; guaranteed if a traveler is dead |

- The user changed 수민's step 4 to "Add something else (I forget what it's called)" in place of a blot ✅.
- The ledger glosses 감저 once ("tourists call it 고구마") so the item stays findable.
- Recipe 9 needs both greens; one right counts as a wrong guess.

---

## 8. Camp Voice Lines v0.1 in brief

- 15 lines for the drunk 아줌마: arrival (01–04), the 도토리묵 performance matching her scrap (05–12), the scrap and exit (13, 14a: wanders off calling for her 산악회; 14b: falls asleep, the scrap drops).
- 반말; she calls them 학생들, Nestor 총각, herself 이모; standard Seoul speech 🟡.
- Subtitles in English and 한글 are stage directions only.
- Recording: WAV masters (mono, 48 kHz, 24-bit); `.ogg` per line for the game; file names `camp_ajumma_01.ogg` …; folder 🟡 `assets/audio/voice/hallasan/camp/`.
- 🔍 Korean spellings 네스토르 and 페르난다 are not yet recorded anywhere.

---

## 9. Research done this session

| Fact | Used for | Status |
|---|---|---|
| Jeju 고사릿국: boiled bracken, chopped with pork, thickened with flour | Recipe 1 | ✅ (Encyclopedia of Korean Culture) |
| Bracken root starch makes 떡 and paste; 고사리손 | Recipe 3, the healing anchor | ✅ (Encyclopedia of Korean Culture) |
| Acorns are a Korean famine food and must be leached of tannins; 묵 stirred long in one direction | Recipe 2 | ✅ |
| 빙떡 (buckwheat and radish); the pot lid as the old pan; the 빙빙 etymology | Recipe 4 | ✅ (Newsis) |
| 오라동 holds Korea's largest single buckwheat field | Additions | ✅ |
| 시로미 near Hallasan's summit; 서복 and the herbs of immortality on 영주산 | Recipe 8, the tag | ✅ (AKS Encyves) · tonic use from a secondary source 🔍 |
| 以形補形 | Healing logic | ✅ (Chinese-language food-therapy articles) · Korean usage 🔍 |
| 산갓김치 in Joseon cookbooks; 산갓 = 는쟁이냉이 | Additions | ✅ · 산갓 물김치 unconfirmed 🔍 |
| 꿩엿, 쉰다리, 양애, 톳밥, 메밀범벅 | Researched, not used (no such ingredients in the game) | — |

---

## 10. Technical debt and open items

1. ❓ **The user's further animal-scene fixes** (mentioned at the start of the session) were never reported. Collect them before or alongside K0.
2. 🔍 The `ERROR:` lines in full runs (§4.2 #4).
3. ❓ Hint Letters v0.2 (F1's placeholder scraps).
4. All Log G-E §9 items stand (shared code in `scenes/foraging/`, duplicated colours, the boar debug flag, hand-written `.uid` files, rewards for the eruption, the eruption music).
5. **K0 is needed before any camp build:** body state (lost parts, sides) and a dead traveler live only inside the disaster scene and must persist through `GameState` and the pending bank.
6. ❓ Camp open questions (roadmap §18): the hotel ending, Nestor's excuse, Fernanda's additions, ♥ amounts and timings, when the 아줌마 arrives, the ranger's role, a series gore guide, the camp music.
7. ❓ Voice-line open questions (Voice Lines v0.1 §5): skippable, exit A / B, a sleeping 아줌마 and the helicopter, Korean-mode subtitles.
8. 🔍 시로미's scientific name and the national park picking ban on the printed tag; whether 고비 needs boiling; 고비 woolly.

---

## 11. Next steps

| Order | Area | Remaining | Mode |
|---|---|---|---|
| 1 | **Commit docs** | Log G-F, the voice lines (the roadmap and notes if not yet done) | User |
| 2 | **Animal-scene fixes** | Collect the user's list; fix prompts as needed | DEV |
| 3 | **Camp build K0** | Carry-over body state and the dead traveler | DEV |
| 4 | **Camp build K1–K7** | Per the roadmap §16 | DEV |
| 5 | **WRITE** | Item Names v0.3, Hint Letters v0.2, Nestor's excuse, the partner's lines, Fernanda's completion line, the PA line | WRITE |
| 6 | **FRONTEND** | The eruption detail (Log G-E §10), then the camp: sitting view, sky, fire, pot, helicopter, 아줌마 | FRONTEND |
| 7 | **SFX and music** | SFX brainstorm (eruption and camp), the eruption and camp tracks | CHAT → MUSICIAN |
| 8 | **Voice** | Record the 아줌마 (Voice Lines v0.1) | User |

**Commit commands for the docs** (save the files first):

```powershell
git add docs/logs/hangul-hiking-trip-phase-0-project-log-g-f.md docs/production/hallasan-camp-voice-lines-v0.1.md
git commit -m "Docs: Log G-F, Hallasan Camp Voice Lines v0.1"
git push origin main
```
