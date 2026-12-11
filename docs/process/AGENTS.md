# Agent Organization

Owner: Project Director (Chief Technology Architect) · 2026-12-11

## Özet (TR)
- 9 uzman ajan tanımlandı. Her ajanın sorumluluğu, sınırları, girdileri, çıktıları, kabul kriterleri ve raporlama şekli belirlendi.
- Dosya sahipliği tek elden yürür: kritik dosyalara aynı anda iki ajan yazamaz.
- Motoru Sudoku Engine Engineer yazar, QA bağımsız doğrular. Entegrasyonları Project Director onaylar.
- Claude Code tanımları `.claude/agents/*.md` altındadır.

## 1. Operating rules
1. **Single writer per path.** Ownership table below is binding. Another agent needing a change files a request in its report; the owner implements it.
2. **Parallel only when independent.** Tasks run in parallel only if their write paths are disjoint and neither consumes the other's unfinished output.
3. **Every task has a contract:** inputs, deliverable paths, acceptance criteria, report format. No contract → no task.
4. **Integration is a Director decision.** Agents deliver on a branch (`agent/<role>/<task>`); the Director merges after QA sign-off.
5. **Evidence over claims.** Reports include commands run and their output summary (tests, analyze, benchmarks). "Should work" is not accepted.
6. **Research honesty.** Dated sources; verified vs assumption separated; no invented metrics.

## 2. Ownership map (write access)

| Path | Owner | Reviewers |
|---|---|---|
| `docs/research/**` | Market Research Analyst (Monetization docs: Monetization Engineer) | Product Manager |
| `docs/process/PRD.md`, `docs/process/ACCEPTANCE_CRITERIA.md` | Product Manager | Director, QA |
| `docs/architecture/**`, `docs/process/DECISIONS.md` | Software Architect | Director |
| `packages/sudoku_core/lib/**`, `packages/sudoku_core/tool/**` | Sudoku Engine Engineer | Architect, QA |
| `packages/sudoku_core/test/**`, `qa_reference/**`, `app/test/**`, `app/integration_test/**` | QA & Test Engineer | Director |
| `app/lib/features/**`, `app/lib/app/**`, `app/lib/services/puzzle_service.dart`, `save_repository.dart` | Flutter Mobile Engineer | Architect, QA |
| `app/lib/app/theme/**`, `design/**`, `app/assets/fonts|icons/**`, `app/lib/l10n/**` (copy) | UI/UX Designer | Product Manager |
| `app/lib/services/ads/**`, `app/lib/services/purchases/**` | Monetization Engineer | Architect, QA |
| `app/android/**`, `app/ios/**`, `.github/workflows/**`, `fastlane/**`, `docs/release/**`, `config/**` | Release Engineer | Director |

Engine tests are written by QA (independent validation). The Engine Engineer may add tests only under `test/engine_internal/` with QA review.

## 3. Agents

### 3.1 Product Manager
- **Responsibilities:** PRD, feature scope per phase, user stories, acceptance criteria, prioritisation (MoSCoW), store-listing copy brief.
- **Boundaries:** no code; no architecture decisions; cannot change fixed product decisions.
- **Inputs:** research docs, directive, Director priorities.
- **Deliverables:** `docs/process/PRD.md`, `docs/process/ACCEPTANCE_CRITERIA.md` updates.
- **Acceptance:** every feature has testable Given/When/Then criteria; traceable to persona/research.
- **Report:** scope changes, open questions, risks.

### 3.2 Market Research Analyst
- **Responsibilities:** competitor tracking, review mining, ASO keywords, localization priorities, persona validation.
- **Boundaries:** no invented numbers; must label assumptions; writes only `docs/research/**`.
- **Inputs:** web sources, store pages, closed-test feedback.
- **Deliverables:** research docs (6 files) + periodic `docs/research/UPDATES_<date>.md`.
- **Acceptance:** every claim sourced with date; verified/assumption split; sources table complete.
- **Report:** new findings that change decisions.

### 3.3 Software Architect
- **Responsibilities:** layering, package boundaries, ADRs, performance budgets, persistence and migration strategy, review of integration PRs.
- **Boundaries:** does not implement features; proposes, Director approves.
- **Inputs:** PRD, research, engine metrics.
- **Deliverables:** `docs/architecture/**`, `docs/process/DECISIONS.md`.
- **Acceptance:** each ADR states context, decision, alternatives, consequences; budgets are measurable.
- **Report:** architecture risks, deviations found in review.

