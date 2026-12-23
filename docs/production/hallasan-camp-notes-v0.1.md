# Hangul Hiking Trip: Hallasan — Camp Notes v0.1

*24 December 2026 · Production doc (versioned)*
*Parent documents: Hallasan Camp Cooking Scene Roadmap §7, §8, §17; Hallasan Exit Note v0.1 §3; WRITE session of 23–24 Dec 2026 (for Log G-F)*
*Dev team: 니가 한국어 못해 (NHMH)*

> **Markers:** ✅ DECIDED · 🟡 SUGGESTED · ❓ OPEN · 🔍 VERIFY

---

## 0. Rules these notes follow

| # | Rule | Status |
|---|---|---|
| 1 | Notes are never written to Nestor or Fernanda (Exit Note v0.1 §3) | ✅ |
| 2 | Mostly English, with familiar Korean nouns (Exit Note v0.1 §3) | ✅ |
| 3 | Ingredients, dishes and body parts are in Korean only and never translated, so players must read the Korean to cook (roadmap §14, direction A) | ✅ |
| 4 | Notes go into the 수첩, newest first | ✅ |
| 5 | A missing part is hidden in the text and easy to infer from a hint | ✅ |
| 6 | Nobody calls anyone "grandma", to avoid confusion with the old lady | ✅ |

---

## 1. The 이형보형 note

| Field | Value |
|---|---|
| Id | `camp_note_ihyeong` |
| Writer | 동철수 |
| Surface | Scrawled on the back of a trail map |
| Spawn | Always; early in the walking phase |
| Job | Teaches the healing table and the regrowth order; the p.p.s. points to the pot |

```
以形補形
이형보형. "Eat what it looks like, fix what it looks like."
My 어머니 swore by it. She lived to 97 with one kidney.

고사리국 ......... 손, 발   (curly like baby fists. obviously)
도토리묵 ......... 이, 턱   (no teeth needed. trust me)
빙떡 ............. 이마, 볼   (flat food for flat parts)
고구마범벅 ....... 허리, 어깨
군고구마 ......... 팔, 다리   (the stick is the bone)
머루 막걸리 ...... 눈   (grapes = eyeballs. don't overthink it)
쌍화탕 나물국 .... 코, 귀   (breathe the steam)

시로미차 ......... ANYTHING.
   This is the 불로초. 진시황 sent a whole fleet for it.
   I found it behind my tent.
   It brings back the dead. Probably. Haven't tested.

RULE: grow it back in order.
   팔 before 손. 다리 before 발. 턱 before 이 and 혀.
   A hand on no arm just falls off. Learned that the hard way.

— 동철수
p.s. 고사리 roots make 떡 too. Too lazy to dig.
p.p.s. My 냄비 is under the flat rock. Use it. Wash it. Don't wash it. I don't care.
```

---

## 2. The 아줌마's scrap (recipe 2, 도토리묵)

| Field | Value |
|---|---|
| Id | `camp_recipe_dotorimuk` |
| Writer | The drunk 아줌마 |
| Surface | The back of a 산악회 schedule 🟡 (a link to the three at the stone tower) |
| Spawn | Always; handed over at the fire after her performance |
| Missing part | None (complete) |

```
우리 엄마 도토리묵 ♡♡♡

1. Peel the 도토리. Smash them with a 돌. HARD!!
   Like you're mad at them.
2. Soak in 물 until it stops being bitter.
   Mom took 3 days. Throw hot stones in, it's faster.
   Don't tell mom.
3. Pour it in the 냄비 and STIR. ONE direction only!!!
   Change direction and it won't set. Mom said so.
   Mom is always right.
4. When it's thick and shiny, take it off the fire. Let it cool.

No soy sauce? Fine. Cry on it a little. Salty enough.

엄마 보고 싶어 ㅠㅠㅠ
```

---

## 3. 수민's letter (recipe 1, 고사리국)

