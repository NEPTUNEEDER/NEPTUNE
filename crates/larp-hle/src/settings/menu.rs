//! The settings menu over the game: toggled with F5, driven by a pad's
//! d-pad or left stick, A and B and the shoulders, or by the keyboard's
//! arrows, Enter, Escape, Tab and the page keys (`crate::modules::gameinput`
//! gives the buttons held at each of its polls). While it is open, and
//! until everything is let go after it closes, the title is given no pad
//! or keyboard input. Drawn by `larp_gpu::overlay`.

use std::time::{Duration, Instant};

use larp_game::settings::{Page, When};
use larp_gpu::overlay::{self, Band, Panel, Row, Span, Tone};

use super::{Pick, QUEUED, State, file, save, state};

/// The menu's actions, as bits of what is held.
pub const UP: u32 = 1;
pub const DOWN: u32 = 2;
pub const LEFT: u32 = 4;
pub const RIGHT: u32 = 8;
pub const CONFIRM: u32 = 0x10;
pub const BACK: u32 = 0x20;
pub const PREV_PAGE: u32 = 0x40;
pub const NEXT_PAGE: u32 = 0x80;
pub const TOGGLE: u32 = 0x100;

const DIRECTIONS: u32 = UP | DOWN | LEFT | RIGHT;
/// A direction held repeats after this, then this often.
const REPEAT_AFTER: Duration = Duration::from_millis(350);
const REPEAT_EVERY: Duration = Duration::from_millis(90);

const COLUMNS: u16 = 76;
/// Nine-row option list beside details; no table columns or overflowing cells.
const VISIBLE: usize = 9;
const LABEL_AT: u16 = 2;
const RIGHT_AT: u16 = 34;
const ABOUT_ROWS: usize = 2;
const EFFECT_ROWS: usize = 2;

#[derive(Default)]
pub(super) struct Menu {
    open: bool,
    page: usize,
    /// Per page: the option the cursor is on and the first one shown.
    cursor: [usize; 2],
    top: [usize; 2],
    /// While a value is being chosen: its index in the option's picks
    /// (0 the default).
    edit: Option<usize>,
    /// What was held at the last poll.
    held: u32,
    /// The direction repeating and when it repeats next.
    repeat: Option<(u32, Instant)>,
    /// Closed, and the title gets nothing until all is let go.
    swallow: bool,
    /// A line for the next panel (a refused change).
    note: Option<String>,
}

const PAGES: [Page; 2] = [Page::Picture, Page::Untested];

/// The options of page `page`, by index into the state's.
fn on_page(s: &State, page: usize) -> Vec<usize> {
    (0..s.opts.len())
        .filter(|&i| s.opts[i].def.page == PAGES[page])
        .collect()
}

/// Where `pick` stands in an option's picks: the default first.
fn index(pick: Pick) -> usize {
    pick.map_or(0, |i| i + 1)
}

fn pick(index: usize) -> Pick {
    index.checked_sub(1)
}

/// The menu's share of a poll of the input: `held`, the actions held now,
/// and whether anything at all is pressed. True if the title is to get no
/// input from this poll.
pub fn input(held: u32, anything: bool) -> bool {
    let mut guard = state();
    let Some(s) = guard.as_mut() else {
        return false;
    };
    let pressed = held & !s.menu.held;
    s.menu.held = held;
    if pressed & TOGGLE != 0 {
        if s.menu.open {
            close(s);
        } else {
            s.menu.open = true;
            s.menu.swallow = false;
            show(s);
        }
        return true;
    }
    if !s.menu.open {
        if s.menu.swallow && anything {
            return true;
        }
        s.menu.swallow = false;
        return false;
    }
    let now = Instant::now();
    let mut act = pressed;
    match s.menu.repeat {
        _ if pressed & DIRECTIONS != 0 => {
            let d = pressed & DIRECTIONS;
            s.menu.repeat = Some((d & d.wrapping_neg(), now + REPEAT_AFTER));
        }
        Some((d, _)) if held & d == 0 => s.menu.repeat = None,
        Some((d, at)) if now >= at => {
            act |= d;
            s.menu.repeat = Some((d, now + REPEAT_EVERY));
        }
        _ => {}
    }
    if act != 0 {
        act_on(s, act);
        if s.menu.open {
            show(s);
        }
    }
    true
}

/// Whether the native F5 settings overlay currently owns the title's input.
pub fn is_open() -> bool {
    state().as_ref().is_some_and(|s| s.menu.open)
}

