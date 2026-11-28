# pallijob

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Build and release Firebase Hosting

Run the release build from the repository root with Flutter and Node.js available.

```sh
node tool/build_hosting_web.mjs
firebase emulators:start --only hosting --project demo-pallijob-hosting
```

The release build writes `build/web` with a generated version on the bootstrap and Dart entry-point URLs. Hosting revalidates files, including HTML, app assets, and the Flutter service-worker script. The Flutter worker retires existing Flutter caching workers when they update. Firebase Auth continues to use the site's existing browser storage. Keep the same production origin for returning users.

Check the local build in a fresh browser profile and in a profile that previously loaded an older build. Verify the root URL and refresh a nested URL. The Hosting emulator serves the frontend with its configured Firebase project. Use only an approved test account if testing against that project.

After approval, deploy the tested artifact to Hosting only.

```sh
firebase deploy --only hosting --project pallijob-1
```

## Student Community moderation runbook

Confirm who will review reports, how often they will check the queue, and how long they will retain report notes and hidden content before enabling Community for students. Use existing, authorized project IAM access and confirm the project and database before changing data. Report reasons, notes, and reporter UIDs are private operational data. Keep them out of screenshots, exports, and public messages. There is no in-app moderator role or scheduled review. [Firestore IAM](https://firebase.google.com/docs/firestore/security/iam)

### Review and act in the Firebase Console

1. In **Firestore Database → Data → Query builder**, query the `communityReports` collection. Filter `reviewState == pending`, order by `createdAt` ascending, and limit to 20. The queue uses the composite index in `firestore.indexes.json`. Resolve items to drain the oldest page. An IAM-authorized local tool can use a last-document cursor when it needs to page past pending items.
2. Open `communityPosts/{postId}`. For a comment report, open `communityPosts/{postId}/communityComments/{commentId}` and check the parent state. Use the IDs on the report to find the target. A report contains no automatic snapshot of the text. If the author deleted it, record that the evidence is unavailable.
3. To hide offending content, set only the target's `state` to the string `hidden`. This removes the record from student queries. Hiding a post also cuts off student access to its whole thread. Keep the original ID and ownership metadata. Hidden text remains available to authorized operators until handled under the retention policy. To contain sensitive text, an operator can remove the content fields after hiding it. Avoid restoring hidden or deleted records.
4. If a community write pause is appropriate, create or edit `communityRestrictions/{uid}` using the offending author's UID. Set `writesPausedUntil` to a Firestore **Timestamp**, with a defined end time. New posts, comments, and reports stop until expiry. Reads and author removal remain available. To lift a pause early, remove the restriction document. A malformed restriction record also blocks writes, so check the field type.
5. Resolve the report by setting `reviewState` to `resolved`, adding a Firestore timestamp `reviewedAt`, and recording a short `outcome` code such as `hidden`, `already_unavailable`, or `no_action`. Preserve the report and receipt while the target is reportable. Removing both reopens reporting for that account and target. If notes must be removed under retention policy, keep the minimal deduplication records.

The Console supports querying, opening the exact document path, editing these fields, and manually deleting individual documents with suitable IAM permissions. [Firestore Console](https://firebase.google.com/docs/firestore/using-console)

### Clean up a deleted thread

For a handful of replies, open the exact `communityComments` subcollection in the Console and delete the individual documents after confirming that the parent is `deleted`. For repeated cleanup, use an IAM-authorized local tool with Application Default Credentials and an explicitly selected project. The tool should take one reviewed post ID, verify that its state is `deleted`, then query at most 20 comments from that exact subcollection and batch-delete only those documents. Recheck the parent and repeat with a bounded number of batches per run. The first page advances as documents are removed. Stop on error or if the parent is no longer deleted. Keep the post tombstone and handle report and receipt retention separately. Do not use a database-wide collection-group scan or delete the parent from the Console as a shortcut. [Firestore deletion](https://firebase.google.com/docs/firestore/manage-data/delete-data) · [Application Default Credentials](https://firebase.google.com/docs/firestore/data-model)

### Verify student access and release readiness

Use an ordinary student test account in an authorized nonproduction environment. Refresh the feed and verify a hidden post is absent, its detail and comments are unavailable, and a hidden comment under a visible post disappears on refresh. Check that the student cannot read the report or edit moderation fields. An IAM Console view cannot verify student permissions. The Emulator suite covers rule denials and atomic report creation. Verify the indexes against a real nonproduction Firestore database before release. [Firestore Emulator differences](https://firebase.google.com/docs/emulator-suite/connect_firestore#how_the_cloud_firestore_emulator_differs_from_production)
