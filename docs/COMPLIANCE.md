# Compliance checklist

Goal: nothing in this repo, or in a place built from it, should put the
owner's Roblox account or experience at risk. Check every box before a game
goes public, and re-check on every PR that touches purchases, rewards, chat,
text or assets. `scripts/compliance-check.sh` automates the parts a script
can catch, and runs in CI and in `scripts/build.sh`.

This is a working checklist, not legal advice. Roblox's rules change; re-read
the linked pages before each launch.

## 1. Code and assets (automated where marked)

- [x] No `loadstring`, `getfenv`/`setfenv`, or obfuscated code *(script)*
- [x] No `require(<asset id>)`: all code lives in this repo and is built by Rojo *(script)*
- [x] No `HttpService`: no off-platform requests, no data sent anywhere *(script)*
- [x] No committed `.rbxm`/`.rbxmx`/`.rbxl(x)` files, which could hide scripts *(script)*
- [x] Every `rbxassetid` is listed in `scripts/asset-allowlist.txt`, and only
      assets the owner uploaded (or Roblox's own) go there *(script)*
- [x] No Toolbox free models, plugins or scripts. The map is plain Parts built
      by `Server/Systems/World`; it has no meshes, decals, sounds or audio
- [ ] Only install the Rojo Studio plugin with `rojo plugin install` or from
      the Rojo GitHub releases, never from a Toolbox copy
- [ ] Game Settings > Security: HTTP Requests **off**, Third Party Sales
      **off**, Third Party Teleports **off**

## 2. Names, art and likeness

- [x] Game, pet, egg, area, boss and product names are generic words
      (audited: Meadow, Crystal Caves, Bunny, Ember Pup, Luck Potion, etc.)
- [ ] No names, logos, characters, music, sounds or look of other games,
      brands, films, shows, YouTubers or real people, in the game, thumbnail,
      icon, description or update logs
- [ ] Every model, image and sound is made by the owner (e.g. Meshy output the
      owner generated) or licensed for this use; keep the source files
- [ ] Thumbnails and icons show real gameplay; no fake Robux, fake rewards or
      clickbait the game doesn't have

## 3. Paid random items (eggs, luck boosts)

Roblox counts all of these as paid random items: anything random bought with
Robux, anything random bought with a currency that can be bought with Robux,
and paid probability modifiers (luck boosts, pity boosts, shiny/huge boosts).

- [ ] Before a purchase, show **every** outcome with its odds as percentages
      that total 100% (round to 4+ digits after the first nonzero digit, with a
      "rounded" note). Long lists open from a button labelled "Odds" or
      "Details", not a bare (i) icon
- [ ] Before buying a luck item (Lucky, Super Lucky, Shiny Hunter, Huge
      Hunter, Luck Potion, Shiny Potion, Server Luck), show its numerical
      effect; while it is active, show the boosted odds on the egg
- [ ] Check `PolicyService:GetPolicyInfoForPlayerAsync().ArePaidRandomItemsRestricted`
      on join. If true, hide or block every paid random item for that player
      (Robux eggs and paid luck items), with a plain message
- [ ] Keep Coins **not** purchasable with Robux (no coin packs, no coins in
      the Starter Pack). If that ever changes, every Coin egg becomes a paid
      random item and needs the two rules above
- [ ] Odds shown are generated from the same config the server rolls with
      (`Games/<Game>/Eggs.luau`), so they can never drift apart
- [ ] Trading (later): honour `IsPaidItemTradingAllowed`

## 4. Purchases and prompts

- [ ] Purchases only through `MarketplaceService` prompts, verified on the
      server (`ProcessReceipt` idempotent, game passes checked with
      `UserOwnsGamePassAsync`)
- [ ] No off-platform payment, donation or social links, and no "pay me
      outside Roblox" offers *(script catches common ones)*
- [ ] Prompts say exactly what the player gets. No fake timers, fake "last
      chance", fake discounts, or buttons that look like free rewards but open
      a Robux prompt
- [ ] No "free Robux", Robux generators, or rewards that imitate Robux *(script)*
- [ ] No pay-to-unlock areas (already a project rule) and no paid gambling
      mechanics (betting currency on chance outcomes against other players)

## 5. Rewards, social and data

- [ ] No rewards for liking, favoriting, following, or joining off-platform
      communities. Group luck (`social.groupId`) stays at `0` unless the owner
      has re-checked the current rules
- [ ] Friend luck only counts friends already in the server; no rewards for
      spamming invites
- [ ] No collection of personal data: no asking for age, location, real
      names, contact info, or social handles. All player text goes through
      `TextService` filtering; usernames shown as Roblox provides them
- [ ] No in-game ad-watching loops tied to rewards (Roblox Kids and Select
      rules, Aug 2026)

## 6. Publishing

- [ ] Keep the experience **Private** while testing. Testing in Studio and in
      a private place needs no fee or review
- [ ] Owner account has 2-step verification on
- [ ] Before going public: complete the Content Ratings Questionnaire in
      Creator Dashboard > Publish settings. Answer **yes** to digital purchases
      and to chance-based purchases (luck boosts and any Robux eggs). This game
      is expected to rate Minimal or Mild
- [ ] To reach players under 16 (Roblox Kids and Select), meet the publishing
      requirements: age verification, 2-step verification, the fee or
      subscription, and the evaluation period

## Audit of this repo (Dec 7 2026)

| Area | Result |
| --- | --- |
| Code and assets | Pass. Script check clean; no assets, models or HTTP |
| Names | Pass. All names generic |
| Map | Pass. Parts only, built from config |
| Paid random items | **Open.** Config has paid luck items (`Monetization.luau`). The odds UI, luck disclosure and PolicyService gate are step 2/3 work in the framework branch; the game must not go public until they ship |
| Purchases | Open. No purchase code yet (step 2) |
| Group luck | OK as configured (`groupId = 0`); see section 5 before enabling |
| Server Luck product | OK. Announcing the buyer's Roblox display name is fine; no other data |

## Sources

- [Paid random items policy](https://create.roblox.com/docs/production/monetization/paid-random-items)
- [Content maturity and the questionnaire](https://create.roblox.com/docs/production/promotion/content-maturity)
- [Roblox Kids and Select publishing requirements](https://create.roblox.com/docs/production/publishing/kids-and-select)
- [Roblox Community Standards](https://en.help.roblox.com/hc/en-us/articles/203313410) and [Terms of Use](https://en.help.roblox.com/hc/en-us/articles/115004647846)
