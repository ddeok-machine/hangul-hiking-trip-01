# Hangul Hiking Trip: Hallasan — Camp Cooking Scene Roadmap

*23 December 2026 · Scene roadmap (frozen once committed)*
*Parent documents: Hangul Hiking Trip: Hallasan — Game Roadmap §3, §5.4; Volcano Eruption Scene Roadmap; Phase 0 Logs G-A to G-E; CHAT sessions of 20–23 Dec 2026 (for Log G-F)*
*Dev team: 니가 한국어 못해 (NHMH)*

> **Markers:** ✅ DECIDED · 🟡 SUGGESTED · ❓ OPEN · 🔍 VERIFY
>
> Like every roadmap, this one is a guide and is never edited. Where the build departs from it, the project log records the difference. It is also the build reference for several DEV sessions (§16).

---

## 0. Purpose

- **A cooking challenge that heals.** After the eruption, the travelers make camp, cook makeshift food from what they carry, and eat it to win back hearts and lost body parts ✅.
- **The slow scene.** No exploring under threat, no spelling under a timer. The camera drops to sitting level and the sky does the storytelling ✅.
- **Reading practice.** Recipes are found notes written only in Korean. The words that matter are item names the players already know ✅.
- **A reusable camp engine** 🟡. Every later mountain ends with a cooking scene; recipes, notes, healing, the sky and the threat are data, not code (§15).

---

## 1. Place in the story

| Beat | What happens | Status |
|---|---|---|
| **From** | The eruption's win: the hotel key in the backpack, then the pending bank for `cutscene_eruption_to_cooking` | ✅ (hand-off built in D5) |
| **Where** | An illegal camp near the base of Hallasan: **동철수's old campsite** | ✅ · trail 🔍 |
| **When** | Dusk turning to night | ✅ |
| **During** | Find the note, the pot and fuel; light the fire; cook and eat; hide the fire from the helicopter | ✅ |
| **End** | The players choose **sleep** at the fire, or night falls fully. Uneaten dishes go into the backpack. Then a hold on black before the hotel ending (a cutscene where they bring the key back, decided later) | ✅ · ending ❓ |
| **Lose** | The helicopter spots the fire and it isn't hidden within 30 s: railgun (1st and 2nd death), nuclear bombardment (3rd) | ✅ |
| **Carry-over in** | Hearts, backpack, tools, **lost body parts** (still bleeding), and a **dead co-op traveler as a corpse** | ✅ |

**Changes from the Game Roadmap (for the log):**
- §5.4 dish (🟡 고사리육개장) → **eight makeshift recipes** built from what the travelers actually carry (§6) ✅.
- §5.4 and §6 reward "points" → **dishes are items**: eaten to heal or kept to **sell for DDEOK** at the Jirisan merchant ✅.
- §5.4 gore ideas (food poisoning, stove explosion) → **dropped.** Cooking has no gore; only the helicopter kills (§10) ✅.
- §3 "Illegal camp. Nestor explains why it doesn't count" → kept; the excuse is ❓ (WRITE).
- Eruption Roadmap §6, Log G-E §9 #8 (do lost parts carry?) → **yes**, and this scene is where they come back ✅.

---

## 2. Camera, sky and look

| Item | Decision | Status |
|---|---|---|
| Walking phase | The top-down map view of the earlier scenes (map engine reused) | ✅ |
| Fire lit | The camera **drops to sitting level**: Nestor and Fernanda at the campfire, relatively close, **lots of sky** | ✅ |
| Sky | **Dusk to night, changing over time** (the sky clock) | ✅ |
| Background | Hallasan's silhouette still smoking, a dull orange glow at the summit, ash across the stars | 🟡 |
| Helicopter | A searchlight crosses the sky about every 30 s (§9) | ✅ |
| Ranger | A flashlight sweeping in the far distance. **Background only** in the first build | ✅ · 🟡 later role |

---

## 3. Scene flow

1. **Arrive** at dusk by the trail down from 백록담 *(walking view)*.
2. **Find** the 이형보형 note, **동철수's 양은냄비**, fuel, and any recipe notes lying around.
3. **Carry the pot** to the fire spot and gather **enough fuel**.
4. **Light the fire** with the interact button → the camera drops to sitting level.
5. **The 아줌마 arrives**, performs one recipe and leaves her scrap 🟡 (timing).
6. **Cook** (§5), **eat to heal** (§8) or keep dishes.
7. **Hide the fire** whenever the helicopter spots it (§9).
8. **Sleep**, or night falls → uneaten dishes to the backpack → hold on black.

