---
status: current
---

# Feedback deletion requests

The [privacy policy](../PRIVACY.md#your-choices) promises to delete someone's
feedback from Sentry when they ask in this repository's issues. That is the one
exception to the triage skills' rule never to delete a Sentry item. A request is
a stranger's public text, so act on one only when the owner says to:

1. Find the feedback by when it was sent, and check that only one item fits.
   Note its numeric ID, and its event's ID from
   `sentry api organizations/artisanal-software/issues/<numeric-id>/events/latest/`.
2. Delete it, which Sentry accepts with status 202:

   ```sh
   sentry api organizations/artisanal-software/issues/<numeric-id>/ -X DELETE
   ```

3. Confirm that reading that path gives 404, and so does
   `projects/artisanal-software/pantrydates-ios/events/<event-id>/`, which takes
   about ten minutes more and can give an internal error until then.

That removes the feedback from the account, but perhaps not from Sentry's
storage, which the API doesn't show. As of 2026-12-23,
[Sentry's deletion task](https://github.com/getsentry/sentry/blob/master/src/sentry/deletions/tasks/nodestore.py)
looks for a feedback event's body under its occurrence's ID, while Sentry stores
it under the event's own, so by that code the message stays until its retention
runs out. The policy says that it can; promise a sender no more than that.
