//! NEPTUNE's compact frame monitor, toggled by F9.
//!
//! FPS, frame time, low-percentile frames, GPU load, RAM, VRAM and pipeline
//! activity fit in one square panel. Detailed VRAM pools remain in telemetry.
//! The panel is rasterized only on content changes and copied at present.

use std::sync::atomic::{AtomicU32, AtomicU64, Ordering};

/// Toggles of the panel so far, odd while it shows; [`UNREAD`] until the
/// environment was read.
static TOGGLES: AtomicU32 = AtomicU32::new(UNREAD);
const UNREAD: u32 = u32::MAX;

/// [`TOGGLES`], read from the environment the first time.
fn toggles() -> u32 {
    let t = TOGGLES.load(Ordering::Acquire);
    if t != UNREAD {
        return t;
    }
    let on = std::env::var("LARP_PERF_OVERLAY").is_ok_and(|v| !matches!(v.trim(), "" | "0"));
    let _ = TOGGLES.compare_exchange(UNREAD, u32::from(on), Ordering::AcqRel, Ordering::Acquire);
    TOGGLES.load(Ordering::Acquire)
}

/// Shows the panel if it is hidden, hides it if it shows.
pub fn toggle() {
    toggles();
    // Under the sampler's lock, so that a panel being made as it is hidden
    // is not shown after.
    let _sampler = sampler::lock();
    if TOGGLES.fetch_add(1, Ordering::AcqRel).wrapping_add(1) % 2 == 0 {
        super::hide_corner();
    }
}

/// Swap chain presents so far, on either path (the title's frames, and
/// frame generation's own with them).
static PRESENTS: AtomicU64 = AtomicU64::new(0);

/// A swap chain present was made.
pub(crate) fn presented() {
    PRESENTS.fetch_add(1, Ordering::Relaxed);
}

/// The frame line's figures of its last second, as f32 bits (NaN before
/// the first): the card's busy share in percent, and the megabytes of title
/// memory a frame copied.
static BUSY: AtomicU32 = AtomicU32::new(u32::MAX);
static COPIED: AtomicU32 = AtomicU32::new(u32::MAX);

/// The frame line's figures of the second just counted (`host`'s meter).
pub(crate) fn second(busy_percent: f64, copied_mb: f64) {
    BUSY.store((busy_percent as f32).to_bits(), Ordering::Relaxed);
    COPIED.store((copied_mb as f32).to_bits(), Ordering::Relaxed);
}

pub(crate) use sampler::frame;

mod sampler {
    use std::collections::VecDeque;
    use std::sync::{Mutex, MutexGuard};
    use std::time::{Duration, Instant};

    use super::super::{Band, Panel, Row, Span, Tone};
    use super::{BUSY, COPIED, Ordering, PRESENTS, TOGGLES, toggles};

    /// The panel's width in characters. The graph has a bar for each three
    /// pixels of it before scaling ([`GRAPH`] frames).
    const COLUMNS: u16 = 34;
    const GRAPH: usize = COLUMNS as usize * 4;
    /// How often the panel is made anew.
    const REFRESH: Duration = Duration::from_millis(250);
    /// The frames the rate and the time are of: the last second's.
    const RATE_OVER_MS: f32 = 1000.0;
    /// The frames the lows and the longest frame are of: the last minute's.
    const LOWS_OVER_MS: f32 = 60_000.0;
    /// The lows have a figure from this many frames on.
    const LOWS_LEAST: usize = 100;
    /// The samples of the presents' count the presented rate is over (the
    /// last second's, at [`REFRESH`]).
    const PRESENT_SAMPLES: usize = 5;

    /// What the panel is made from, kept while it shows.
    pub(super) struct Sampler {
        /// The [`TOGGLES`] it was started at: shown again, it starts anew.
        toggles: u32,
        last: Instant,
        /// The last frames' times, milliseconds, oldest first.
        times: VecDeque<f32>,
        /// The times of the last [`LOWS_OVER_MS`] of frames, oldest first,
        /// and their sum.
        minute: VecDeque<f32>,
        minute_ms: f32,
        refreshed: Option<Instant>,
        /// The presents' count at the last refreshes, oldest first.
        presents: VecDeque<(Instant, u64)>,
    }

    static SAMPLER: Mutex<Option<Sampler>> = Mutex::new(None);