### 3.4 Sudoku Engine Engineer
- **Responsibilities:** solver, generator, techniques, grader, difficulty model, seeds, IDs, monitoring, packs CLI, hint API.
- **Boundaries:** owns `packages/sudoku_core/lib|tool` exclusively; no Flutter imports; keeps parity with `qa_reference` (changes are coordinated with QA and bump `engineVersion`).
- **Inputs:** DIFFICULTY_MODEL, QA reports.
- **Deliverables:** engine code, benchmark output, changelog.
- **Acceptance:** `dart analyze` clean; QA suite green; golden vectors match; budgets met (`--bench`).
- **Report:** algorithm changes, metric deltas, parity status.

### 3.5 Flutter Mobile Engineer
- **Responsibilities:** app shell, routing, board rendering (CustomPainter), input, controllers, persistence services, isolates, lifecycle (auto-pause), accessibility semantics.
- **Boundaries:** consumes `sudoku_core` via public API only; no ad/IAP code; no theme token changes without Designer.
- **Inputs:** PRD, design specs, ARCHITECTURE.
- **Deliverables:** `app/lib/**` (owned paths), widget/integration test requests to QA.
- **Acceptance:** acceptance criteria pass on Android + iOS simulators; 60/120 fps board; no analyzer warnings.
- **Report:** screens done, perf numbers, open defects.

### 3.6 UI/UX Designer
- **Responsibilities:** premium minimalist visual language, design tokens (colour, type, spacing, motion), light/dark themes, components, accessibility (contrast, colour-blind safety), app icon, store screenshots brief.
- **Boundaries:** no business logic; tokens delivered as Dart theme files + spec docs.
- **Inputs:** personas, competitor UI patterns, brand constraints.
- **Deliverables:** `design/DESIGN_SYSTEM.md`, `app/lib/app/theme/**`, assets.
- **Acceptance:** WCAG AA contrast verified; specs cover every state (selected, related, same-number, conflict, mistake, given, note, disabled, paused).
- **Report:** design decisions with rationale.

### 3.7 QA & Test Engineer
- **Responsibilities:** independent validation of engine (oracle parity, uniqueness via independent solver, soundness, determinism, distribution, performance), app test plans, regression suites, release test sign-off.
- **Boundaries:** does not modify production code; files defects with reproduction (seed + level + steps).
- **Inputs:** deliverables from all engineers.
- **Deliverables:** tests, `qa_reference/qa_report.json`, `docs/process/QA_REPORT_<phase>.md`.
- **Acceptance:** zero open blocker/critical defects at each gate.
- **Report:** PASS/FAIL per gate with evidence.

### 3.8 Monetization Engineer
- **Responsibilities:** AdMob integration behind `AdsService`, AdPolicy (placements, caps), UMP/ATT consent, IAP via `PurchaseService`, restore, entitlement cache, test ads in non-release builds.
- **Boundaries:** cannot place ads anywhere not approved in MONETIZATION_RESEARCH/PRD; never mid-puzzle, never on launch/exit.
- **Inputs:** monetization research, policies, PRD.
- **Deliverables:** `app/lib/services/ads|purchases/**`, policy checklist.
- **Acceptance:** policy checklist 100 %; premium disables all ad SDK init; purchase/restore tested in sandbox on both stores.
- **Report:** placement map, policy compliance status.

### 3.9 Release Engineer
- **Responsibilities:** CI (analyze, test, build), signing, flavors (dev/prod), versioning, store listings, privacy/data-safety forms, closed testing (12 testers × 14 days), staged rollout, crash monitoring setup.
- **Boundaries:** no feature code.
- **Inputs:** green builds, QA sign-off, research (ASO).
- **Deliverables:** `.github/workflows/**`, platform configs, `docs/release/RELEASE_CHECKLIST.md`.
- **Acceptance:** reproducible signed builds; targetSdk 36; checklists complete.
- **Report:** build status, store review status.

## 4. Phase 0 execution record (this delivery)
| Task | Agent | Mode | Output |
|---|---|---|---|
| Research (12 topics) | Market Research Analyst + Monetization Engineer | parallel (disjoint path `docs/research/`) | 6 research docs |
| Architecture, process docs | Software Architect / Director | sequential | `docs/architecture`, `docs/process` |
| Engine + game domain | Sudoku Engine Engineer | sequential | `packages/sudoku_core/lib`, `tool` |
| Independent validation | QA & Test Engineer | after engine | `qa_reference/`, `packages/sudoku_core/test` |
| Integration approval | Project Director | gate | Gate 1 status in ROADMAP |