fn close(s: &mut State) {
    s.menu.open = false;
    s.menu.edit = None;
    s.menu.repeat = None;
    s.menu.note = None;
    s.menu.swallow = true;
    overlay::hide();
}

fn act_on(s: &mut State, act: u32) {
    let page = s.menu.page;
    let list = on_page(s, page);
    let at = s.menu.cursor[page].min(list.len().saturating_sub(1));
    let Some(&o) = list.get(at) else { return };
    s.menu.note = None;
    if let Some(e) = s.menu.edit {
        let n = s.opts[o].def.choices.len() + 1;
        if act & (UP | LEFT) != 0 {
            s.menu.edit = Some((e + n - 1) % n);
        } else if act & (DOWN | RIGHT) != 0 {
            s.menu.edit = Some((e + 1) % n);
        } else if act & CONFIRM != 0 {
            s.menu.edit = None;
            change(s, o, pick(e));
        } else if act & BACK != 0 {
            s.menu.edit = None;
        }
        return;
    }
    if act & UP != 0 {
        s.menu.cursor[page] = (at + list.len() - 1) % list.len();
    } else if act & DOWN != 0 {
        s.menu.cursor[page] = (at + 1) % list.len();
    } else if act & (LEFT | PREV_PAGE) != 0 {
        s.menu.page = (page + PAGES.len() - 1) % PAGES.len();
    } else if act & (RIGHT | NEXT_PAGE) != 0 {
        s.menu.page = (page + 1) % PAGES.len();
    } else if act & CONFIRM != 0 {
        match s.opts[o].def.env.filter(|_| s.opts[o].env.is_some()) {
            Some(var) => {
                s.menu.note = Some(larp_core::i18n::format("menu.note.fixed_by_env", &[&var]));
            }
            None => s.menu.edit = Some(index(s.opts[o].wanted)),
        }
    } else if act & BACK != 0 {
        close(s);
        return;
    }
    // The cursor's row stays in view.
    let page = s.menu.page;
    let at = s.menu.cursor[page];
    let top = &mut s.menu.top[page];
    if at < *top {
        *top = at;
    } else if at >= *top + VISIBLE {
        *top = at + 1 - VISIBLE;
    }
}

/// The file's value of option `o` becomes `to`: written to the file at
/// once, and given to the title at once or at the next start.
fn change(s: &mut State, o: usize, to: Pick) {
    let opt = &mut s.opts[o];
    if opt.wanted == to {
        return;
    }
    let (was, def) = (opt.text(opt.wanted), opt.def);
    opt.wanted = to;
    let text = to.map_or("default", |i| def.choices[i].text);
    s.file.set(def.key, text, def.page);
    let saved = match save(&s.path, &s.file.text()) {
        Ok(()) => format!("written to {}", s.path.display()),
        Err(e) => format!("not written to {} ({e})", s.path.display()),
    };
    let opt = &mut s.opts[o];
    let when = match opt.when(s.live) {
        w @ (When::Now | When::Reset) if !def.target.in_block() => {
            opt.running = to;
            super::ours(def.target, to.map(|i| def.choices[i].value));
            if w == When::Now { "at once, by the layer" } else { "at the title's frame reset, which the layer asks for" }
                .to_owned()
        }
        w @ (When::Now | When::Reset) => {
            opt.queued = Some(to);
            QUEUED.store(true, std::sync::atomic::Ordering::Release);
            if w == When::Now { "at once" } else { "at once, by the title's frame reset" }.to_owned()
        }
        When::Start(why) => format!("at the next start ({why})"),
    };
    println!(
        "settings       menu: {} {} -> {}, {when}; {saved}",
        def.key,
        was,
        opt.text(to)
    );
}

