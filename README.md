# Pantry Dates

A simple iOS app to track pantry items and their expiration dates.

## Features

- **Pantry and fridge**: Food in each, soonest to expire first, with what
  expired or soon will standing out in words and color
- **Several dates**: Each of a food's expiration dates is finished or removed on
  its own
- **Suggestions**: Typing a new food's name suggests every food added before
- **Clip art**: Every food gets a drawing that matches its name, on the device,
  or one you choose
- **Flags, notes, and search**: Flag food, show only what is flagged, and search
  both lists
- **Finished history**: Review finished food with the date it expired, delete
  it, or add it again
- **Wide screens**: iPhone Duo's inner display and a large iPhone in landscape
  show a food's details beside the list
- **Export and feedback**: Share the SQLite database or message the developer
  from the Food screen's More menu

## Technical Details

- Built with SwiftUI for iPhone, in Swift 6
- Uses [GRDB.swift](https://github.com/groue/GRDB.swift) for SQLite database storage
- Database migrations that carry food over from every version
- Uses the [clip art](docs/clip-art/README.md) it shares with
  [Groceries](https://github.com/jubishop/groceries), and Apple's on-device
  model to match names that the set doesn't list
- Reports crashes and errors to Sentry, without food names or notes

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
- `Packages/ClipArt/` and `docs/clip-art/`: the shared drawings and the code that
  matches them to names, from its `clip-art` bundle.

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
