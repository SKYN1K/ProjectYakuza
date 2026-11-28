# Extreme Heat and charged-attack sounds

Activation plays supplied Yakuza 6 charge and flare cues, at their original timing without the additional Kiwami 2 layers. No audio is generated or re-encoded. Direct character-emitter playback keeps the cues on their owning player. Actual mode entry supplies an idempotent fallback when an activation callback is missing.

| Cue | Per-handle level | Timing |
| --- | --- | --- |
| Yakuza 6 charge | 0.45 | Activation starts; fades over 140 ms at flare |
| Main flare | 0.80 | Native flare marker or successful completion fallback |
| Secondary flare | 0.50 | 300 ms after flare |
| Natural mode ending | 0.65 | Heat depletes |

Hit volume and each supplied clip's sound definition still control the final mix. Completed activation retains owned tails; interruption, death, unequip, style change and save/menu cleanup stop owned sounds. Duplicate events cannot stack the sequence. Remote observers do not request another owner sequence.

Dragon of Dojima also maps chargeStart, chargeReady and chargeRelease to existing supplied cues. Heavy-charge start plays at 0.55, full charge at 0.45 and successful release at 0.50. Releasing stops the windup while allowing the full-charge cue to ring out, including when automatic release occurs in the same frame. Cancellation stops all owned handles and has no release flourish. Styles can provide their own sound mappings or omit them. This does not alter the separate voice pack.

Validation embeds production Feedback.lua in native Kahlua checks for timing, duplicates, interruption, ownership and cleanup. Native PCM/script checks verify supplied files without launching the game. Final loudness still needs listening in the live game mix.

Extreme Heat activation in v1.2.8 uses the original Yakuza 6 charge-start and hactmode_on A/B cues. The additional Kiwami 2 windup, ignition and surge layers are no longer assigned to Dragon activation. Other styles can still configure optional layers.