/// Words / characters of `text` in lines of at most `width` display columns.
fn wrap(text: &str, width: usize) -> Vec<String> {
    let mut lines = vec![String::new()];
    let mut col = 0usize;
    let mut is_first_word = true;
    for word in text.split_whitespace() {
        let word_w = larp_core::i18n::display_width(word);
        let need_space = usize::from(!is_first_word && col > 0);
        if col > 0 && col + need_space + word_w <= width {
            let line = lines.last_mut().expect("one line at least");
            if need_space > 0 {
                line.push(' ');
                col += 1;
            }
            line.push_str(word);
            col += word_w;
        } else if word_w <= width {
            if col > 0 {
                lines.push(String::new());
            }
            let line = lines.last_mut().expect("one line at least");
            line.push_str(word);
            col = word_w;
        } else {
            // Long CJK run or unspaced token: break on char boundaries by display width.
            if col > 0 && need_space > 0 {
                let first_cw = word.chars().next().map_or(1, larp_core::i18n::char_width);
                if col + 1 + first_cw <= width {
                    lines.last_mut().expect("one line at least").push(' ');
                    col += 1;
                } else {
                    lines.push(String::new());
                    col = 0;
                }
            }
            for ch in word.chars() {
                let cw = larp_core::i18n::char_width(ch);
                if col > 0 && col + cw > width {
                    lines.push(String::new());
                    col = 0;
                }
                lines.last_mut().expect("one line at least").push(ch);
                col += cw;
            }
        }
        is_first_word = false;
    }
    lines
}

/// Clip to a display-column limit, preserving UTF-8 boundaries.
fn clip_columns(text: &str, cols: usize) -> String {
    if cols == 0 { return String::new(); }
    if larp_core::i18n::display_width(text) <= cols { return text.to_owned(); }
    let mut out = String::new();
    let mut used = 0;
    for ch in text.chars() {
        let cells = larp_core::i18n::char_width(ch);
        if used + cells >= cols { break; }
        out.push(ch);
        used += cells;
    }
    out.push('…');
    out
}

fn span(column: u16, text: impl Into<String>, tone: Tone) -> Span {
    Span {
        column,
        text: text.into(),
        tone,
    }
}

fn row(band: Band, spans: Vec<Span>) -> Row {
    Row { band, spans }
}

fn rule() -> Row {
    row(Band::Rule, Vec::new())
}

fn when_text(when: When) -> (&'static str, Tone) {
    match when {
        When::Now => (larp_core::i18n::text("menu.when.now"), Tone::Now),
        When::Reset => (larp_core::i18n::text("menu.when.reset"), Tone::Now),
        When::Start(_) => (larp_core::i18n::text("menu.when.start"), Tone::Later),
    }
}

fn setting_label(def: &larp_game::settings::Setting) -> &str {
    let key = format!("setting.{}.label", def.key);
    larp_core::i18n::lookup(&key).unwrap_or(def.label)
}

fn setting_about(def: &larp_game::settings::Setting) -> &str {
    let key = format!("setting.{}.about", def.key);
    larp_core::i18n::lookup(&key).unwrap_or(def.about)
}

