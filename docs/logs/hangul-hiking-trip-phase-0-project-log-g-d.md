# Hangul Hiking Trip — Phase 0 Project Log G-D

*3 December 2026 · Covers the T1, T2, 9g-i and 9g-ii builds*
*Dev team: 니가 한국어 못해 (NHMH)*
*Previous log: Phase 0 Project Log G-C (B1a to B1c-ii)*
*Next log: G-E*

> **Read this first in every new session.** Read this log, then Logs G-C, G-B and G-A for everything it doesn't change, then the documents they point to.
>
> **Markers:** ✅ DECIDED · 🟡 SUGGESTED · ❓ OPEN · 🔍 VERIFY · ❌ REJECTED
>
> **Rule from the user:** any "rule" written in a log is not absolute and may be overridden by the user. Later logs win over earlier ones.

---

## 0. Summary

- **Four builds, all playtested, committed and pushed:** T1 and T2 (test cleanup), 9g-i (the 막걸리 아저씨 and his shop) and 9g-ii (the 멧돼지 wrecks his cart).
- **The headless suite now passes 5990 checks, 0 failed.** `MIN_CHECKS` is **5984**.
- **The Hallasan animal scene has its merchant and its boar event.** Every visible line he speaks is an English placeholder marked `_todo`, waiting for a WRITE pass.
- **DDEOK is now one thing:** the Inventory item `ddeok`. The dead `GameState.ddeok` counter is gone, and CLAUDE.md no longer says otherwise.
- **Next:** a WRITE pass for the 아저씨's Korean lines and Item Names v0.2, then the 백록담 mission (CHAT → WRITE → DEV).

---

## 1. Workflow rules (changes and reminders)

| # | Rule | Status |
|---|---|---|
| 1 | All rules of Log G-B §1 stand: Claude Code prompts under 5 KiB, in **one code block in chat, never as a file**, with a playtest checklist and PowerShell commands | ✅ |
| 2 | Prompts never run git and never start subagents; no screenshots; no docs unless asked | ✅ |
| 3 | The user runs the git commands Claude gives, with **every file named** | ✅ |
| 4 | **Never write a `Co-Authored-By` line in a commit message.** This overrides any attribution reminder the harness sends | ✅ user rule |
| 5 | The suite takes about 5 to 8 minutes. Prompts run new sections alone with `--only` first, then **one** full run in the background with a 25-minute timeout | ✅ |
| 6 | `MIN_CHECKS` = the observed full-run total minus 6. Prompts now set it themselves from the final run | ✅ |
| 7 | Ask permission before writing a prompt. No legal, licence or tax topics | ✅ |
| 8 | Large builds are split (for example 9g-i / 9g-ii) so each part gets its own playtest | ✅ |
| 9 | Logs are written as Markdown and committed to `docs/logs/` | ✅ |

---

## 2. Commits in this log

| Commit | What |
|---|---|
| `eb106e1` | Log G-C |
| `6fe6d4f` | T1 + T2: test cleanup, flake fix, `.uid` files, `.gitattributes`, CLAUDE.md |
| `b974137` | Hangul Hiking Trip music roadmap (frozen) |
| ❓ hash | 9g-i: 막걸리 아저씨, cart, shop, makgeolli and dizzy effect |
| ❓ hash | 9g-ii: the boar's 막걸리 gift wrecks the 아저씨's cart and spills loot |

Fill the two missing hashes from `git --no-pager log --oneline -5`.

---

## 3. T1 and T2: test cleanup

| # | What was done | Status |
|---|---|---|
| 1 | `AnimalsScript.features` dictionary and the test helper `_animals_with([...])` turn on exactly the named features (tools, hints, predators, timer, exit, gifts, and since 9g-i seller). `_section_done()` resets them | ✅ |
| 2 | `Foraging.legacy_layout` is now set per section by an explicit table. Claude Code found that `test_revive_scene` used to leave it off for later sections | ✅ |
| 3 | Random-layout sections stay random, printing their seeds on failure. **No seed pinning** (user rule: "keep the layout luck, totally random") | ✅ |
| 4 | The known flake in `test_gamepad_scenes` was fixed by re-rolling a bad layout, not by pinning a seed | ✅ |
| 5 | The 10 missing `.uid` files were generated and committed; `.gitattributes` added and the repo renormalized (`git add --renormalize .`) | ✅ |
| 6 | The dead `GameState.ddeok` counter was removed. DDEOK lives only in the Inventory item `ddeok` (currency, one stacked row, not droppable, not selectable) | ✅ |
| 7 | T1 full run: **5809 passed, 0 failed** | ✅ |

