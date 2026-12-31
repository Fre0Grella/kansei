# Shop

**Status:** draft, waiting for approval. Model decided with the owner on 2026-12-31;
prices are guesses to be tested with a fake shop.

Covers the running costs without selling victories. Profit is not the main goal.

## Goals and non-goals

- A player who never pays can get everything; one who pays gets there sooner.
- Nothing interrupts the game.
- Prices are clear in euros.
- Not included: paid chests, subscriptions, a second currency.

## Design

One currency, **coins**: earned by playing or bought.

| Coins buy | Limit |
| --- | --- |
| [Upgrades](progression.md#upgrades) | None |
| [Pieces](progression.md#pieces) of a chosen car | A few a day, so money does not unlock a car at once |
| [Paint and rims](livery.md) | None |

| Price rule | Value |
| --- | --- |
| Rate | 1 EUR = 1,000 coins, about 1.5 h of play in class C |
| Amount | The player chooses how much to spend: no leftovers, no bonus for spending more |
| Display | Every price in coins also shows euros |
| Later classes | Races pay more at the same rate, so money saves less and less time |
| Monthly limit | Proposed: 50 EUR |

The number of coins is only a scale; what counts is the time behind a price. Saving an
hour costs about 0.65 EUR here, against roughly 0.10 EUR for an hour of *waiting* in
Clash of Clans and 3.50 EUR in a common example for developers.

### Rewarded videos

The only advertising. The player asks for it, and it never appears by itself.

- After a race outside the first three: watch a video to get a chest anyway.
- Proposed: a smaller chest, at most three a day, so that winning still matters.
- No "remove ads" purchase: there is nothing to remove, and paying to get these chests
  without the video would make them paid chests.

### Costs and income

| Item | Amount |
| --- | --- |
| Google Play registration | 25 USD, once |
| Apple, only if an iOS version follows | About 99 USD a year, and a Mac to build it |
| Store fee on purchases | About 15% in Europe |
| Servers | Expected to fit in free plans at first, see [Online](online.md#costs) |

Rough estimate: 100 videos a day bring about 15 EUR a month.

## Rules to respect

Collected on 2026-12-31 mostly from articles and search summaries, not from the full
official texts. **Check the originals before release.** This is not legal advice.

| Topic | Rule | Effect here |
| --- | --- | --- |
| Bought coins | EU consumer authorities ask for prices in euros, no forced leftovers, no mix of currencies, and a refund of unspent coins within 14 days ([summary](https://www.reedsmith.com/articles/qas-on-the-eu-consumer-protection-authorities-joint-guidance-paper/)). Principles, not a law | One currency, free amount, refunds |
| Payments | Google Play Billing only; coins stay in the game ([policy](https://support.google.com/googleplay/android-developer/answer/9858738?hl=en)) | No other payment |
| Paid random items | Odds shown before buying (Google), age 16 or more ([PEGI](https://www.reedsmith.com/articles/pegi-launches-interactive-risk-categories-overhauls-age-ratings-for-loot-boxes-in-game-spending-and-communication-features/)), declared illegal in Belgium in 2018. PEGI counts items paid with a currency that can be bought | Chests never cost coins or money |
| Limited offers | May raise the PEGI age to 12 | Expected because of the daily limit on pieces |
| Rewarded videos | A clear yes each time, and the odds of random rewards shown first ([AdMob](https://support.google.com/admob/answer/7313578)); privacy consent in Europe | Odds table and consent screen |
| Video chests and PEGI | Not found. Our reading: a video is not a purchase | Ask before release |

## Alternatives

- **Selling cars and pieces directly in euros:** fewer rules, but small amounts are awkward.
- **Ads between races:** intrusive.
- **Paid chests:** attractive, but bring all the rules above.
- **Two currencies:** harder to understand, and discouraged in Europe.

## Testing

- No path from coins or money to a chest.
- The euro price always matches the coin price.
- Fake shop with friends: what they would have bought, and when.

## Open questions

1. Is the rate right? Decide after measuring real coins per hour.
2. Are the monthly limit and the limits on videos approved?
3. How is the income declared? Ask an accountant before the first sale.