/// The panel for the menu as it stands, shown from the next present.
fn show(s: &State) {
    let page = s.menu.page;
    let list = on_page(s, page);
    let at = s.menu.cursor[page].min(list.len().saturating_sub(1));
    let top = s.menu.top[page];
    let width = (COLUMNS - RIGHT_AT - 2) as usize;
    let selected = list.get(at).map(|&o| &s.opts[o]);

    let page_name = match PAGES[page] {
        Page::Picture => larp_core::i18n::text("menu.page.picture"),
        Page::Untested => larp_core::i18n::text("menu.page.untested"),
    };
    let mut rows = vec![
        row(Band::Title, vec![
            span(1, "NEPTUNE SETTINGS", Tone::Heading),
            span(RIGHT_AT, clip_columns(page_name, width), Tone::Value),
        ]),
        row(Band::Plain, vec![
            span(LABEL_AT, "OPTIONS", Tone::Dim),
            span(RIGHT_AT, "FOCUSED SETTING", Tone::Dim),
        ]),
        rule(),
    ];

    let (value, effect, effect_tone, status, about) = match selected {
        Some(o) => {
            let value = match (&o.env, s.menu.edit) {
                (Some((fixed, _)), _) => fixed.clone(),
                (_, Some(e)) => format!("< {} >", o.display_text(pick(e))),
                _ => o.display_text(o.wanted),
            };
            let (effect, tone, status) = match (&o.env, o.def.env) {
                (Some((text, _)), Some(var)) => (
                    larp_core::i18n::format("menu.effect.env", &[&var, text]),
                    Tone::Fixed, String::new()
                ),
                _ => {
                    let when = o.when(s.live);
                    let tone = if matches!(when, When::Now | When::Reset) {
                        Tone::Now
                    } else { Tone::Later };
                    let running = if o.wanted != o.running
                        && !matches!(when, When::Now | When::Reset)
                    {
                        larp_core::i18n::format("menu.status.this_run", &[&o.display_text(o.running)])
                    } else { super::ours_status(o.def.target) };
                    (file::when_localized(when), tone, running)
                }
            };
            (value, effect, tone, status, setting_about(o.def))
        }
        None => (String::new(), String::new(), Tone::Dim, String::new(), ""),
    };

    let mut details: Vec<(String, Tone)> = Vec::with_capacity(VISIBLE);
    details.push((larp_core::i18n::text("menu.column.value").to_owned(), Tone::Dim));
    let mut value_lines = wrap(&value, width);
    value_lines.resize(2, String::new());
    for line in value_lines.into_iter().take(2) { details.push((line, Tone::Value)); }
    details.push((larp_core::i18n::text("menu.column.effect").to_owned(), Tone::Dim));
    let mut effect_lines = wrap(&effect, width);
    effect_lines.resize(EFFECT_ROWS, String::new());
    for line in effect_lines.into_iter().take(EFFECT_ROWS) {
        details.push((line, effect_tone));
    }
    details.push(("DETAIL".to_owned(), Tone::Dim));
    let mut about_lines = wrap(about, width);
    about_lines.resize(ABOUT_ROWS, String::new());
    for line in about_lines.into_iter().take(ABOUT_ROWS) {
        details.push((line, Tone::Text));
    }
    debug_assert_eq!(details.len(), VISIBLE);

    for slot in 0..VISIBLE {
        let (nav, style) = match list.get(top + slot) {
            Some(&o) => {
                let selected_here = top + slot == at;
                let marker = if selected_here { "> " } else { "  " };
                (format!("{marker}{}", setting_label(s.opts[o].def)),
                 if selected_here { Tone::Heading } else { Tone::Text })
            }
            None => (String::new(), Tone::Dim),
        };
        let (right, style_right) = &details[slot];
        rows.push(row(Band::Plain, vec![
            span(LABEL_AT, clip_columns(&nav, (RIGHT_AT - LABEL_AT - 1) as usize), style),
            span(RIGHT_AT, clip_columns(right, width), *style_right),
        ]));
    }
    rows.push(rule());
    let alert = if s.manager.is_none() && selected.is_some_and(|o| o.def.target.in_block()) {
        larp_core::i18n::text("menu.status.no_hooks").to_owned()
    } else {
        s.menu.note.clone().unwrap_or(status)
    };
    rows.push(row(Band::Plain, vec![
        span(1, clip_columns(&alert, (COLUMNS - 2) as usize), Tone::Later),
    ]));
    let hints = if s.menu.edit.is_some() {
        larp_core::i18n::text("menu.hints.edit")
    } else { larp_core::i18n::text("menu.hints.browse") };
    let footer = format!("{:02} OF {:02}   {}", at + 1, list.len(), hints.replace('/', " "));
    rows.push(row(Band::Plain, vec![
        span(1, clip_columns(&footer, (COLUMNS - 2) as usize), Tone::Dim),
    ]));
    overlay::show(Panel { columns: COLUMNS, rows });
}

#[cfg(test)]
mod r372_layout_tests {
    use super::clip_columns;
    use larp_core::i18n::display_width;

    #[test]
    fn long_ascii_value_does_not_invade_effect_column() {
        let text = clip_columns("DLSS where the card has it, else FSR", 24);
        assert_eq!(text, "DLSS where the card has…");
        assert!(display_width(&text) <= 24);
    }
    #[test]
    fn cjk_is_clipped_on_character_boundaries() {
        let text = clip_columns("畫質設定", 5);
        assert_eq!(text, "畫質…");
        assert_eq!(display_width(&text), 5);
    }
    #[test]
    fn r452_navigation_and_details_do_not_overlap() {
        use super::{COLUMNS, LABEL_AT, RIGHT_AT, VISIBLE};
        assert!(RIGHT_AT > LABEL_AT + 20);
        assert!(COLUMNS > RIGHT_AT + 30);
        assert_eq!(VISIBLE, 9);
        for (text, cols) in [
            ("Aspect ratio and sharpening", (RIGHT_AT - LABEL_AT - 1) as usize),
            ("Render size while an upscaler is on", (COLUMNS - RIGHT_AT - 2) as usize),
        ] {
            assert!(display_width(&clip_columns(text, cols)) <= cols);
        }
    }
    #[test]
    fn empty_and_single_column_are_bounded() {
        assert_eq!(clip_columns("anything", 0), "");
        assert_eq!(clip_columns("anything", 1), "…");
        assert_eq!(clip_columns("ok", 2), "ok");
    }
}