---

## 4. The walking phase ✅

- Reuses the map engine of foraging and the animal scene (walking, pickup with Space / ✕, the backpack, co-op).
- **The 이형보형 note** must be found early in the scene. It explains the healing logic (§8). Author 🟡: **동철수** (his campsite, his scrawl).
- **동철수's 양은냄비**: a dented, sooty pot hidden under a rock. The players carry it to the fire spot. It is there on **every run**.
- **Fuel**: dry branches, dead 조릿대 and junk on the ground, **plus wooden tools from the backpack** 🟡. Burning the 효자손 is fine; burning the 어묵꼬치 means no 군고구마 (recipe 6).
- **Recipe notes** lie around the map (§7).
- With enough fuel at the fire spot, **interact lights the fire** and the camera drops.
- The phase **repeats after the fire is put out** (§9): the camera rises, the players fetch about **two** fuel items, relight, and it drops again.

---

## 5. The cooking system ✅

### 5.1 Cookware

| Cookware | Source | Used for | Status |
|---|---|---|---|
| **양은냄비** | 동철수's stash, every run | Boiling, stirring | ✅ base |
| **Stone boiling** | Stones heated in the fire, moved with the **집게** into water in a basalt hollow | Drinks, leaching acorns | ✅ second method |
| **Hot volcanic rock** | A flat rock still hot from the eruption | 빙떡 | ✅ |
| **어묵꼬치 in the coals** | The tool | 군고구마 | ✅ |
| **The 아저씨's warming pot** | Wreck loot, only if he appeared and the cart was wrecked. He steamed the 감저 at home, so it keeps things warm, not a steamer | A second pot | ✅ rare upgrade |

### 5.2 Step types

Every dish is a chain of **2–4 steps** from one shared set. New recipes are data.

| Step | What the player does |
|---|---|
| **넣기** Add | Pick an item from the backpack, shown by its **Korean name only** |
| **갈기** Grate / mash | Tap rapidly |
| **끓이기** Boil | The pot on the fire; wait while the sky moves on |
| **젓기** Stir | Hold and rotate |
| **굽기** Roast | Hold over coals or on the rock; turn at the right moment |
| **우리기** Steep / leach | Move hot stones with the 집게 |

### 5.3 Done gauge and mistakes ✅

Each heat step has a gauge: **raw → done → burnt**.

| Result | Effect |
|---|---|
| **Done** | The dish restores its part **and** its ♥ |
| **Raw or slightly burnt**, or a **wrong guess** (§7) | ♥ only, no part |
| **Charred** | A lump of **charcoal**: no healing, sellable in Jirisan as a joke item |

### 5.4 Fire and hands ✅

- **One shared fire with a fuel level.** Either traveler can feed it.
- **Co-op:** each player cooks with their own hands, so two dishes can cook at once.
- **Solo:** the player cooks with **one pair of hands**. The partner sits by the fire and talks (Nestor's excuses, Fernanda's forgetting).
- **While the fire is covered or out, every dish pauses** and its gauge freezes.

---

## 6. Recipes ✅

| # | Dish | Ingredients | Chain | Heals | Status |
|---|---|---|---|---|---|
| 1 | **고사리국** (makeshift) | 고사리, grated 마 or 도토리 | 넣기 고사리 → 끓이기 → pour off the bitter water → 넣기 starch → 젓기 | 손 · 발, ½ ♥ | ✅ |
| 2 | **도토리묵** (makeshift) | 도토리 | 갈기 (crush on a rock) → 우리기 (leach) → 젓기 (a long stir) | 이 · 턱, ½ ♥ | ✅ |
| 3 | **고사리 녹말떡** | 고사리 뿌리 | — | 입 · 혀, ½ ♥ | ✅ moved to additions (§13) |
| 4 | **Hallasan 빙떡** (no buckwheat) | 마, 도토리, boiled 고사리 or 미나리 | 갈기 마 + 도토리 → 굽기 on the hot rock → 넣기 filling → roll | 이마 · 볼, ½ ♥ | ✅ |
| 5 | **고구마 범벅** | 고구마, 도토리 or 마 | 끓이기 고구마 → 갈기 → 넣기 starch → 젓기 | 허리 · 어깨, 1 ♥ | ✅ |
| 6 | **군고구마** on the 꼬치 | 고구마, 어묵꼬치 | Skewer → 굽기 in the coals, turning | 팔 · 다리, ½ ♥ | ✅ |
| 7 | **막걸리 머루 punch** | 막걸리, 머루, 시로미 | 넣기 막걸리 → 넣기 berries → warm, **don't boil** | 눈, ½ ♥, dizzy | ✅ |
| 8 | **시로미 "불로초" tea** | 시로미 | 우리기 with stones, or 끓이기 | **Any one part; revives a dead traveler** | ✅ |
| 9 | **쌍화탕 broth** | 쌍화탕, 미나리, 고비 | 넣기 쌍화탕 → 넣기 greens → 끓이기 | 코 · 귀, 2 ♥ | ✅ |

