# AGENTS.md

<!-- project-starter:begin -->
Project Starter manages this block; add project rules after it. Project rules
take precedence over this block and the foundation pages wherever they differ.

- Keep durable guidance and non-derivable context in [memory](memory/README.md),
  and designs, decisions, and research in [docs](docs/README.md). Before
  non-trivial work or writing memory, search with `bin/knowledge search "term"`
  or `bin/knowledge query "question" --no-rerank`, then read results with
  `bin/knowledge get <path> -l 80`. Markdown sources are authoritative.
- If configured QMD fails, follow `~/AGENTS.md` for a failed knowledge search,
  repairing it as
  [search failures](docs/foundation/knowledge-search.md#search-failures)
  describes.
- Follow the [engineering policy](docs/foundation/engineering-policy.md):
  fewer dependencies, red-green tests for behavior changes, cohesive files and
  pages, checkout-isolated validation, and the latest stable toolchains.
- Run [checks](docs/foundation/engineering-policy.md#checks) by change:
  `bin/check --documents-only` for text, the relevant checks while editing
  code, and `bin/check --full` before merging or releasing production code
  unless an enforced CI gate runs it. Reuse passing results.
- Keep accepted decisions separate from proposals, and keep generated caches
  out of Git. Keep secrets out of public repositories only; a private one may
  commit them.
- Run `bin/setup` after cloning, `bin/doctor` to diagnose setup, and
  `bin/qmd-index` after uncommitted knowledge edits. Managed files listed in
  `.project-starter.json` change only through Project Starter or a recorded
  override with its reason.
<!-- project-starter:end -->

## Project

Pantry Dates is a SwiftUI app for iPhone and iPad, backed by GRDB/SQLite, in
`ios/`, with its own [rules](ios/AGENTS.md) and [guide](docs/ios-app.md). The
[development workflow](docs/development-workflow.md) describes its checks and
releases. Its App Store record and API key are in
[App Store release](memory/reference-app-store-release.md).

- **Mac checks:** run `bin/check --full` on a Mac before every push that
  changes `ios/`, Markdown aside. Hosted CI can't check the app, and the push
  gate refuses such a push without a recorded pass.
- **Bundle:** improve the `ios-app` bundle's tooling in Project Starter, never
  in this repository's copy.
- **Privacy:** this repository is public, and the app promises to keep food
  names and notes on the device. Keep them out of its reports and logs, and
  out of issues, docs, and commits.
