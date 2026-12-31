# Kansei

Structure and the rule → check table: [docs/architecture.md](docs/architecture.md), sections 5 and 8.
Read it before adding modules, helpers or layers.

- One definition per asset, rule, constant and helper: search first, then reuse or extend.
- `game/src` is the simulation and knows nothing of the scene. The scene reads it.
- Warnings are errors and CI has no exceptions list. Fix the cause; never switch a check off.
- History on `main` is linear: rebase, then fast-forward.
- Run the three tests in the [README](README.md#develop) before a commit.
