# Pantry Dates

A simple iOS app to track pantry items and their expiration dates.

## Features

- **Track Items**: Add pantry and fridge items with names, notes, and dates
- **Multiple Dates**: Store more than one expiration date for the same item
- **Sort by Date**: Items are sorted with the oldest expiration dates first
- **Search and Filter**: Search items and toggle the flag filter from the toolbar
- **Flag Items**: Swipe right on any current item to flag it for attention
- **Finish Items**: Mark one expiration date as finished without losing item history
- **Finished History**: Review finished items, delete them, or re-add them
- **Icons**: Use Lucide food icons with Apple Intelligence suggestions
- **Export**: Share a local SQLite database export from the current-items toolbar
- **Feedback**: Send a message to the developer from the current-items toolbar

## Technical Details

- Built with SwiftUI for iPhone and iPad, in Swift 6
- Uses [GRDB.swift](https://github.com/groue/GRDB.swift) for SQLite database storage
- Database migrations for schema versioning
- Uses Foundation Models for structured icon suggestions
- Uses Lucide SVG icons stored in the asset catalog
- Reports crashes and errors to Sentry, without food names or notes
- See `NOTICE` for third-party asset attribution

## Requirements

- iOS 27+
- Xcode 27+

## Layout

- `ios/`: the app, its `PantryDatesKit` Swift package, and their tests. The
  [iOS app guide](docs/ios-app.md) describes them and how to run the app.
- `Packages/AppTelemetry/`, `bin/`, and `docs/ios-app/`: shared Sentry, check,
  and release tooling from
  [Project Starter](https://github.com/jubishop/project-starter)'s `ios-app`
  bundle.

## Support and Privacy

- Support: https://github.com/jubishop/pantrydates/issues
- Privacy Policy: https://github.com/jubishop/pantrydates/blob/main/PRIVACY.md

## Project maintenance

Run `bin/setup` to prepare local knowledge search and Git hooks. It needs
Git, Python 3, and QMD, plus direnv when the project has an `.envrc`. Install
ShellCheck for checks.

Use `bin/check --documents-only` for Markdown changes, `bin/check` for
foundation static checks, and `bin/check --full` to add the application checks
listed in the [development workflow](docs/development-workflow.md).
Use `bin/doctor` to inspect setup. Keep application tools out of routine checks.

- [Memory](memory/README.md): durable project guidance and context.
- [Documents](docs/README.md): designs, decisions, research, and reference guides.
- [Git remotes](docs/git-remotes.md): existing hosts and fresh-clone push setup.