- ♥ amounts are placeholders; tune in playtests ❓.
- Ingredients come only from what the travelers carry: foraged plants (마, 머루, 미나리, 고사리, 고비, 시로미), the 아저씨's stock (막걸리, 도토리, 고구마) and the healing items. The seller appears in only half the hikes, so some dishes are not possible on every run ✅ (that's fine).
- Item Names v0.2 §4 says 도토리 and 고구마 can't be eaten; here they are ingredients, not food eaten from the backpack. The cooking design must not assume every plant-kind item is an ingredient (Log G-E §4.3).

---

## 7. Recipe sources and notes ✅

### 7.1 Who wrote what

| # | Source | Missing part (the guess) |
|---|---|---|
| 1 | **A 수민 or 민수 letter**: a home recipe | The thickener: 마 or 도토리 |
| 2 | **The 아줌마's greasy scrap**: complete | — |
| 3 | **동철수's notes** (he digs roots by his poop spot) | — (additions) |
| 4 | **Unknown**: a torn, water-stained page | The filling: 고사리 or 미나리 |
| 5 | **The 아저씨's receipt ledger** | One smudged line: the starch |
| 6 | **The 아저씨's ledger**: "감저 꼬치 서비스" | — |
| 7 | **The 아저씨's ledger** | The berry: 머루 or 시로미 |
| 8 | **Unknown**: a faded tag tied to a 시로미 branch (the "시로미 tag") | — |
| 9 | **동철수's notes** (he buries 쌍화탕) | The greens: 미나리 and 고비 |

### 7.2 Rules

- **The 아줌마's scrap always appears**, plus **3–4 random notes per run**, so each run has a different menu ✅.
- **The 시로미 tag is guaranteed whenever a traveler arrives dead** ✅ (easy to remove later).
- Notes are **Korean only** (spelling pitch A) and go into the **수첩** like every other note ✅.
- **Unfinished recipes:** players guess the missing part. Guesses must be easy to work out: only a few backpack items fit, and the dish name or the 이형보형 note hints at it ✅.
- **A correct guess** makes **Fernanda write the full recipe into the 수첩**, so it's no longer a mystery ✅.
- **A wrong guess** still makes the dish, but it heals ♥ only (§5.3) ✅.

### 7.3 The drunk 아줌마 ✅

