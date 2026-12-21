# Decision Records

One numbered log holds both **architecture** decisions (ADR — structure, quality attributes,
dependencies, construction technique) and **operations** decisions (ODR — vendor/runtime
choices that don't shape the system's structure). They share a single numbering and the
`adr/` folder (kept deliberately, to avoid path churn); the `type:` frontmatter field tells
them apart. The taxonomy now carries **three** `type` values — `architecture`, `operations`,
and **`game-design`** (product / game-rule decisions: how the game plays, not how it's built).

| ADR | Title | Type | Status |
|-----|-------|------|--------|
| [001](001-event-sourcing-in-memory.md) | Event Sourcing In-Memory | architecture | Accepted |
| [002](002-decider-pattern.md) | Decider Pattern for Game Logic | architecture | Accepted |
| [003](003-htmx-polling.md) | HTMX with Polling for Real-Time | architecture | Accepted |
| [004](004-emlang-specification.md) | emlang for Behavior Specification | architecture | Accepted |
| [005](005-csv-questions.md) | CSV File for Questions | architecture | Accepted |
| [006](006-result-railway-oriented.md) | Error Handling via Result / Railway Oriented Programming | architecture | Accepted |
| [007](007-razor-components-static-ssr.md) | Razor Components in Static SSR as the Renderer | architecture | Accepted |
| [008](008-plausible-analytics.md) | Plausible Cloud for Analytics | operations | Superseded by 021 |
| [009](009-fly-io-hosting.md) | fly.io for Hosting | operations | Accepted |
| [010](010-github-repository.md) | GitHub for Repository Hosting | operations | Accepted |
| [011](011-github-actions-ci.md) | GitHub Actions for CI/CD | operations | Accepted |
| [012](012-difficulty-banded-deck.md) | Difficulty-Banded Deck Balancing | game-design | Accepted |
| [013](013-balanced-card-draw.md) | Balanced 21-Card Draw per Game | game-design | Accepted |
| [014](014-ralph-loop-over-goal.md) | Ralph Loop over Built-in /goal for Autonomous Pack Builds | operations | Accepted |
| [015](015-entydigt-santvarde.md) | Entydigt verifierbart santVärde per lott | game-design | Accepted |
| [016](016-generated-stratum-1-records.md) | Stratum-1 Records Are Build Artifacts Generated from the emlang Spec | architecture | Accepted |
| [017](017-generated-spec-tests.md) | Spec `tests:` Sections Are Compiled into xUnit Facts at Build Time | architecture | Accepted |
| [018](018-generated-decider-skeletons.md) | Decider Evolve/Decide Switch Skeletons Are Generated (CS8795 Seam) | architecture | Accepted |
| [021](021-cloudflare-web-analytics.md) | Cloudflare Web Analytics instead of Plausible Cloud | operations | Accepted |
| [022](022-declared-lifecycle-generated-guards.md) | The Lifecycle Is Declared in the Spec; Guards and Phase Folding Are Generated | architecture | Accepted |
| [023](023-deciders-guard-their-own-gates.md) | The Deciders Guard Their Own Gates; the Copy of a Rejection Is a Label | architecture | Accepted |
| [024](024-confirm-disabled-senders.md) | Three Promises of the Experience Model Are Kept: Confirm, Disabled with Its Reason, Only Who May Send It Can Send It | architecture | Accepted |
| [025](025-one-reader-typed-specs.md) | One Reader: the Generator Consumes the Emlang Library; the Specs Are Typed; a Spec That Does Not Lint Does Not Build | architecture | Accepted |
| [026](026-generated-random-histories.md) | A Test of Random Histories Is Generated for Every Model from What the Spec Declares | architecture | Accepted |
| [027](027-resolver-in-the-application.md) | The Resolver of the xm Package Says Which Commands a Viewer Is Shown and May Send; the Shipped Screens Are Held to It by a Conformance Test | architecture | Accepted |
| [028](028-declared-invariants.md) | Invariants Are Declared on the State Element; Their Predicates Are Generated and Checked on Every Random History | architecture | Accepted |
| [029](029-the-slice-is-the-type-of-a-body.md) | The Slice Is the Type of a Decide Body | architecture | Accepted |
| [030](030-records-and-state-generated-from-types.md) | The Records and the State Are Generated from `types:` and the State Element | architecture | Accepted |
| [031](031-the-host-sends-next-and-end.md) | The Host Sends "Next" and "End"; the Event Models Follow the Product | architecture | Accepted |
