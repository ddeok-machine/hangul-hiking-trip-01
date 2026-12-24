# Hangul Hiking Trip: Hallasan — Camp Voice Lines v0.1

*24 December 2026 · Production doc (versioned) · Script and recording sheet*
*Parent documents: Hallasan Camp Cooking Scene Roadmap §7.3, §17; Hallasan Camp Notes v0.1 §2; Log G-E §2 (the 아저씨's voice and subtitle rules); WRITE session of 24 Dec 2026 (for Log G-F)*
*Dev team: 니가 한국어 못해 (NHMH)*

> **Markers:** ✅ DECIDED · 🟡 SUGGESTED · ❓ OPEN · 🔍 VERIFY

---

## 0. Rules these lines follow

| # | Rule | Status |
|---|---|---|
| 1 | The drunk 아줌마 speaks **Korean only**, fast, loud and emotional, as if the travelers understand every word (the roadmap's running gag) | ✅ |
| 2 | **Subtitles show stage directions only, never her words.** The recipe is read from her scrap (Camp Notes v0.1 §2), not heard | ✅ |
| 3 | Her performance follows her scrap step by step, so the two match | ✅ |
| 4 | **Speech level:** 반말 throughout, the way an 아줌마 talks to young strangers. She calls them 학생들, Nestor 총각, and herself 이모 | 🟡 |
| 5 | **Standard (Seoul) speech, no dialect.** She is a 산악회 member from the mainland, a contrast with the 아저씨's Jeju dialect | 🟡 |
| 6 | No new gore. "팔이 빠져도" is an idiom about stirring, not an event (roadmap §10) | ✅ |
| 7 | Dialogue must sound real, not "just a game" (Log G-E §1 #7) | ✅ |

---

## 1. When she plays

| Item | Value | Status |
|---|---|---|
| Trigger | Once per run, shortly after the fire is first lit | 🟡 (roadmap §18 #5) |
| Where | She staggers in from the dark and sits between the travelers | 🟡 |
| Length | About 60–75 s for lines 01–13 | 🟡 estimate |
| Skippable | ❓ (DEV: likely yes, with the scrap still handed over) | ❓ |
| Exit | One of two endings, chosen at random: **A** she wanders off calling for her hiking club; **B** she falls asleep and the scrap drops | 🟡 |
| Korean-language mode | Stage directions shown in Korean (column 한글 subtitle) | 🟡 |

---

## 2. Script

The "Meaning" column is for the team only and is never shown in the game.

### 2.1 Arrival

| Id | Korean (spoken) | Subtitle (en) | Subtitle (한글) | Meaning (not shown) | Delivery |
|---|---|---|---|---|---|
| `camp_ajumma_01` | 어머, 어머! 여기 불 피웠네? 아이고, 따뜻해라~ | *[stumbles into the firelight, delighted]* | *[비틀거리며 불빛 속으로 들어온다, 신이 났다]* | Oh my, oh my! You've got a fire going? Oh, how warm! | Loud, bright, slurred |
| `camp_ajumma_02` | 학생들, 나 좀 앉자. 딱 오 분만. 진짜 오 분만. | *[sits down hard between them without asking]* | *[묻지도 않고 둘 사이에 털썩 앉는다]* | Kids, let me sit. Just five minutes. Really, five minutes. | Already settling in |
| `camp_ajumma_03` | 어머, 총각 잘생겼다. 어디서 왔어? …대답 안 해도 돼. 다 알아. | *[squints at Nestor far too closely]* | *[네스토르를 너무 가까이서 빤히 본다]* | Oh, young man, you're handsome. Where are you from? …You don't have to answer. I know everything. | Flirty, then knowing |
| `camp_ajumma_04` | 이게 뭐야, 도토리야? 도토리 있으면 묵을 쒀야지! 이리 줘 봐, 이모가 알려 줄게. | *[spots the acorns and lights up]* | *[도토리를 보고 눈이 반짝인다]* | What's this, acorns? If you've got acorns you make 묵! Give it here, auntie will show you. | Sudden purpose |

### 2.2 The recipe (matches her scrap)

| Id | Korean (spoken) | Subtitle (en) | Subtitle (한글) | Meaning (not shown) | Delivery |
|---|---|---|---|---|---|
| `camp_ajumma_05` | 자, 잘 들어. 먼저 껍질을 까. 그리고 돌로 막 빻아! 세게! 미운 사람 생각하면서! | *[mimes smashing something with real hatred]* | *[진심으로 증오하며 뭔가를 내리치는 시늉을 한다]* | Now listen. First peel them. Then smash them with a rock! Hard! Thinking of someone you hate! | Teacher voice, then rage |
| `camp_ajumma_06` | 그다음에 물에 담가. 떫은 물이 빠질 때까지. 우리 엄마는 사흘을 담갔어, 사흘! | *[holds up four fingers, then corrects it to three]* | *[손가락 네 개를 펴더니 세 개로 고친다]* | Then soak them in water, until the bitter water comes out. My mom soaked them three days, three days! | Insistent |
| `camp_ajumma_07` | 근데 급하면? 뜨거운 돌을 퐁당! 넣어. 엄마한테는 비밀이다? | *[puts a finger to her lips, then to Fernanda's]* | *[자기 입술에 손가락을 댔다가 페르난다 입술에도 댄다]* | But if you're in a hurry? Drop a hot stone in, plop! Keep it a secret from mom, okay? | Conspiratorial whisper |
| `camp_ajumma_08` | 그리고 냄비에 붓고 저어. 한 방향으로만! 반대로 저으면 묵이 안 돼. 절대 안 돼! | *[stirs the air furiously, always the same way]* | *[허공을 미친 듯이, 늘 같은 방향으로 젓는다]* | Then pour it in the pot and stir. One direction only! Stir the other way and it won't set. Never! | Building, very loud |
| `camp_ajumma_09` | 우리 엄마가 그랬어… 묵은 정성이라고… 팔이 빠져도 젓는 거라고… | *[her voice cracks]* | *[목소리가 갈라진다]* | My mom said… 묵 is all about devotion… you keep stirring even if your arm falls off… | Sudden softness, tears coming |
| `camp_ajumma_10` | 걸쭉하고 반들반들해지면 불에서 내려. 식혀. 그럼 끝이야. | *[suddenly calm and precise, like a TV cooking show]* | *[갑자기 요리 프로그램 진행자처럼 차분하고 정확해진다]* | When it's thick and glossy, take it off the fire. Let it cool. Then you're done. | Crisp, professional, sober for one line |
| `camp_ajumma_11` | 간장? 없으면 말아. 울면서 먹으면 짭짤해. 내가 해 봐서 알아. | *[laughs, then starts crying]* | *[웃다가 울기 시작한다]* | Soy sauce? If you don't have it, forget it. Eat it crying and it's salty enough. I've tried it, I know. | Laugh breaking into a sob |
| `camp_ajumma_12` | 엄마… 보고 싶다… 엄마아… | *[sobs into Nestor's shoulder]* | *[네스토르 어깨에 얼굴을 묻고 흐느낀다]* | Mom… I miss you… Moooom… | Full, ugly crying |

### 2.3 The scrap and the exit

| Id | Korean (spoken) | Subtitle (en) | Subtitle (한글) | Meaning (not shown) | Delivery |
|---|---|---|---|---|---|
| `camp_ajumma_13` | 이거 가져. 내가 다 써 놨어. 우리 엄마 묵이야. 잃어버리지 마! | *[presses a greasy, folded scrap into Fernanda's hands]* | *[기름얼룩진 쪽지를 페르난다 손에 꾹 쥐여 준다]* | Take this. I wrote it all down. It's my mom's 묵. Don't lose it! | Fierce, sniffling |
| `camp_ajumma_14a` | 우리 산악회 사람들 어디 갔지…? 회장님! 회장니임! | *[staggers off into the dark, calling for her hiking club]* | *[산악회를 부르며 어둠 속으로 비틀비틀 사라진다]* | Where did my hiking club go…? President! Presideeent! | Wandering, calling, fading out |
| `camp_ajumma_14b` | …오 분만… 진짜… 오 분… | *[falls asleep sitting up, then tips over. The scrap slides out of her hand]* | *[앉은 채로 잠들었다가 옆으로 쓰러진다. 쪽지가 손에서 미끄러진다]* | …Five minutes… really… five… | Drifting into a snore |

- Exit **A** plays 13 then 14a. Exit **B** plays 14b in place of 13, and the scrap drops on the ground to be picked up. 🟡 In exit B she stays asleep by the fire for the rest of the scene ❓ (DEV and FRONTEND).
- 🟡 Fernanda is the Korean spelling 페르난다 and Nestor is 네스토르 in the 한글 subtitles 🔍 (no Korean spelling of their names is recorded in the logs yet).

---

## 3. Recording sheet

| File | Line | Take notes |
|---|---|---|
| `camp_ajumma_01.ogg` | 01 | |
| `camp_ajumma_02.ogg` | 02 | |
| `camp_ajumma_03.ogg` | 03 | |
| `camp_ajumma_04.ogg` | 04 | |
| `camp_ajumma_05.ogg` | 05 | |
| `camp_ajumma_06.ogg` | 06 | |
| `camp_ajumma_07.ogg` | 07 | |
| `camp_ajumma_08.ogg` | 08 | |
| `camp_ajumma_09.ogg` | 09 | |
| `camp_ajumma_10.ogg` | 10 | |
| `camp_ajumma_11.ogg` | 11 | |
| `camp_ajumma_12.ogg` | 12 | |
| `camp_ajumma_13.ogg` | 13 | |
| `camp_ajumma_14a.ogg` | 14a | |
| `camp_ajumma_14b.ogg` | 14b | |

**Format**
- **Record** masters as **WAV, mono, 48 kHz, 24-bit**. Keep them outside the game folder or in a masters folder that is not exported.
- **Export** each line as **Ogg Vorbis (`.ogg`), mono**, for the game. Godot imports Ogg directly, and it is small and fine for voice.
- **One line per file**, with about 0.2 s of silence at each end. Trim breaths only where they get in the way; drunk breathing is part of the character.
- **Match the loudness** of all lines so none jumps out. 🟡 A loudness target can be set in the SFX and audio session.
- **Folder** 🟡: `assets/audio/voice/hallasan/camp/` (DEV confirms the repo's audio layout).
- **Bus:** voice plays on a voice or SFX bus, never Music (Log G-B §6, C2: every new sound must be routed) 🟡.

**Performance**
- Fast and confident when she teaches; ragged when she cries. The switch between them is the joke.
- Line 10 is the one sober line. Play it completely straight.
- Overlapping laughter, sniffs and hiccups between lines are welcome. Record a few spares (`camp_ajumma_hic_01.ogg` …) if they come naturally 🟡.

---

## 4. Checks

| Check | Result | Status |
|---|---|---|
| Matches her scrap | Peel, smash with a rock, soak until no longer bitter (mom: three days), hot stones if in a hurry, stir one direction only, off the fire when thick and glossy, cool, soy sauce optional, crying (Camp Notes v0.1 §2) | ✅ |
| Speech level and 호칭 | 반말; 학생들, 총각, 이모 | ✅ |
| Spelling and spacing | 담갔어 (담그다), 말아 (말다), 알려 줄게 (spaced auxiliary, also allowed joined), 쥐여 준다 | ✅ |
| Stirring in one direction | A real tradition for 묵 (roadmap §20); "it won't set" is her mother's claim | ✅ |
| Subtitles never give the recipe | Stage directions only | ✅ |
| Gore | None new; the idiom only | ✅ |
| Originality and content lines | Original text | ✅ |
| Korean spellings of Nestor and Fernanda | 네스토르, 페르난다 | 🔍 |

---

## 5. Open

1. ❓ Skippable or not.
2. 🟡 Exit A, exit B, or both at random.
3. ❓ If she falls asleep (exit B), does she stay by the fire, and does the helicopter see her?
4. 🟡 Korean-mode subtitles: stage directions in Korean (as written), or her actual words.
5. Other spoken lines still owed elsewhere: the partner's seated lines and Nestor's excuse, Fernanda's completion line, and the PA announcement before the nuke (roadmap §17).