- A random drunk 아줌마, another illegal camper, staggers into camp and performs one recipe smoothly, loudly and with great emotion, then presses her scrap into Fernanda's hands (or passes out and drops it).
- **Her subtitles show only stage directions, never the recipe**: *[weeping about her mother's 고사리국]*, *[slaps Nestor's back far too hard]*. The reading stays with the note.
- Korean voice like the 아저씨 🟡.
- 🟡 She may be **one of the three people waiting at the stone tower** (Exit Note 2 §7; Log G-C §7 #4), separated from her 산악회 and drunk.

---

## 8. Healing ✅

- **The logic is 이형보형 (以形補形)**: the folk belief that food shaped like a body part strengthens that part. The **이형보형 note** teaches it (§4). The anchor: **고사리 → 손** (고사리손).
- **A dish restores one part** (one side for paired parts) plus its ♥ (§6). Hearts cap at **5 ♥**.
- **Parts grow back from the body outward**, as they were lost: **팔 before 손, 다리 before 발, 턱 before 이 and 혀**. With no arm, the 고사리국 can't return a hand until the 군고구마 has returned the arm.
- **Every non-fatal part** is covered by at least one dish.
- **A dead co-op traveler** sits slumped by the fire as a corpse. **Only the 시로미 tea brings them back.**
- Wounds carried over keep **bleeding, messily**, until healed (§10).
- 🟡 Restored parts carry into later scenes like lost ones did.

---

## 9. The helicopter ✅

| Rule | Decision |
|---|---|
| Passes | A searchlight helicopter crosses about every **30 s** |
| Spotting | **About 1 in 3 passes** sweep across the camp and spot a lit fire |
| Telegraph | The rotor grows louder and the beam creeps closer before a spot |
| Window | Once spotted: **30 s** to cover the fire or put it out |
| Cover | The **우산** or another item that can cover it. **Easier.** Each cover costs the 우산 **one use**; held too long, it burns and becomes fuel 🟡 |
| Put out | Harder: the fire dies; the walking phase repeats; **about two fuel items** relight it |
| Dishes | Pause while the fire is covered or out; never lost |
| Fail | **1st and 2nd death: a railgun shot** from the helicopter. **3rd death: siren, PA announcement, nuclear bombardment** of the campsite |
| Why | The authorities take the travelers for **possible foreign terrorists** (they look Korean but come from unknown countries) |
| Death | The fire is shared, so **both die**. The scene restarts with the hearts held at its start (series rule) |

---

## 10. Gore ✅

- **Carried-over wounds bleed out messily** at the fire until healed.
- **The only new gore is the helicopter's**: the railgun and the nuke.
- **No gore from cooking** (no arms falling off from stirring, no food poisoning).
- ❓ A series-wide guide to when gore is appropriate (later CHAT).

---

## 11. Ending and rewards ✅

- The players can **choose sleep** at any time, or the scene ends when **night falls fully** (the sky clock runs out).
- **Uneaten dishes go into the backpack** as items, to **sell for DDEOK** at the Jirisan merchant. Charcoal too.
- The scene **banks its loot when it ends**; a death restarts the scene and loses only what was gained in it (Log F §2).
- Then a **hold on black** before the hotel ending. ❓ The ending (likely a cutscene where they bring the key back; roadmap §3 says Fernanda has lost it) is decided later.

---

## 12. Characters

| Character | Role here | Status |
|---|---|---|
| **Nestor** | Seated; monotone; **his excuse** for why the illegal camp doesn't count ("It's his campsite. We're guests.") | ❓ final excuse (WRITE) |
| **Fernanda** | Seated; **records completed recipes** in the 수첩; her **forgotten bag** of additions (§13) | ✅ · bag ❓ |
| **The drunk 아줌마** | Performs one recipe, leaves a scrap (§7.3) | ✅ |
| **동철수** | Absent. His campsite, his pot, his notes, maybe the 이형보형 note | ✅ · note author 🟡 |
| **수민 or 민수** | A letter with a home recipe | ✅ |
| **The 막걸리 아저씨** | Absent. His receipt ledger is three recipes; his warming pot is rare loot | ✅ |
| **Helicopter crew** | Unseen; the searchlight, the railgun, the PA | ✅ |
| **Park ranger** | A distant flashlight only | ✅ |

---

## 13. Additions (later)

Ingredients the base recipes don't use, added later and mostly carried by **Fernanda without remembering she had them**.

| Addition | Where it comes from | Unlocks | Status |
|---|---|---|---|
| **고사리 뿌리** (bracken root) | **Foraging: roots come with 고사리** (a foraging change) | Recipe 3, 고사리 녹말떡 | ✅ direction · DEV later |
| **메밀** | A few stray seeds blown up to Hallasan from 오라동's fields | 빙떡 and 범벅 the traditional way | 🟡 |
| Salt, 무, 톳, 산갓 | Fernanda's forgotten bag | New recipes | 🟡 |

- ❓ The final list of Fernanda's additions and the recipes they unlock (CHAT → WRITE).

---

## 14. Learning

- **First build: reading only** (spelling pitch A). Recipes are Korean-only notes; the backpack shows Korean names; picking the wrong item makes a worse dish ✅.
- The words a note needs are mainly **item names the players already know** ✅.
- 🟡 Later options: **B**, Fernanda's mystery bag (read a forgotten item's label to learn what it is); **E**, naming the dish by building a compound.
- Not used: **C** (spell 물 / 불 to hide the fire) and **D** (spell a part to regrow it).

---

## 15. The reusable camp engine 🟡

