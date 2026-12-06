# PalliJob operator runbook

## Student Community moderation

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

## Abusive accounts and incidents

Use the existing Community write pause for Community abuse. Authorized operators can disable an account in Firebase Authentication when policy calls for account-wide suspension. Review active sessions and revoke them through the approved Firebase administrator workflow where needed. Rules evaluate the presented ID token, so confirm access has stopped using a controlled test account. There is no in-app moderator console or automatic suspension workflow.

Record the incident and assign an owner in the team's restricted system. Preserve necessary evidence without publishing reporter information, private messages, verification links, or user IDs. Where access control might be wrong, restrict access while reviewing the relevant rules and record provenance. Use the rollback guidance in the security guide. Limit production actions to reviewed and authorized operators.

## Usage and billing

Review Firestore reads and writes, Auth signup and email traffic, and Hosting bandwidth. Confirm who receives Firebase and billing notices and who can investigate or intervene. Budget alerts notify the team and do not cap spend. Review unusual signup spikes and Community activity against normal usage. Preserve evidence and use existing account and Community controls under policy. Automated moderation, automated billing responses, and employer approval are proposals.

## Link a student job referral to an employer

A student referral starts with no linked account. Signed-in users see the shared contact details and apply directly. The referral author and linked employer can both manage the listing after linking. Existing account roles stay the same.

1. Confirm the Firebase project and open the exact `jobs/{jobId}` document. Check that it has `referralAuthorId`, `permissionToShare: true`, and an active status. Older and newly posted active listings can omit `jobStatus`.
2. Independently verify that the employer represents the workplace and has agreed to receive applications for the listing. Confirm the account UID in Firebase Authentication and check that it has a verified email and a complete `users/{uid}` profile with `role: employer`. Use independently established employer contact details for verification. Treat any contact details or UID supplied by the student as listing information.
3. With authorized Firebase IAM access, set the listing's `employerId` to the verified account UID. Preserve the job ID, `createdAt`, and referral fields. Linking is a one-time assignment because subsequent applications and chats are bound to this UID. If an assignment is wrong after applications exist, close the listing and review the incident before creating a corrected listing.
4. Verify that the listing appears in the employer's job management screen and that a student sees the in-app application flow. Closing or deleting in the app sets `jobStatus` to `filled` or `deleted` and blocks new applications. Keep the document and its ownership fields to preserve application and chat history.
