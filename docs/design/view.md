# View

**Status:** draft, waiting for approval. Tried in `game/sandbox/`.

What the player sees and touches: natural colours and light on low-poly shapes, a
close camera and controls that almost disappear.

## Goals and non-goals

- Real-world colours on simple, clean shapes. Only the colours are realistic: no textures.
- Shapes read from surface shading alone, before cast shadows.
- The world feels alive next to the road, not only far away.
- Not included: sound, copies of another game's assets.

## Style

| Element | Rule |
| --- | --- |
| Colour | Muted, taken from nature: olive and dry grass, grey asphalt, ochre trees. Nothing saturated, car paint included |
| Patterns | None for decoration. Variation needs a cause: dry grass, darker asphalt where cars drive |
| Light | High warm sun from the far right of the screen, as in the reference videos: short shadows fall towards the viewer. Bluish fill light, so shadows are never black |
| Materials | Everything matte except car paint, glass and rims, which mirror the sky |
| Road | Two flat greys, clean lines, kerbs only in corners |
| Particles | Smoke, boost flame and landing dust are lumps with flat faces that shrink away; smoke and dust start solid and fade out, smoke up to about twice as fast when cars are close together; dirt, sparks, leaves and lap confetti are small scraps |
| Roofs and tops | Carry the detail, because the camera looks down |
| Tyre marks | Stay dark for 3 s, then fade until 9 s |
| Triangles | Car body 700 to 1,500, wheel 666: lighter models were tried and looked poor; tree under 350, building under 500 |

## Camera

Fixed direction, 53 degrees down, 56 m away: far enough to see
the surroundings and the road ahead (47 m was too close, 76 m too far). It moves ahead of the car
by 0.26 s of travel across the screen and 0.16 s up and down.

## Controls

- Four touch zones as in the prototype: steering at the bottom, nitro above it, on
  both sides.
- Arrows and N buttons at 25% opacity that light up when touched. The N turns amber
  when a boost is ready.
- Pause at the top right corner, next to the map.
- Race position, lap, lap time and best time at the top left.
- Car name at the top centre: tap to change car and see its values.
- Map of the track with all cars at the top right.
- Boost bar at the bottom centre: three segments, red while charging, amber when full.
- Layout inspired by SkidStorm, drawn from scratch.

## Technology

Compatibility renderer (OpenGL): twice as fast as Vulkan on the reference phone.
Repeated props are drawn with `MultiMesh`.

## Testing

Frame rate on the reference phone, and a look at each new asset from the game camera.

## Open questions

1. Is a floating analogue stick wanted instead of left and right zones? Proposal:
   no, taps are part of the approved feel.