---

## 4. 9g-i: the 막걸리 아저씨 and his shop

### 4.1 What was built

| # | Feature | Status |
|---|---|---|
| 1 | The 아저씨 appears in about half of the hikes (`seller.chance` 0.5, seeded). He walks in from the nearest edge (west, east or far) and parks his 수레 on land, away from the lake and the travelers' starts | ✅ |
| 2 | `--debug-kit` forces him present and adds **30 DDEOK** to the kit | ✅ 🟡 amount |
| 3 | Placeholder art: a bright capsule man and a box cart with two cylinder wheels, his name above in Noto Sans KR | ✅ placeholder |
| 4 | Predators don't hurt him and the bear ignores him. Travelers can't walk through the cart | ✅ |
| 5 | **Shop:** Space / cross within 2.0 m opens a panel that pauses the map like the backpack (`picks_allowed()` false, the hidden scene timer stops). Esc / circle closes it. It reuses the backpack list's navigation for P1 and P2. Clicking a row buys one | ✅ |
| 6 | **Stock** (`seller.stock`, placeholders): 막걸리 3, 집게 8, 고무장갑 10, 우산 12 DDEOK, two of each. Buying takes DDEOK from the stacked `ddeok` row; tools go on the ToolBelt with full uses. No selling back | ✅ 🟡 prices |
| 7 | **Barks:** speech bubbles at seeded intervals while a traveler is within 6 m, from `seller.barks` (6 English placeholder lines, `_todo`) | ✅ placeholder |
| 8 | **막걸리** is a new item (`makgeolli`, kind elixir, 막걸리). It heals 1 unit (half a heart) and makes the drinker **dizzy for 20 s**: a sideways drift and, for the controlled traveler, a small camera sway. Controls aren't inverted; grabs and spelling are unaffected. Drinking again refreshes the timer, which pauses with menus and the backpack. It leaves an `empty_bottle` | ✅ |
| 9 | CLAUDE.md: the one-line fix removing the claim that GameState carries DDEOK | ✅ |

### 4.2 Deviations (accepted)

1. **Revive treated every elixir as medicine** and used up 막걸리, which caused 7 failures in the first full run. `revive.gd` now skips elixirs that have an effect, so **막걸리 never revives**.
2. `seller` is a scene feature in `animals.gd`, on by default and off at the start of every test section.
3. The effect lives in the item data (`effect: dizzy`, `leaves_item: empty_bottle`); the dizzy numbers are in `seller.dizzy`.
4. `park.edge_m` is 14, so he parks well inside the map.
5. Space / cross checks the shop after revive and the duck's thank-you, before everything else.
6. The shop's look and repeat timing come from `backpack_hud` data; its own text sits in `seller.shop`.

New scripts: `seller.gd`, `seller_view.gd`, `shop.gd`, `shop_hud.gd`, `dizzy.gd`, `speech_bubble.gd` (all in `scenes/animals/`, with `.uid` files).

---

## 5. 9g-ii: the 멧돼지 wrecks the cart

### 5.1 What was built

| # | Feature | Status |
|---|---|---|
| 1 | **No fallback** (user rule). The boar's gift exists only while the cart is present, parked and not wrecked. Otherwise it gets the normal refusal | ✅ |
| 2 | The boar wants **one 막걸리** | 🟡 placeholder, `_todo` |
| 3 | On give, the 막걸리 is used up. The boar drinks, then charges the cart at 8 m/s and rams it | ✅ |
| 4 | The cart tips over (about 90°, toward −x, away from the man) with a dust puff and a floating "BONK!" label. It stays solid | ✅ placeholder |
| 5 | **Loot rains:** all remaining stock plus `seller.loot.extra` (4 DDEOK), scattered as seeded ground items around the cart. Everything can be picked up, DDEOK included | ✅ 🟡 extra |
| 6 | The 아저씨 laughs (a speech bubble from `seller.laugh` for 4 s, then a 0.5 s fade) and shakes | ✅ placeholder |
| 7 | `seller.state = "wrecked"`: the shop is closed for good this hike, barks stop, and Space near him shows `seller.wrecked_line`. A second give to the boar is refused | ✅ placeholder |
| 8 | Once per hike. The timer, dizzy and backpack pause rules hold during the event | ✅ |
| 9 | `--debug-kit` adds one 막걸리 to the kit | ✅ |

