# Storage

**Status:** draft, waiting for approval. All rules here are proposals: the owner has not
answered yet.

Keeps progress safe and asks for an account only when it is needed.

## Goals and non-goals

- The first race starts without any form.
- The career works without a connection.
- Bought coins survive a lost phone.
- Not included: real names or contacts.

## Design

| Moment | Behaviour |
| --- | --- |
| First launch | Plays as a guest; everything is saved on the phone |
| Career | No connection needed |
| Weekly challenge, online, sharing liveries | Google sign-in |
| First purchase | Google sign-in, so that coins can be restored |

| Data | Kept |
| --- | --- |
| Settings, best laps | On the phone |
| Cars, pieces, upgrades, coins, liveries | On the phone, and on the server after sign-in |
| Nickname, challenge times, ghosts, shared liveries | On the server |

| Trust | Rule |
| --- | --- |
| Playing alone | The phone is trusted |
| Bought coins, challenge, online | The server decides |

The player can delete the account and its data from the game.

## Alternatives

- **Sign-in at first launch:** simpler for us, but every screen before the first race loses
  players.

## Testing

- Guest progress survives sign-in and a change of phone.
- Two phones with different progress: nothing bought is lost.
- An interrupted save never damages the previous one.

## Open questions

1. Is sign-in only for purchases and leaderboards approved?
2. Which service holds accounts and progress?
