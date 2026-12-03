# Hangul Hiking Trip: Hallasan — Item Names v0.2

*4 December 2026 · Production doc (versioned)*
*Supersedes: Hallasan Item Names v0.1 (8 Nov 2026)*
*Parent documents: Hallasan Foraging Word Bank v0.1; Hallasan Animal Word Bank v0.1; Phase 0 Logs G-A to G-D; WRITE session of 4 Dec 2026 (for Log G-E)*
*Dev team: 니가 한국어 못해 (NHMH)*

> **Markers:** ✅ DECIDED · 🟡 SUGGESTED · ❓ OPEN · 🔍 VERIFY

---

## 0. What changed from v0.1

| # | Change | Status |
|---|---|---|
| 1 | 마's English name is **Korean yam** (was "Chinese yam" in v0.1). The game has shown "Korean yam" since Log C; this doc now matches it (Log G-A §2) | ✅ |
| 2 | **New section §4: seller stock items.** 도토리 and 고구마 are sold by the 막걸리 아저씨, and the 멧돼지 wants either one (replaces 막걸리 as the boar's wanted item, Log G-D §5.1 #2) | ✅ |
| 3 | The spelling hint and the slow-time charm are **not named here.** Spelling hints already drop from the sky when players struggle, and the slow-time charm isn't needed yet | ✅ user decision |

---

## 1. Plant items ✅

Each finished word puts **2 of that plant** into Fernanda's backpack straight away, with a float such as "+2 고사리". English names match the hover names in Word Bank v0.1 §3; only the capitalization changes for display.

| Korean | English | Flavor line |
|---|---|---|
| **마** | Korean yam | Slimy when cut. Good for stamina, they say. |
| **머루** | Wild grape | Small, sour, and purple. Stains everything. |
| **미나리** | Water dropwort | Grows where your feet get wet. Crunchy. |
| **고사리** | Bracken fern | Curled up like it's hiding. Never eat it raw. |
| **고비** | Royal fern | Fuzzy little fist. Bracken's fancier cousin. |
| **시로미** | Crowberry | Tiny black berries from the windy top. |

---

## 2. The notebook ✅

| Field | Value |
|---|---|
| Korean | **수첩** |
| English | Notebook |
| Flavor line | A gift from the old lady. The pages smell like incense. |
| Empty state | No notes yet. |
| Source | In Fernanda's backpack from the start of foraging. The old lady gives it to her in the opening scene |
| Look | A worn pocket notebook of the kind an old person would carry (FRONTEND) |

The old lady is never called "grandma" in game text.

---

## 3. Note pages ✅

- The notebook opens to the **newest note first**. Players flip back to older ones.
- **A page shows only the note's content.** No title, no writer label, no date. Any signature is part of the note's own text, such as "— 수민".
- Notes are loot: a note found in a scene is lost on death in that scene. The notebook itself stays.
- 🟡 **Handwritten look: deferred.** Plain text for now. A handwritten look, possibly a different hand per writer, is a later FRONTEND task.

---

## 4. Seller stock items ✅ (new)

Sold by the 막걸리 아저씨 alongside 막걸리, 집게, 우산 and 고무장갑. Either one, given to a 멧돼지 while his cart is parked, starts the wreck event.

| Korean | English | Flavor line | Item id |
|---|---|---|---|
| **도토리** | Acorn | Bitter raw. Boars don't mind. | `dotori` |
| **고구마** | Sweet potato | Steamed, still a little warm. | `goguma` |

- Players can't eat them. They can be bought, dropped, picked up and given.
- Prices are placeholders (5 DDEOK each) until the merchant economy is designed.
- In his bark the 아저씨 calls the sweet potato **감저**, the Jeju word. The item itself keeps the standard name 고구마 ✅ (user decision: "the real way").

---

## 5. Checks

| Check | Result | Status |
|---|---|---|
| English names match the word bank | Plants match §3 hover names; 마 now "Korean yam" | ✅ |
| 고사리 "never eat it raw" | Raw bracken contains ptaquiloside and thiaminase and must be boiled and soaked before eating | ✅ |
| 마 "slimy… stamina" | Phrased as hearsay ("they say") | 🟡 |
| 고비 "fuzzy little fist" | Young royal-fern fronds are woolly | 🔍 |
| 도토리 as boar food | Animal Word Bank v0.1 §9 (Gunsan City: acorns, roots, earthworms) | ✅ |
| 고구마 as boar food | A boar review word in Animal Word Bank v0.1 §3 | ✅ |
| Hangul as text | Names and notes are set as text, never baked into images | ✅ |