### 5.2 Deviations (accepted)

1. A new plan step type, `ram`, was added.
2. **The boar's plan lives in `gifts.trades`, not `gifts.kinds`.** A kind entry would make `request()` hand out a gift when its need is met, which an existing test forbids.
3. The boar doesn't walk to the traveler. It is held where it stands, then runs at the cart and stops 1.5 m short, so the ram time depends on distance.
4. A cart still walking in gives no plan; it must be parked.
5. Only one trade runs at a time.
6. Space picks up nearby loot before it shows the wrecked line.
7. After the spill, the shop's rows read 0 left.
8. `ground_items.gd` carries DDEOK, so no workaround was needed.

Files changed: `gifts.gd`, `seller.gd`, `shop.gd`, `seller_view.gd`, `gift_fx.gd` (`dust()`), `animals.gd`, `hallasan.json`, `test_runner.gd`. No new scripts.

---

## 6. Tests

| Build | Sections added | Full run |
|---|---|---|
| T1 | (cleanup) | 5809 passed, 0 failed |
| 9g-i | `test_seller9gi_data` (40), `test_seller9gi_scene` (67) | 5916 passed, 7 failed → fixed; later green, confirmed by the user |
| 9g-ii | `test_wreck9gii_data`, `test_wreck9gii_scene` | **5990 passed, 0 failed** |

- `MIN_CHECKS`: 5799 → 5910 (9g-i, set slightly low) → **5984** (9g-ii, correct).
- Changed checks: `test_items_data` (27 items, 막걸리 second); the dev-kit data check (30 DDEOK, then a third kit item for the 막걸리 in `test_gifts9f_data`); the revive order check (reason added).
- A `config_file.cpp` parse error appears at the end of the output. Claude Code says it comes from a settings-test line, not a failed check. ❓ Confirm it was already there before 9g.

---

## 7. Placeholders waiting for content

| Data key | What | Pass |
|---|---|---|
| `seller.barks` | 6 English lines | WRITE (Korean, native review) |
| `seller.laugh` | 1 English line | WRITE |
| `seller.wrecked_line` | 1 English line | WRITE |
| `seller.stock` prices | 3 / 8 / 10 / 12 DDEOK | economy design |
| `seller.loot.extra` | 4 DDEOK | economy design |
| Debug kit DDEOK | 30 | tuning |
| Boar's wanted item | 막걸리 | ❓ confirm |
| Seller and cart art | capsule and box | FRONTEND |
| Item names | spelling hint and slow-time charm lack `name_ko` | Item Names v0.2 |

---

## 8. Open items and debts

1. ❓ **Owed playtests:** the shore toss with a real duck in the water; R2 on a real DualSense; revive during the boar's charge; a boar that is mid-hunt (it gets the normal refusal); a charge that crosses the lake; the look of the tip and dust. Others are in Log G-C §7.
2. 🟡 **A debug flag that forces a boar near the cart.** The debug kit can't guarantee a boar (animals spawn at random; the boar's weight is 5).
3. ❓ `rules.json` holds dead data.
4. ❓ The foraging ending build note (Log G-C).
5. ❓ The dead-end item needs: left alone for now (user).
6. ❓ Backpack capacity and upgrades: waiting for the merchant economy design.
7. 🟡 The bear-ignores-him and not-hurt-by-predators checks are thin in the tests. The playtest passed.
8. The Hangul Hiking Trip music roadmap (Jeju ritual percussion, sparse and diegetic) is committed and frozen. Future DEV work: an irregular-strike scheduler routed to the Music bus.

---

## 9. Next steps

| Order | Area | Remaining | Status |
|---|---|---|---|
| 1 | **WRITE pass** | The 아저씨's Korean barks, laugh line and wrecked line (Jeju or trail-seller voice ❓), flagged for native review. Item Names v0.2 | next |
| 2 | **백록담** | The next scene: CHAT → WRITE → DEV | 🟡 recommended |
| 3 | **FRONTEND art pass** | Rocks first, then characters, animals, the seller and cart, the dropped-item marker | 🟡 |
| 4 | **Start menu** | A placeholder start menu as the main scene first | 🟡 |
| 5 | **Merchant economy** | Buying and selling, prices, backpack capacity | 🟡 |

**Also pending:**
1. Commit this log as `docs/logs/hangul-hiking-trip-phase-0-project-log-g-d.md`.
