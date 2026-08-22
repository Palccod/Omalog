# Daylog for Omarchy

A screen-time dashboard for the Omarchy bar. Click the calendar icon and a popup
panel shows where your time on this computer goes — which apps, which categories,
which hours of the day. Today, this week, this month. All local, no cloud.

Built as an [Omarchy](https://omarchy.org) Quickshell plugin, powered by
[ActivityWatch](https://activitywatch.net).

## What it does

The plugin reads ActivityWatch's local database directly (`aw-server-rust`'s
SQLite file) and renders the same picture the Daylog TUI gives you, as a bar
popup:

- **Today** — active time, longest focus stretch, best 3-hour window, and how
  today's categories compare to your usual week (pattern shift). A full-width
  timeline barcode of the day so far, colored by category. Top apps, categories,
  and domains. An hourly activity chart with the daylog "activity spectrum"
  (warm at dawn, violet at midnight).
- **Week** — total active time, daily average, and best day for the current
  Mon–Sun week. Seven horizontal bars stacked by category, with the peak day
  marked. Top apps, categories, and domains over the last 7 days.
- **Month** — total, daily average over active days, and best day of the last 30
  days. A GitHub-style year heatmap of daily activity. Top apps, categories, and
  domains over the last 30 days.

Tabs are clickable, and also respond to <kbd>1</kbd>–<kbd>3</kbd> and
<kbd>←</kbd>/<kbd>→</kbd>. Data refreshes live while the panel is open (today
every 5 s, week/month every 30 s).

## Requirements

- [Omarchy](https://omarchy.org) (Quickshell-based shell)
- Python 3 (stdlib only — no pip packages)
- **[ActivityWatch](https://activitywatch.net) tracking**, which this plugin
  reads but does not run itself:
  - `aw-server-rust` — install `activitywatch-bin` from the AUR
  - `awatcher` — window/AFK watcher for Wayland, prebuilt binary from
    [2e3s/awatcher releases](https://github.com/2e3s/awatcher/releases)

  The one-command setup installs both and enables their systemd user
  services:

  ```sh
  git clone https://github.com/Palccod/daylog.git
  daylog/setup/setup-tracking.sh
  ```

  It is safe to re-run and never touches existing tracking data (the
  database lives at `~/.local/share/activitywatch/aw-server-rust/sqlite.db`).
- **Optional:** the [ActivityWatch Web Extension](https://activitywatch.net/downloads/#extensions)
  in your browser — without it the "Top Domains" lists stay empty.

## Install

```sh
omarchy plugin add https://github.com/Palccod/daylog.git --enable
```

Then find "Daylog" in your bar (default section: center). Move it with:

```sh
omarchy bar move palccod.daylog --section right
```

## Usage

- **Left-click** the bar icon to open/close the panel
- **1 / 2 / 3** jump to Today / Week / Month
- **← / →** cycle tabs
- **Esc** closes the panel
- The bar icon tooltip shows your active time so far today

The panel can also be driven from the CLI / scripts:

```sh
omarchy shell palccod.daylog.panel toggle   # or open / close
```

## How it works

```
manifest.json            plugin manifest (service + bar-widget)
BarWidget.qml            the bar button (icon + tooltip)
Panel.qml                the popup panel: tabs, keyboard, states
Service.qml              data fetching, refresh timers, state
Model.js                 formatting + color helpers
daylog_data.py           reads the ActivityWatch SQLite DB and runs the
                         daylog data pipeline (flood, AFK intersect,
                         categorization, KPIs, aggregation) — stdlib only
components/              TabBar, KpiStrip, SectionLabel, TopList,
                         TimelineBarcode, HourlyChart, StackedWeekBars,
                         YearHeatmap
setup/                   optional one-command setup of the ActivityWatch
                         tracking backend (systemd units + install script)
```

The data pipeline is a faithful port of Daylog's Rust one: window events are
flooded with a 5-second pulse, intersected with non-AFK periods, categorized by
regex rules (Work / Media / Comms / Browsing / …), and aggregated into apps,
categories, and domains. Queries are read-only against the SQLite file.

To use a browser-extension web watcher (for the domains lists), install the
ActivityWatch Web Extension for your browser.

## Developing

Clone straight into the plugins dir and iterate — changes hot-reload:

```sh
git clone https://github.com/Palccod/daylog.git \
  ~/.config/omarchy/plugins/palccod.daylog
omarchy plugin validate ~/.config/omarchy/plugins/palccod.daylog
omarchy-shell shell rescanPlugins
```

The data helper can be tested standalone:

```sh
python3 daylog_data.py status   # is ActivityWatch's DB there?
python3 daylog_data.py today    # today's full JSON payload
python3 daylog_data.py week     # current ISO week
python3 daylog_data.py month    # 30-day stats + year heatmap
```

## Credits & license

MIT — see [LICENSE](./LICENSE).

This plugin is fully standalone: none of its code is derived from or talks to
the Daylog TUI. It is a from-scratch Quickshell/QML + Python reimplementation of
the wonderful terminal app [Daylog](https://github.com/Manas-Kenge/Daylog) by
**Manas-Kenge** — its data pipeline, KPI definitions, category rules, and visual
language (the activity spectrum, category colors, the three-tab dashboard) are
all reimplementations of that project's behavior. **Special thanks to
Manas-Kenge for building Daylog and open-sourcing it** — without it this plugin
would not exist.

Plugin structure conventions follow the Omarchy plugin ecosystem, with
[Sandman](https://github.com/lgse/sandman),
[Omarchy-Spotify](https://github.com/stappmus/Omarchy-Spotify), and
[omaconnect](https://github.com/jitendradara12/omaconnect) used as references.

Tracking itself is plain [ActivityWatch](https://activitywatch.net) (MPL-2.0),
installed from your distro's packages or upstream releases — see
[Requirements](#requirements). Nothing ActivityWatch-related is bundled with or
downloaded by this plugin.
