# Launch plan and Season 1: Pet Universe: Crystal Depths

Design spec batch 3 (2026-12-07). Covers the soft launch, the targets that
decide whether to scale up, the tuning loop, codes, community, the weekly
live-ops routine, and the full Season 1 reward track. Systems are in
[design-spec.md](design-spec.md), content in [game1-crystal-depths.md](game1-crystal-depths.md).

## 1. Targets (what "good" looks like)

Benchmarks from GameAnalytics (500+ Roblox games with 1M+ MAU, Aug 2025-Jul 2026):
median D1 10.3%, D7 1.6%, D30 0.5%; top 1% D1 22.2%, D7 9.1%, D30 4.7%.
Median session 9.8 min (top 5%: 16.6 min). 3.8% of players spend anything.
Median ARPPU $0.70, top 10% $2.33.
([report summary](https://gamedevreports.substack.com/p/gameanalytics-key-roblox-and-roblox))

Our gates. Measure them on organic players, since ad players don't count for
Roblox's recommendations:

| Metric | Fix-it line | Scale-up line (summer push) |
|---|---|---|
| D1 retention | < 12% | ≥ 18% |
| D7 retention | < 3% | ≥ 6% |
| Avg session length | < 10 min | ≥ 18 min |
| First-session bounce (leave in < 1 min) | > 25% | ≤ 12% |
| Payer conversion | < 2% | ≥ 4% |
| Onboarding funnel, step-to-step drop | any step > 15% | every step < 8% |

Rule from Roblox's own guidance: fix retention before monetization. Don't
tune prices until D1 and D7 clear the fix-it line.

## 2. Pre-launch checklist (late Dec to mid Jan)

**Experience settings**
- [ ] Name: Pet Universe: Crystal Depths. Description: one-line hook + what you do + update day ("New pets every Saturday!").
- [ ] Genre and tags accurate (Simulator). Complete the content maturity questionnaire.
- [ ] Icon + 3 thumbnails uploaded (game1 spec §1); thumbnail A/B test set up with 2 variants.
- [ ] Short gameplay video on the page that shows the real first 2 minutes.
- [ ] Automatic translation on. Server size 20. Private servers at 100 R$ (free private servers are fine for testing only).
- [ ] Every game pass and developer product created and its id pasted into `Monetization.luau`.
- [ ] Roblox group created, experience owned by the group, `groupId` set in config.
- [ ] All boxes in `COMPLIANCE.md` checked.

**Testing**
- [ ] Team Test with 10+ real players (friends) for at least 30 min: no errors in the server log, no data loss on rejoin.
- [ ] Phone (small Android), iPhone, tablet and PC each play the first 10 minutes.
- [ ] Data loss drill: kick mid-hatch, shut down the server mid-purchase, rejoin. Nothing lost or duplicated.
- [ ] Balance test (design-spec §16) passes against the Crystal Depths numbers.

**Launch event**
- [ ] Create the "Frostvein Opening" Experience Event 7 days early, with a unique event thumbnail and "RSVP for a free Luck Potion at launch" in the description.

## 3. Soft launch (mid-January 2027, ~4 weeks)

| Week | Do | Watch |
|---|---|---|
| 0 (private) | Friends and family only, private or invite links | Errors, data issues, confusion points |
| 1 (public, no ads) | Open to public; launch event live; codes posted | Funnel drop-offs, bounce, D1 |
| 2 | Fix the worst funnel step. Start a small Ads Manager **Plays** campaign, audience New Players, daily cap you're comfortable losing | Cost per play (CPP), D1 of ad players vs organic |
| 3 | Tune first-area time, egg prices, quest difficulty. First weekly drop. | D7, session length |
| 4 | Decide: keep tuning (below fix-it lines), or plan the summer push (above scale-up lines) | All of section 1 |

**Ads notes** (from Roblox's Ads Manager docs): campaigns run as sponsored tiles on Home and in search; objective "Plays" is the one for early traffic and can help a game get considered for recommendations; give a campaign 24 h to learn and up to 48 h for numbers to appear; judge retention in the "Recent" users view, not "All Users"; games that aren't unique can get no ad delivery at all. Use up to 10 16:9 ad thumbnails and the launch data to give ad players the same onboarding.
([Ads Manager docs](https://create.roblox.com/docs/production/promotion/ads-manager))

## 4. Tuning loop (every week)

1. Open Creator Analytics: retention (Recent users), funnel, economy, monetization.
2. Funnel: find the step with the biggest drop. That's this week's fix. Common fixes: shorten text, move the arrow, make the reward bigger, remove a click.
3. Economy (`LogEconomyEvent`): if Gems or shards pile up unspent, add a sink or lower the source. If players run out of coins before the next egg, lower the egg price or raise breakable rewards.
4. Hatch logs: confirm real rarity rates match displayed odds (±5% over 100k hatches).
5. Change **one** balance thing per week where possible so you can tell what worked.
6. Write the change and the result in `docs/CHANGELOG.md`.

## 5. Codes

```luau
export type CodeDef = {
	code: string, -- stored uppercase; input is trimmed and uppercased
	rewards: SeasonReward, -- reuse the reward shape
	startsAt: number?, expiresAt: number?,
	minLevelArea: number?, -- e.g. 2 = must have unlocked layer 2 (stops alt farming)
}
-- add to GameConfig: codes: { CodeDef }
-- profile: redeemedCodes: { [string]: boolean }
```
- Server-only redemption, once per profile, 5 attempts per minute per player (stops guessing).
- Schedule: LAUNCH at launch; one per like milestone (1K, 5K, 10K, 25K, 50K, 100K likes); one per weekly update (expires after 2 weeks); one per event.
- Rewards are potions, Gems and Trait Shards. Never pets (keeps pets earned and valuable).
- Post codes in the experience description, the group shout, and the event page.

## 6. Community

- **Roblox group (primary):** +10% luck in game for members. Group shout on each update. Group Events tab shows our Experience Events automatically.
- **Experience Events:** one per update and event, created a week early. Update announcements: 60 characters, at most once per 3 days, so save them for real updates ("New layer: Sunken Ruins + 6 pets!").
- **Discord (optional, later):** only once there's someone to moderate it. Link it only through the experience's social links, which Roblox shows to eligible users. Never put off-platform links inside the game.
- **Creators:** after soft-launch tuning, give small Roblox YouTubers early access to each big update and a creator code for their audience.

## 7. Weekly live-ops routine

| Day (US Eastern) | Task |
|---|---|
| Mon | Review analytics (section 4). Pick this week's fix and drop content. |
| Tue-Wed | Build the drop (config + models). Write the code. |
| Thu | Team test on a private server. |
| Fri | Publish to a test place, final check. Create next week's Experience Event. |
| Sat 9 AM | Publish the update. Update title tag. Post code. Announcement if 3+ days since last. |
| Sat 12 PM | Luck Storm (design-spec §7d) brings everyone in at once. |
| Sun | Watch errors and feedback; hotfix only if broken. |

## 8. Season 1: "Deep Dig" (launch to ~6 weeks)

Season pet: **Drill Pup**, a pup with a crystal-tipped drill nose. Epic at premium tier 1, Golden at tier 30, **Huge** at tier 40. Never sold again after the season.

Pricing (design-spec §9): premium 399 R$, tier skips 49 R$ (1) / 399 R$ (10). 1,000 XP per tier.

Gem pack baseline, so season value is easy to judge: 49 R$ = 250 Gems, 199 R$ = 1,100, 499 R$ = 3,000, 999 R$ = 6,500.
The free track totals about 1,480 Gems. Premium adds about 4,100 Gems (worth about 700 R$ on its own), plus the pets, potions and cosmetics.

| Tier | Free | Premium |
|---|---|---|
| 1 | 40 Gems | Season pet: Drill Pup (Epic) |
| 2 | Trait Shards ×25 | 150 Gems |
| 3 | Luck Potion ×2 | Luck Potion ×3 + Trait Shards ×40 |
| 4 | 40 Gems | 150 Gems |
| 5 | Trait Shards ×25 | Luck Potion ×3 + Trait Shards ×40 |
| 6 | Luck Potion ×2 | 150 Gems |
| 7 | 40 Gems | Luck Potion ×3 + Trait Shards ×40 |
| 8 | Trait Shards ×25 | 150 Gems |
| 9 | Luck Potion ×2 | Luck Potion ×3 + Trait Shards ×40 |
| 10 | Epic pet: Tunnel Ferret | Shiny Potion ×3 + 300 Gems |
| 11 | Trait Shards ×25 | Luck Potion ×3 + Trait Shards ×40 |
| 12 | Luck Potion ×2 | 150 Gems |
| 13 | 40 Gems | Luck Potion ×3 + Trait Shards ×40 |
| 14 | Trait Shards ×25 | 150 Gems |
| 15 | Luck Potion ×2 | Luck Potion ×3 + Trait Shards ×40 |
| 16 | 40 Gems | 150 Gems |
| 17 | Trait Shards ×25 | Luck Potion ×3 + Trait Shards ×40 |
| 18 | Luck Potion ×2 | 150 Gems |
| 19 | 40 Gems | Luck Potion ×3 + Trait Shards ×40 |
| 20 | Shiny Potion ×2 + 200 Gems | Egg skin: Drill Egg (cosmetic) + 400 Gems |
| 21 | Luck Potion ×2 | Luck Potion ×3 + Trait Shards ×40 |
| 22 | 40 Gems | 150 Gems |
| 23 | Trait Shards ×25 | Luck Potion ×3 + Trait Shards ×40 |
| 24 | Luck Potion ×2 | 150 Gems |
| 25 | 40 Gems | Server Luck ×1 |
| 26 | Trait Shards ×25 | 150 Gems |
| 27 | Luck Potion ×2 | Luck Potion ×3 + Trait Shards ×40 |
| 28 | 40 Gems | 150 Gems |
| 29 | Trait Shards ×25 | Luck Potion ×3 + Trait Shards ×40 |
| 30 | Title "Deep Digger" + 300 Gems | Title "Core Breaker" + Golden Drill Pup |
| 31 | 40 Gems | Luck Potion ×3 + Trait Shards ×40 |
| 32 | Trait Shards ×25 | 150 Gems |
| 33 | Luck Potion ×2 | Luck Potion ×3 + Trait Shards ×40 |
| 34 | 40 Gems | 150 Gems |
| 35 | Trait Shards ×25 | Shiny Potion ×5 |
| 36 | Luck Potion ×2 | 150 Gems |
| 37 | 40 Gems | Luck Potion ×3 + Trait Shards ×40 |
| 38 | Trait Shards ×25 | 150 Gems |
| 39 | Luck Potion ×2 | Luck Potion ×3 + Trait Shards ×40 |
| 40 | Season badge + Luck Potion ×5 + 500 Gems | **Huge Drill Pup** + 1,000 Gems |

`Tunnel Ferret` (free tier 10) is a new Epic, Layer 1-2 power level, model: a ferret wearing a tiny miner's helmet with a teal lamp.

**Acceptance criteria:** a player doing all dailies 5 days a week plus weeklies reaches tier 40 in about 5 weeks (design-spec §9 XP numbers); the balance test should simulate this too.
