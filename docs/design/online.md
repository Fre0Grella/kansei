# Online

**Status:** idea, for after the first release. Direction set by the owner on 2026-12-31.

Live races between people, with leagues to climb.

## Goals and non-goals

- Opponents of similar skill.
- Climbing takes both better driving and better cars.
- Never bots posing as people: better to find no race than a false one.
- Not included in the first release.

## Design

| Rule | Behaviour |
| --- | --- |
| Contact | Cars touch, with the light hits of the career |
| Leagues | Bronze races in class C, Silver in B, Gold in A |
| Moving up | League points, and a car of the next class |
| Opponents | Chosen by league points |

A good driver climbs fast, then meets stronger cars and has to upgrade. A strong car
alone does not help, because each league has its own class.

Proposed, not confirmed yet: monthly seasons with a small step down and prizes; the
number of players online always shown; races with friends by code; ranked races at set
hours while players are few.

### Connection

```mermaid
flowchart LR
  A[Phone] <-->|race| R[Relay]
  R <-->|race| B[Phone]
  A -->|find a race, results| S[Small server]
  B --> S
```

- Peer to peer, with a relay when phones cannot reach each other.
- Proposed: always through the relay, so that players do not see each other's IP address.
- **Rollback** is the first candidate: the game predicts the others' inputs and, when wrong,
  goes back and computes again. It suits hits between cars. Research it before starting.
- Rollback needs to save, restore and repeat the state of all cars. [Driving](driving.md)
  already keeps it apart from the scene: keep it so.
- With no referee cheating is easier. Proposed: phones compare results, the server checks
  the doubtful ones.

### Costs

| Item | Value |
| --- | --- |
| Cloudflare relay | [1,000 GB a month free, then 0.05 USD per GB](https://developers.cloudflare.com/realtime/sfu/platform/pricing/) |
| One race of four, all through the relay | About 5 MB, estimated: over 100,000 races a month for free |
| Finding races, leaderboards | Cloudflare also has a [free plan](https://developers.cloudflare.com/durable-objects/platform/pricing) with daily limits |

Godot needs an [extra plugin for WebRTC](https://docs.godotengine.org/en/4.8/tutorials/networking/webrtc.html) on Android: try it early on the phone.

## Alternatives

- **Racing recorded ghosts:** that is the [weekly challenge](challenge.md).
- **Dedicated race servers:** safer against cheating, but a fixed cost.
- **Filling empty races with bots:** rejected by the owner as dishonest.

## Testing

- Two phones with added delay and lost packets: hits look the same on both.
- Cost in time of repeating the last steps for all cars on the reference phone.

## Open questions

1. Which netcode is best for racing games with contact?
2. How many players in a race?