    pub(super) fn lock() -> MutexGuard<'static, Option<Sampler>> {
        SAMPLER.lock().unwrap_or_else(|e| e.into_inner())
    }

    /// One of the title's frames reached the host's present (on either
    /// path).
    pub(crate) fn frame() {
        if toggles() % 2 == 0 {
            return;
        }
        let mut held = lock();
        let t = TOGGLES.load(Ordering::Acquire);
        if t % 2 == 0 {
            return;
        }
        let now = Instant::now();
        if held.as_ref().is_none_or(|s| s.toggles != t) {
            *held = Some(Sampler {
                toggles: t,
                last: now,
                times: VecDeque::with_capacity(GRAPH + 1),
                minute: VecDeque::new(),
                minute_ms: 0.0,
                refreshed: None,
                presents: VecDeque::with_capacity(PRESENT_SAMPLES + 1),
            });
        }
        let s = held.as_mut().expect("made above");
        if s.refreshed.is_some() {
            let ms = now.duration_since(s.last).as_secs_f32() * 1000.0;
            s.times.push_back(ms);
            if s.times.len() > GRAPH {
                s.times.pop_front();
            }
            s.minute.push_back(ms);
            s.minute_ms += ms;
            while s.minute.len() > 1 && s.minute_ms - s.minute[0] >= LOWS_OVER_MS {
                s.minute_ms -= s.minute.pop_front().unwrap_or(0.0);
            }
        }
        s.last = now;
        if s.refreshed.is_some_and(|at| now.duration_since(at) < REFRESH) {
            return;
        }
        s.refreshed = Some(now);
        s.presents.push_back((now, PRESENTS.load(Ordering::Relaxed)));
        if s.presents.len() > PRESENT_SAMPLES {
            s.presents.pop_front();
        }
        super::super::show_in_corner(s.panel());
    }

    fn span(column: u16, text: impl Into<String>, tone: Tone) -> Span {
        Span {
            column,
            text: text.into(),
            tone,
        }
    }

    /// A span that ends at the panel's right edge.
    fn right(text: impl Into<String>, tone: Tone) -> Span {
        let text = text.into();
        span(COLUMNS.saturating_sub(larp_core::i18n::display_width(&text) as u16), text, tone)
    }

    /// A row of a label at the left and its value at the right.
    fn line(label: &str, value: impl Into<String>, tone: Tone) -> Row {
        Row {
            band: Band::Plain,
            spans: vec![span(0, label, Tone::Dim), right(value, tone)],
        }
    }

    /// A frame time as the rate it makes and itself, in the columns every
    /// such row shares: "<rate> fps  <time> ms", the time with a decimal
    /// under 100 ms.
    fn rate_and_time(ms: f32) -> String {
        let time = if ms < 99.95 { format!("{ms:.1}") } else { format!("{ms:.0}") };
        format!("{:>3.0} fps {time:>6} ms", 1000.0 / ms.max(0.001))
    }

    fn gb(bytes: u64) -> f64 {
        bytes as f64 / f64::from(1u32 << 30)
    }

    /// A failed memory query is unknown, never zero bytes of use.
    fn ram_value(bytes: u64) -> String {
        if bytes == 0 { "UNKNOWN".to_owned() } else { format!("{:.1} GB", gb(bytes)) }
    }

    /// One monochrome VRAM meter; detailed pool accounting stays in telemetry.
    fn memory(rows: &mut Vec<Row>, budget: u64, used: u64) {
        let total = budget.max(used).max(1);
        let share = |bytes: u64| {
            (u128::from(bytes) * u128::from(u16::MAX) / u128::from(total)) as u16
        };
        rows.push(Row {
            band: Band::Meter {
                parts: vec![(share(used), [185, 185, 185])],
                mark: Some(share(budget)),
                thick: 4,
            },
            spans: Vec::new(),
        });
    }

    impl Sampler {
        fn panel(&self) -> Panel {
            // The title's frames: the last second's rate, large, and its
            // frame time; after the rate, in brackets, what the swap chain
            // was given while frame generation runs.
            let each = crate::dlssfg::generated_each();
            let shown = match (self.presents.front(), self.presents.back()) {
                (Some(&(t0, c0)), Some(&(t1, c1))) if each > 0 && t1 > t0 => {
                    Some((c1 - c0) as f64 / t1.duration_since(t0).as_secs_f64())
                }
                _ => None,
            };
            let (mut n, mut sum) = (0u32, 0.0f32);
            for &ms in self.times.iter().rev() {
                if sum >= RATE_OVER_MS {
                    break;
                }
                (n, sum) = (n + 1, sum + ms);
            }
            let longest = self.times.iter().copied().fold(0.0f32, f32::max);
            let mut head = Vec::new();
            if n > 0 {
                let rate = format!("{:.0}", n as f32 * 1000.0 / sum);
                let mut after = rate.chars().count() as u16 * 2 + 1;
                head.push(span(0, rate, Tone::Heading));
                if let Some(shown) = shown {
                    let shown = format!("({shown:.0})");
                    let width = shown.chars().count() as u16;
                    head.push(span(after, shown, Tone::Now));
                    after += width + 1;
                }
                head.push(span(after, "fps", Tone::Dim));
                head.push(right(format!("{:.1} ms", sum / n as f32), Tone::Value));
            } else {
                head.push(span(0, "-", Tone::Dim));
                head.push(span(3, "fps", Tone::Dim));
            }
            let mut rows = vec![
                Row {
                    band: Band::Title,
                    spans: vec![span(0, "NEPTUNE STATUS", Tone::Heading), right("F9", Tone::Now)],
                },
                Row { band: Band::Head, spans: head },
            ];
            // The frames' times, a bar each, the top of the graph the
            // longest (at least 33.3 ms, a frame at 30 fps); one more than
            // half again as long as the median is a hitch.
            let mut sorted: Vec<f32> = self.times.iter().copied().collect();
            sorted.sort_by(f32::total_cmp);
            let median = sorted.get(sorted.len() / 2).copied().unwrap_or(0.0);
            let top = longest.max(1000.0 / 30.0);
            let bars = self
                .times
                .iter()
                .map(|&ms| {
                    let tone = if ms > 1.5 * median { Tone::Fixed } else { Tone::Value };
                    ((ms / top * 255.0).clamp(0.0, 255.0) as u8, tone)
                })
                .collect();
            rows.push(Row {
                band: Band::Bars(bars),
                spans: Vec::new(),
            });
            // The last minute's frames: the slowest hundredth and the
            // slowest thousandth of them, each as the mean of those
            // frames' times (at least one frame), and the longest.
            let mut slowest: Vec<f32> = self.minute.iter().copied().collect();
            slowest.sort_by(|a, b| b.total_cmp(a));
            let low = |share: f32| {
                let k = ((slowest.len() as f32 * share).ceil() as usize).max(1);
                slowest[..k].iter().sum::<f32>() / k as f32
            };
            if slowest.len() >= LOWS_LEAST {
                rows.push(line(larp_core::i18n::text("perf.1pct_low"), rate_and_time(low(0.01)), Tone::Value));
                rows.push(line(larp_core::i18n::text("perf.01pct_low"), rate_and_time(low(0.001)), Tone::Value));
                rows.push(line(larp_core::i18n::text("perf.longest"), rate_and_time(slowest[0]), Tone::Dim));
                let stutters = self.minute.iter().filter(|&&ms| ms >= 50.0).count();
                rows.push(line(
                    "STUTTERS 50MS",
                    stutters.to_string(),
                    if stutters == 0 { Tone::Dim } else { Tone::Fixed },
                ));
            } else {
                for key in ["perf.1pct_low", "perf.01pct_low", "perf.longest"] {
                    rows.push(line(larp_core::i18n::text(key), "-", Tone::Dim));
                }
            }
            rows.push(Row { band: Band::Rule, spans: Vec::new() });
            // The card's last second, from the frame line.
            let [busy, copied] = [&BUSY, &COPIED].map(|v| f32::from_bits(v.load(Ordering::Relaxed)));
            if !busy.is_nan() {
                rows.push(line("GPU BUSY", format!("{busy:.0}%"), Tone::Value));
                rows.push(line("FRAME COPY", format!("{copied:.0} MB"), Tone::Value));
            }
            // Memory: the process's private memory in the PC's physical
            // memory (`crate::host::private_resident`); the card's own memory in
            // use, the target the layer aims to stay under
            // (`crate::cardmem`) and the budget, then that memory by the
            // layer's pools ([`memory`]); and the PC's memory shared with
            // the card once it is used.
            // Private working set and private commit are different Windows counters.
            // Older systems may report commit as a fallback for the resident field.
            rows.push(line("RAM RESIDENT", ram_value(crate::host::private_resident()), Tone::Value));
            rows.push(line("RAM COMMIT", ram_value(crate::host::private_bytes()), Tone::Value));
            if let Some(g) = crate::host::host().and_then(|h| h.video_memory_groups()) {
                let over = |group: [u64; 4]| if group[1] > group[0] { Tone::Fixed } else { Tone::Value };
                let target = crate::cardmem::figures().map_or(g[0][0], |f| f.target());
                rows.push(line("VRAM USED", format!("{:.1} GB", gb(g[0][1])), over(g[0])));
                rows.push(line("VRAM TARGET", format!("{:.1} GB", gb(target)), Tone::Dim));
                rows.push(line("VRAM BUDGET", format!("{:.1} GB", gb(g[0][0])), Tone::Dim));
                memory(&mut rows, g[0][0], g[0][1]);
                if g[1][1] >= 1 << 29 {
                    rows.push(line(
                        larp_core::i18n::text("perf.shared"),
                        format!("{:.1} GB", gb(g[1][1])),
                        over(g[1]),
                    ));
                }
            }
            rows.push(Row { band: Band::Rule, spans: Vec::new() });
            // Host pipelines made and loaded so far; and, while any is being
            // made, those being made now and those queued behind them (the
            // queue's count holds both).
            let [made, loaded, making, waiting] = crate::pipeline::host_counts();
            rows.push(line("PIPELINES", format!("{}", made + loaded), Tone::Value));
            if waiting > 0 {
                let queued = waiting.saturating_sub(making);
                rows.push(line(
                    larp_core::i18n::text("perf.compiling"),
                    larp_core::i18n::format("perf.compiling_detail", &[&making, &queued]),
                    Tone::Fixed,
                ));
            }
            if crate::pipeline::holding_input() {
                rows.push(line("INPUT", "HELD FOR PRELOAD", Tone::Later));
            } else if waiting > 0 {
                rows.push(line("INPUT", "AVAILABLE", Tone::Now));
            }
            rows.push(line("F5", "ADVANCED SETTINGS", Tone::Dim));
            Panel { columns: COLUMNS, rows }
        }
    }

    #[cfg(test)]
    mod r373_tests {
        use super::*;

        #[test]
        fn r579_zero_memory_is_unknown() {
            assert_eq!(ram_value(0), "UNKNOWN");
            assert_eq!(ram_value(1 << 30), "1.0 GB");
        }

        #[test]
        fn f9_status_has_sections_without_removing_frame_memory_or_pipeline_metrics() {
            let s = Sampler {
                toggles: 0,
                last: Instant::now(),
                times: VecDeque::from([33.3, 33.4]),
                minute: VecDeque::new(),
                minute_ms: 0.0,
                refreshed: None,
                presents: VecDeque::new(),
            };
            let panel = s.panel();
            assert_eq!(panel.columns, 34);
            assert!(matches!(panel.rows[0].band, Band::Title));
            let labels: Vec<&str> = panel.rows.iter().flat_map(|r| r.spans.iter().map(|s| s.text.as_str())).collect();
            assert!(labels.contains(&"NEPTUNE STATUS"));
            assert_eq!(panel.rows[0].spans[0].text, "NEPTUNE STATUS");
            assert!(!panel.rows[0].spans[0].text.contains('/'));
            assert!(labels.contains(&"PIPELINES"));
            assert!(labels.contains(&"RAM RESIDENT"));
            assert!(labels.contains(&"RAM COMMIT"));
            assert!(!labels.contains(&"RAM"));
            assert!(labels.contains(&"F5"));
            assert!(panel.rows.len() <= 22);
            assert!(!labels.iter().any(|s| s.contains(" / ")));
            assert!(labels.contains(&"VRAM USED") || crate::host::host().is_none());
        }

        #[test]
        fn r518_zero_stutters_are_quiet_and_real_hitches_stand_out() {
            let mut s = Sampler {
                toggles: 0,
                last: Instant::now(),
                times: VecDeque::from([33.3]),
                minute: VecDeque::from(vec![33.3; LOWS_LEAST]),
                minute_ms: LOWS_LEAST as f32 * 33.3,
                refreshed: None,
                presents: VecDeque::new(),
            };
            let quiet = s.panel();
            let row = quiet.rows.iter().find(|r| r.spans.first().is_some_and(|s| s.text == "STUTTERS 50MS")).expect("hitches");
            assert_eq!(row.spans[1].text, "0");
            assert_eq!(row.spans[1].tone, Tone::Dim, "zero hitches must not use the highlighted value tone");

            s.minute.push_back(50.0);
            let hitches = s.panel();
            let row = hitches.rows.iter().find(|r| r.spans.first().is_some_and(|s| s.text == "STUTTERS 50MS")).expect("hitches");
            assert_eq!(row.spans[1].text, "1");
            assert_eq!(row.spans[1].tone, Tone::Fixed);
        }

        #[test]
        fn r419_memory_panel_is_one_grayscale_meter() {
            let mut rows = Vec::new();
            memory(&mut rows, 7 << 30, 5 << 30);
            assert_eq!(rows.len(), 1, "VRAM detail belongs in telemetry, not over gameplay");
            match &rows[0].band {
                Band::Meter { parts, mark, .. } => {
                    assert_eq!(parts.len(), 1);
                    assert!(mark.is_some());
                    for (_, [red, green, blue]) in parts {
                        assert_eq!(red, green);
                        assert_eq!(green, blue);
                    }
                }
                _ => panic!("expected a single utilization meter"),
            }
        }
    }
}