| Field | Value |
|---|---|
| Id | `camp_recipe_gosariguk` |
| Writer | 송수민, to 봉민수 |
| Surface | A letter |
| Spawn | Random (one of the 3–4 random notes) |
| Missing part | Step 4, the thickener. Accepted: **마** or **도토리** |
| Hint | The p.s.: "the slimy root" (마's flavor line) or "what the 멧돼지 eat" (도토리) |

```
To 민수 ♡

I camped here last night. Shhh, it's illegal!!
Someone left a 냄비 under a rock. Finders keepers~

I made my mom's 고사리국. For you! (well, for me. but also you)

1. Boil the 고사리 for a long, long time. NEVER eat it raw.
   I did once. Don't ask.
2. Throw out the bitter water. Fresh 물 in.
3. Boil again.
4. Add something else (I forget what it's called), grated or smashed, so it gets thick and cozy.
5. Stir stir stir. Done!! ♡

It's supposed to have pork but I have no pork.
So it's sad 고사리국. Still good though!!

— 수민
p.s. the thick stuff = the slimy root, or whatever the 멧돼지 eat. both work~
```

---

## 4. The torn page (recipe 4, Hallasan 빙떡)

| Field | Value |
|---|---|
| Id | `camp_recipe_bingtteok` |
| Writer | Unknown |
| Surface | A water-stained page, the bottom corner torn away |
| Spawn | Random (one of the 3–4 random notes) |
| Missing part | Step 5, the filling. Accepted: **고사리** or **미나리** (boiled) |
| Hint | The surviving scrap: "from the wet ground" (미나리's flavor line), "or the curly one" (고사리) |

```
빙떡, mountain version
(no 메밀 up here, so this will have to do)

1. Grate the 마 into a slimy mush.
2. Smash the 도토리 fine and mix them in. Thick, like porridge.
3. Heat a flat stone in the fire.
4. Pour a thin circle. Swirl it round and round, 빙빙.
   That's where the name comes from, people say.
5. Radish goes in the middle. No radish? Use boiled gre
                                        (torn)
   ...from the wet ground, or the curly one. Either.
6. Roll it up tight. Eat it warm.
```

---

## 5. The 아저씨's ledger (recipes 5, 6 and 7)

| Field | Value |
|---|---|
| Id | `camp_recipe_ledger` |
| Writer | The 막걸리 아저씨 |
| Surface | A page from his receipt ledger, with the cart's free "서비스" recipes written underneath |
| Spawn | Random (one of the 3–4 random notes). One note unlocks three recipes |
| Missing parts | **감저범벅:** the smudged starch. Accepted: **도토리** or **마**. **따끈한 막걸리:** the smudged berry. Accepted: **머루** or **시로미**. **감저 꼬치:** none |
| Hints | Starch: "the pigs' favorite, or the slimy root". Berry: "purple = good. black = also good" (머루 is purple, 시로미 is black, per Item Names v0.2) |

```
막걸리 수레 — 장부 (10월)

막걸리 ×3 ......... 9 DDEOK
집게 ×1 ........... 8 DDEOK
고무장갑 ×1 ....... 10 DDEOK   (she said too expensive. it is.)
감저 ×2 ........... 10 DDEOK   (tourists call it 고구마. whatever.)

── 서비스 (free, for nice customers) ──

감저 꼬치
   감저 on a 꼬치. Into the coals. Turn, turn, turn.
   Black outside, gold inside.

감저범벅 (for the old man with no teeth)
   Boil the 감저 soft. Smash it.
   Mix in ▒▒▒▒ so it holds together.
   (the pigs' favorite, or the slimy root. whatever's left.)
   Stir till it sticks to the spoon.

따끈한 막걸리 (cold night special)
   막걸리 in the pot. Warm it. DON'T BOIL. Boiling kills it.
   A handful of ▒▒▒▒ berries.
   Purple = good. Black = also good.

Done selling for today. Watch out for the 도새기.
```

---

## 6. 동철수's 쌍화탕 note (recipe 9, 쌍화탕 나물국)

| Field | Value |
|---|---|
| Id | `camp_recipe_ssanghwatang` |
| Writer | 동철수 |
| Surface | Scrawled on a crushed 쌍화탕 box |
| Spawn | Random (one of the 3–4 random notes) |
| Missing part | Step 3, both greens. Accepted: **미나리** and **고비** |
| Hint | "Where your boots get wet" (미나리's flavor line); "the fuzzy little fist that isn't 고사리" (고비's flavor line) |

```
EMERGENCY 쌍화탕 SOUP
(for when you're out of food and pride)

I bury 쌍화탕 all over this mountain.
The 오소리 keeps digging them up. Thief.

1. Dig up a 쌍화탕. Or use your own. I won't tell.
2. Pour it in the 냄비. Don't drink it. I know. Be strong.
3. Throw in two greens:
      the one that grows where your boots get wet,
      and the fuzzy little fist that isn't 고사리.
   I wrote their names down somewhere. Lost it. Figure it out.
4. Boil. Breathe the steam with your face right in it.
   Nose and ears come back. Mine did. Twice.

Tastes like medicine and regret.

— 동철수
p.s. If you find a fifth 등산스틱, it's MINE.
```

---

## 7. The 시로미 tag (recipe 8, 시로미차)

| Field | Value |
|---|---|
| Id | `camp_recipe_sirocha` |
| Writer | Printed: the national park. Handwritten: unknown, signed 徐 🟡 |
| Surface | A faded plant label tied to a 시로미 branch, with handwriting underneath |
| Spawn | Random (one of the 3–4 random notes). **Guaranteed whenever a traveler arrives dead** (roadmap §7.2) |
| Missing part | None (complete). Finding it is the challenge |
| Seed | 徐 is the surname of 서복 (徐福), who came looking for the herbs of immortality on 영주산 (Hallasan) 🟡 |

```
[printed]
한라산국립공원
시로미  Empetrum nigrum var. japonicum
식물 채취 금지 / No picking plants

[handwritten underneath, faded]
They told the emperor it was a mushroom.
It was always this.

A handful of 시로미 in hot 물.
Not boiling. Let it steep until the water goes dark,
like the sky over the crater.

For the living: it puts back whatever is missing.
For the dead: pour it in the mouth.
No mouth? Pour it where the mouth was.
No head? Pour it on the neck and wait.

— 徐
```

---

## 8. Checks

| Check | Result | Status |
|---|---|---|
| Korean the player needs | 고사리, 도토리, 마 (by hint), 돌, 물, 미나리, 고비, 머루, 시로미, 막걸리, 쌍화탕 and the eruption's body-part words; 냄비 is new but the pot is in view | ✅ |
| 감저 vs 고구마 | 감저 is the Jeju word; the ledger glosses it once ("tourists call it 고구마") (Log G-E §4.1) | ✅ |
| 고사리 must be boiled, never raw | Log F (ptaquiloside, thiaminase) | ✅ |
| Acorns must be leached | Roadmap §20 | ✅ |
| 빙떡 from turning the ladle round (빙빙) | Folk etymology, roadmap §20; written as "people say" | ✅ |
| 진시황, 서복 and the herbs of immortality; 영지버섯 and 시로미 among the candidates | Roadmap §20 (AKS Encyves) | ✅ |
| 徐 as 서복's surname (徐福) | Roadmap §20 | ✅ |
| 시로미's scientific name | Empetrum nigrum var. japonicum | 🔍 |
| Picking plants banned in the national park | For the printed label | 🔍 |
| Ledger prices | Match the seller data: 막걸리 3, 집게 8, 고무장갑 10, 고구마 5 DDEOK (Logs G-D, G-E) | ✅ |
| The 오소리 digs up 동철수's 쌍화탕 | Animal Word Bank v0.1 §5.1 | ✅ |
| 동철수 owns four 등산스틱 | Animal Word Bank v0.1 §7 ("a fifth" is the joke) | ✅ |
| 머루 purple, 시로미 black, 미나리 wet ground, 고비 fuzzy fist | Item Names v0.2 §1 | ✅ · 고비 woolly 🔍 |
| 수민's voice | Cute, no gender stated (Exit Note v0.1 §3) | ✅ |
| Dish names | Drafts for Item Names v0.3: 고구마범벅 / 감저범벅, 머루 막걸리 / 따끈한 막걸리, 쌍화탕 나물국, 시로미차. The 이형보형 note's names are suggested for the items 🟡 | 🟡 |
| Originality and content lines | Original text, nothing softened | ✅ |

---

## 9. Notes in this doc

| § | Id | Writer | Recipe | Spawn |
|---|---|---|---|---|
| 1 | `camp_note_ihyeong` | 동철수 | — (healing index) | Always |
| 2 | `camp_recipe_dotorimuk` | The 아줌마 | 2 | Always |
| 3 | `camp_recipe_gosariguk` | 송수민 | 1 | Random |
| 4 | `camp_recipe_bingtteok` | Unknown | 4 | Random |
| 5 | `camp_recipe_ledger` | The 막걸리 아저씨 | 5, 6, 7 | Random |
| 6 | `camp_recipe_ssanghwatang` | 동철수 | 9 | Random |
| 7 | `camp_recipe_sirocha` | Unknown (徐) | 8 | Random; guaranteed if a traveler is dead |

- Recipe 3 (고사리 녹말떡) has no note yet: it waits for the bracken-root addition (roadmap §13).
- The ▒ smudge and the torn edge are drawn in the art pass (FRONTEND); plain text until then.
- Spoken lines live in `hallasan-camp-voice-lines-v0.1.md` (not yet written).