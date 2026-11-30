# The parse thread and quitting (2026-11-30)

Row 09. Dev builds without PGO on one MLP1, two sessions: the fix on `8981ec53` (`fix-on-main/`), then the
fix on the Deadcast 1.2.8 port (Helaas/Flycastrophe#40, `with-dc128/`).

## The race

RetroArch destroys the GL context, and with it the renderer, before it unloads the game.
`rend_term_renderer` stopped the parse thread (`parseStop`) and then deleted the renderer, while the
emulation thread still ran. A frame that thread queued in between started the parse thread again
(`parseQueued` only looked at the renderer pointer, without the lock):

- with the renderer gone by then, `renderer->Parse` on a null pointer, a crash;
- otherwise a `deadcast-parse` thread nobody joins, and RetroArch hangs in the condition variable's
  destructor when it closes the core.

A crash here skips the rest of the unload (the block list isn't saved).

## The fix

`parsing::open`, under the parse mutex: set at the end of `rend_init_renderer`, cleared by `parseStop`
before it joins. `parseQueued` takes the mutex first and queues nothing while it is clear. `parseStop` also
clears a frame left in the queue and wakes whoever waits for it.

## Quits

A quit is a run from a savestate, QUIT after 4 s, Armada and SA2 in turn; hung means still running 10 s
later. The delay is `FCR_TEST_TERM_DELAY` (`tools/delay-hook.diff`, test builds only), a sleep between
`parseStop` and deleting the renderer that makes the window wide.

| | Without | With the fix |
| --- | ---: | ---: |
| main, 100 ms | 6 of 12 hung | 0 of 12 |
| main, 15 ms | 5 of 10 hung | 0 of 10 |
| main, no delay | 0 of 40 | 0 of 40 |
| port, 100 ms | 6 of 12 hung | 0 of 12 |
| port, 15 ms | 6 of 12 hung | 0 of 12 |
| port, no delay | 2 hung, 1 crashed, of 40 | 0 of 40 |

Every hang and the crash were Armada. The crash (`with-dc128/natural-crash.txt`) is a null pointer read
while RetroArch unloads the game, as in the one that led here; its address was not traced to a function.
Fullscreen toggles (the video driver restarts, so the renderer is made again): 6 of 6 on both with the fix,
the parse thread comes back, speed as before.

## No speed cost, same picture (`with-dc128/`)

Port plus fix against the port, 3 rounds uncapped (`speed.txt`; base is `8981ec53`):

| | Base | Port | Port and fix |
| --- | ---: | ---: | ---: |
| Sega Rally 2, emulated seconds 2-25 | 126.6% | 168.8% | 169.9% |
| Armada | 123.6% | 172.4% | 170.1% |
| SA2 | 191.9% | 206.8% | 206.6% |
| Crazy Taxi | 155.6% | 155.9% | 156.8% |
| NFL 2K2, emulated seconds 2-25 | 96.3% | 96.5% | 95.6% |

Differences between the last two are within or close to the spread of the rounds. City Escape capped: full
speed, SH4 thread 50% to 46-47%. Sega Rally 2's attract mode, one run each, 71.9% to 80.0%.

`frame-check.sh`, 15 games, base against port and fix: 10,332 paired frames, none different; 150 s runs of
Capcom vs. SNK (157), GGXX (5) and VF4 (7) as well. The last two stay weak.

**Rewind** has two speeds on every build, and a run lands on one of them: about 23%, or 52-63%
(`rewind2-r*.txt`, 3 rounds of SA2 and Sega Rally 2; base reached the fast one in Sega Rally 2 once and
in SA2 in `rewind.txt`, port and port plus fix in Sega Rally 2 once each). Which one is not known. Compare
several runs. **Run-ahead** is unplayable (1-4% speed) on base too.

Not checked: the parse thread off, hands-on play, a PGO build, the fix alone on main for the frame check.

## Tools

`tools/`: `quit-loop.sh` (`TOGGLE=1` for the toggles), `rewind-run2.sh`, `perf-run-cfg.sh`, and `run-combo.sh`,
which ran the second session.