**Data per mountain** (no new code for a new mountain):
- The walking map: fire spot, pot spot, fuel spawns, note spawns
- Recipes: ingredients, step chains, gauge timings, missing parts, healing
- Notes: author, Korean text, which recipe, guaranteed or random
- The healing table and the part-regrowth order
- The sky clock (start, end, length) and the background
- The threat: passes, spot chance, window, cover items, death beats and their escalation
- Voice and subtitle lines (the 아줌마, the partner)
- Hand-off ids in and out

**Shared code:**
- The walking phase (reusing the map engine), carrying the pot, fuel and lighting
- The camera drop and rise
- The step system, cookware, the done gauge, the fuel level, hands (solo / co-op)
- Notes in the 수첩, unfinished recipes and Fernanda's completion
- Eating, ♥, part regrowth (reusing the eruption's body state and mannequin) and revival
- The helicopter loop and death beats
- Sleep, the night end, banking and the hand-off

---

## 16. Build plan (DEV)

Each step is one Claude Code prompt **under 5 KiB**, with its own tests, playtest and commit. Larger steps split (for example K3a / K3b) as before. Names use **K** (for kitchen) to avoid clashing with C1–C3 (controls) and D1–D5 (disaster).

| Step | Build | Depends on |
|---|---|---|
| **K0** | **Carry-over state:** lost parts, part sides and a dead traveler persist in `GameState` and the pending bank from the eruption into the camp (today the body state lives only in the disaster scene) | — |
| **K1** | **Data and logic, no UI:** the `camp` block in `hallasan.json`; recipe, step and healing schemas; the done gauge; mistake results; regrowth order; dish items; headless tests | K0 |
| **K2** | **Walking phase:** scene skeleton from the map engine; the 이형보형 note; 동철수's pot (carried); fuel pickups and wooden tools as fuel; the fire spot and lighting; the camera drop; the sky clock | K1 |
| **K3** | **Sitting view and cooking:** the close camera; placeholder travelers (the eruption mannequin); cookware; step UI for keyboard, mouse and pad; the fuel level; solo one pair of hands, co-op two | K2 |
| **K4** | **Recipes and notes:** note spawns (the 아줌마's scrap + 3–4 random; the 시로미 tag when someone is dead); Korean-only notes in the 수첩; unfinished recipes and guesses; Fernanda's completion; the 아줌마 event with placeholder lines | K3 |
| **K5** | **Eating and healing:** eat or keep; ♥; regrowing parts in order; bleeding wounds stop when healed; reviving a corpse with the 시로미 tea | K3 |
| **K6** | **The helicopter:** passes, spot chance, telegraph, 30 s window; cover (tool uses) and put out (camera rise, fuel run, relight); dishes pause; railgun and nuke death beats; restart | K2, K3 |
| **K7** | **Hand-off and ending:** hand-in from the eruption; sleep and night end; uneaten dishes to the backpack; banking; hold on black; audio buses (Music, SFX) | K4–K6 |
| Later | **Foraging change:** 고사리 roots (§13); recipe 3 | K1 |

- New scenes should be data, not code. K1's schema is the part every later mountain reuses.
- Each step reports deviations for the next project log.
- Prompts follow Log G-E §1 (no git, no subagents, no screenshots, `--only` then one clean full run, `MIN_CHECKS` = total − 6).

---

## 17. Content owed (WRITE)

1. The **이형보형 note** (Korean only).
2. **Recipe notes 1, 2, 4–9**: the 아줌마's scrap, the 수민 / 민수 letter, 동철수's notes, the 아저씨's ledger, the torn page, the 시로미 tag. Missing parts marked.
3. **The 아줌마**: her voice lines (Korean) and stage-direction subtitles.
4. **Nestor's excuse** and the partner's lines while seated.
5. **Fernanda's completion line** when she records a recipe.
6. **The PA announcement** before the nuke.
7. **Dish item names and flavor lines** (Item Names v0.3, with the hotel key's flavor line already owed) and **charcoal**.
8. 🟡 The 아줌마 as one of the three at the stone tower.

Also owed elsewhere: **FRONTEND** (the sitting-level view, the sky, the pot, the fire, the helicopter and searchlight, the 아줌마), **SFX** (fire, boiling, stirring, the rotor, the railgun, the siren and nuke) and **music** (the camp; the music roadmap's scene list).

---

## 18. Open questions

1. ❓ The hotel ending (cutscene, the lost key) and what follows the hold on black.
2. ❓ Nestor's excuse.
3. ❓ Fernanda's additions and the recipes they unlock.
4. ❓ ♥ amounts, gauge timings, the fuel level, the sky clock length, fuel needed to light (playtests).
5. ❓ When the 아줌마 arrives (on lighting, or after the first dish).
6. ❓ The ranger's later role, if any.
7. ❓ A series-wide guide to when gore is appropriate.
8. ❓ The camp music.

---

## 19. Research checklist 🔍

- [ ] Whether **고비** needs boiling before eating, like 고사리
- [ ] **고사리** preparation: raw bracken contains toxins; Korean food-safety advice is a blanch of at least 5 minutes, then a soak (for flavor text; the game shortens it)
- [ ] **산갓 물김치**: sources found say 산갓김치; the water-kimchi version is unconfirmed (for the additions)
- [ ] The trail down from 백록담 to the camp (성판악 or 관음사, open since Log F)
- [ ] Camping rules on Hallasan (for Nestor's excuse)
- [ ] 이형보형 as a term in Korean usage (sources found are Chinese-language food-therapy articles using 以形補形)

---

## 20. Sources (research of 21–22 Dec 2026)

| Fact | Source |
|---|---|
| Jeju 고사릿국: bracken boiled to remove bitterness, chopped with pork, thickened with flour | [Encyclopedia of Korean Culture, 고사릿국](https://encykorea.aks.ac.kr/Article/E0003633) |
| 고사리 starch makes 떡 and paste; 고사리손 for a child's small hand | [Encyclopedia of Korean Culture, 고사리](https://encykorea.aks.ac.kr/Article/E0003630) |
| Bracken root starch used for noodles and confectionery in China and Japan | [KoreaScience, 2019](https://koreascience.kr/article/CFKO201932468198173.pdf) |
| Acorns as Korean famine food; 도토리묵 method | [Encyclopedia of Korean Culture, 도토리묵](https://encykorea.aks.ac.kr/Article/E0015896) |
| Acorns must be leached of tannins | [Wikipedia, Dotori-muk](https://en.wikipedia.com/wiki/Dotorimuk) |
| 묵 stirred long in one direction | [Kyunghyang, 2026](https://www.khan.co.kr/article/202605312018005) |
| 빙떡: buckwheat pancake with radish; pot lid as the only pan; "빙빙" ladle etymology | [Newsis, 2020](https://mobile.newsis.com/view/NISX20200120_0000893724) |
| 오라동's buckwheat field, the largest single field in Korea; 자청비 forgot the buckwheat seed | [Gyeongnam Ilbo, 2023](https://knnews.co.kr/news/articleView.php?idxno=1404544) |
| 시로미 grows near Hallasan's summit; tonic use | [Daum cafe (secondary)](https://m.cafe.daum.net/hjt5045/MZTI/2109) 🔍 |
| 서복 and the herbs of immortality on 영주산, 시로미 among them | [AKS Encyves, 서복전시관](https://dh.aks.ac.kr/Encyves/wiki/index.php/%EC%84%9C%EB%B3%B5%EC%A0%84%EC%8B%9C%EA%B4%80) |
| 以形補形 (food resembling an organ nourishes it) | [UDN Health](https://health.udn.com/health/story/6037/2666360) |
| Raw bracken toxins; blanch then soak | [Yugacrew wiki, 고사리요리](https://www.yugacrew.com/yugawiki/%EA%B3%A0%EC%82%AC%EB%A6%AC%EC%9A%94%EB%A6%AC) |
| 산갓김치 in 규곤시의방, 산림경제, 규합총서; made without salt | [Encyclopedia of Korean Culture, 갓쌈김치](https://encykorea.aks.ac.kr/Article/E0000948) |
| 산갓 = 는쟁이냉이 | [Wikitree](https://www.wikitree.co.kr/articles/1041054) |
| 쉰다리 made at home into the 1990s | [The Wiki, 감주](https://thewiki.kr/w/감주) |

---

## 21. Next steps

| # | Work | Mode |
|---|---|---|
| 1 | Commit this roadmap to `docs/roadmaps/` | User |
| 2 | Record this session's decisions in Log G-F | — |
| 3 | WRITE pass: the 이형보형 note, recipe notes, the 아줌마, Nestor's excuse, the PA line, dish item names (§17) | WRITE |
| 4 | K0–K7 build | DEV |
| 5 | FRONTEND: the sitting view, sky, fire, pot, helicopter, 아줌마; SFX brainstorm | FRONTEND · CHAT → MUSICIAN |
