# Performance measurements — V1.1

A local performance check on 14 December 2026 measured the installed NOIR OS Live 1.1.0 (build 3). These are preliminary observations from one Mac, not a cross-device benchmark.

## Test environment

- MacBook Pro, Apple M5 Pro (15 CPU cores, 16 GPU cores), 24 GB unified memory.
- macOS 27.2.1 (build 26B131), connected to power, battery at 100%.
- Emerald theme, Normal animation speed, extra metrics and thermal sampling enabled, pause on battery enabled.
- Single built-in display and an all-displays configuration with three display entries reported by macOS. Resolution, refresh rate and individual external-display costs were not measured.
- The installed executable's SHA-256 was `5c24b4e73ffd76f06adfe6c034b40bc41284912d6e479d2ca32d4bff105aebdb`. Its source commit could not be verified.
- Other applications were running and background workload changed during the session. System-wide values are not a controlled A/B comparison.

## Method

Each condition had at least two minutes of stabilization and five minutes of measurement. Activity Monitor was sampled approximately once per minute. Averages are arithmetic means of those snapshots; maxima are observed sample maxima, not instantaneous peaks. Process CPU is expressed as a percentage of one CPU core. Memory refers to the main process's Memory column.

## Results

| Condition | Duration | CPU mean / observed max | Memory mean / range | GPU time increase |
|---|---:|---:|---:|---:|
| Normal, all displays selected | 5m 32s | 1.21% / 1.7% | 148.7 MB / 112.1–240.3 MB | 0.10 s |
| Normal, built-in display | 5m 11s | 0.86% / 1.2% | 199.6 MB / 96.8–216.8 MB | 0.09 s |
| Animation paused, built-in display | 5m 14s | 0.71% / 1.2% | 169.7 MB / 96.9–217.0 MB | 0.09 s |
| Desktop covered by normal window | 5m 11s | 0.80% / 1.2% | 148.3 MB / 96.8–216.9 MB | 0.09 s |
| Preview open | 5m 17s | 0.93% / 1.3% | 232.0 MB / 126.6–271.8 MB | 0.10 s |
| Preview closed, same process | 5m 22s | 1.10% / 1.2% | 223.5 MB / 126.7–272.0 MB | 0.10 s |
| Additional monitoring, same process | ~10m | 1.01% / 1.2% | 228.5 MB / 126.9–272.0 MB | 0.16 s |

The NOIR-off baseline (5m 6s) showed system CPU of 7.32% on average and 11.68 GB of system memory used. Later system memory means ranged from 11.95 to 13.09 GB. These differences cannot be attributed solely to NOIR.

Sampled instantaneous process GPU usage and Energy Impact were 0.0 in stable intervals. GPU time nevertheless increased as shown above, and transient Energy Impact readings of 1.5–12.0 were observed around window interactions outside stable intervals. Energy Impact is a relative indicator, not watts or battery life.

## Interpretation and limitations

- Mean process CPU was 0.86% of one core with the built-in display and 1.21% with all displays selected. The background workload was not controlled sufficiently to isolate the cost of additional displays.
- Pausing animation reduced sampled mean CPU by 0.15 percentage points. This is not sufficient evidence of a measurable battery-life improvement.
- The covered-window test did not establish that macOS actually marked the desktop window as occluded.
- Preview memory peaked at 271.8 MB while open and reached 272.0 MB after closure. Lower readings near 127 MB were also observed. No new peak was observed during the subsequent monitoring interval (15m 22s total after closure). This does not establish absence of memory leaks. A separate theme-widget helper used approximately 10 MB and is excluded from the main-process figures.
- Actual battery discharge, system GPU utilization, watts, short-duration peaks and allocation ownership were not measured. Results should not be generalized to other Macs or unverified source revisions.

## Further verification

Repeat preview open/close cycles using Instruments Allocations and Leaks, verify occlusion and rendering behavior with Core Animation profiling, and compare battery-powered conditions under a fixed workload and brightness. Future measurements should use more frequent sampling and record the exact source commit.

See [TESTING.md](TESTING.md) for the repeatable test procedure.
