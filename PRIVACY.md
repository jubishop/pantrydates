# Pantry Dates Privacy Policy

Last updated: December 26, 2026

Pantry Dates keeps the food you enter on your device. Versions after 1.0 send
the developer reports of crashes and other problems, which don't say who you are
and never include your food's names or notes, and the feedback you choose to
send. You can [turn the reports off](#your-choices). Version 1.0 sends nothing,
and two [early test builds](#early-test-builds) send more.

The app has no accounts, ads, or tracking, and your data is never sold.

## Data Sent to the Developer

Pantry Dates sends this data to Sentry, a service that stores it for the
developer, who uses it only to find and fix problems and improve the app.

- **Crash reports:** what kind of crash it was and where in the app's code it
  happened, or that iOS closed the app, such as for using too much memory.
- **Performance reports:** when the app hangs, or uses too much of the
  processor or disk, for how long or how much, and where in the app's code.
- **Error reports:** what the app was doing when something failed, such as
  saving a food, the error's code, and where in the app's code it was reported.
- **Feedback:** the message you write in Send Feedback. It is sent only when you
  tap Send, so leave out anything you don't want to share.

Each of these can also include technical details: the app's version, the
device's model, its iOS version, its language, region, and time zone settings,
its state, such as free memory, battery level, and type of network connection,
the kind of screen on display, and what happened just before, such as which
kinds of screens and controls were used, without the text on them.

Apart from what you write in feedback, none of them includes your name, email
address, or an ID for you or your device. Sentry doesn't keep the internet
address they come from, or a location worked out from it.

## How Reports and Feedback Are Handled

- **Sentry** keeps each one for up to 90 days, and in its backups for up to 14
  days more. Its [terms](https://sentry.io/terms/) require it to protect them.
  They let it use them to provide and improve its service, and use parts that
  can't identify anyone for its other business purposes.
- **AI services** may read them for the developer. Sentry's own AI sorts each
  feedback message as it arrives, and others, such as Anthropic's Claude, help
  work out what went wrong. They may keep and use what they read, as their own
  terms allow.
- **Public issues:** the developer tracks problems and requests in the app's
  public issue tracker on GitHub. An issue may describe a report or your
  feedback in other words, without quoting you or giving personal details, and
  can stay there after Sentry's copy is gone.

## Your Choices

Send Problem Reports, in the More menu on the Food screen, is on unless you turn
it off. Versions after 2.0 also show it when your food can't be opened or
updated, on the screen that says so. While the switch is off, the app sends no
crash, performance, or error reports. Turning it off takes effect at once, and
deletes the reports still waiting on your device. If the app can't delete one,
it holds back everything, feedback included, and tries again each time it opens.
Reports already sent aren't taken back, and are kept as described above.

Feedback still goes when you tap Send. While the switch is off, it includes your
message and the technical details above, except what happened just before.
Feedback already waiting on your device is still sent, with the details it had
when you tapped Send.

Deleting the app also stops reports, and deletes everything the app stores on
your device.

To have your feedback deleted sooner, ask through the issue tracker under
[Contact](#contact), and say when you sent it. Issues are public, so leave out
anything private. The developer then deletes it from their Sentry account, but
Sentry can keep the message in its own storage and backups until the times above
run out, and an AI service can keep its copy as its terms allow. Other reports
can't be deleted on request, since nothing in them says whose they are.

## Data Stored on Your Device

Pantry Dates stores what you enter in a database on your device:

- Food names, notes, and expiration dates
- Whether each food is in the pantry or fridge, and whether it is flagged
- Finished food, and when you finished it
- The drawing each food shows

When you delete a food, its name stays on your device so the app can suggest it
again. Once the food is gone from Finished too, you can remove its name: swipe
its suggestion away when you add a food.

The first time the app opens after an update that changes its database, as
updating from version 1.0 does, it keeps a copy of the old database on your
device, in case the update goes wrong. It deletes the copy the first time you
open the app after 30 days.

Reports and feedback also wait on your device until they can be sent, and the
app remembers whether you turned reports off.

## Drawings

Each food shows a drawing that the app picks from its name, unless you choose
one. The app looks for the name in its own list, and otherwise can ask Apple's
on-device language model. Both happen on your device, and the developer doesn't
receive the names.

## Exporting Data

You can export a copy of the database. You control where it goes, and the
developer doesn't receive it unless you send it. The app also keeps your latest
export in its temporary files, until you export again or iOS clears them.

## iCloud and Backups

Pantry Dates doesn't sync to a server. Your device's backups, which Apple
manages, may include the app's data, depending on your settings.

## Early Test Builds

Two TestFlight builds of version 1.0.1, 24 and 25, came before some of these
protections. They have no switch to turn reports off. They also report each
time the app opens, and send a random ID for the installed app and a code made
from an ID for the device. Their crash reports could include a few characters of
text the app was using. Later builds have the switch, and send none of this.

## Contact

For questions or support, use the GitHub issue tracker:

https://github.com/jubishop/pantrydates/issues
