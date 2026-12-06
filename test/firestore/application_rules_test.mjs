import { ownershipOnlyRules } from './ownership_only_rules.mjs';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { fileURLToPath } from 'node:url';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  collectionGroup,
  deleteDoc,
  deleteField,
  doc,
  getDoc,
  getDocs,
  getDocsFromServer,
  limit,
  onSnapshot,
  orderBy,
  query,
  serverTimestamp,
  setDoc,
  startAfter,
  updateDoc,
  where,
  writeBatch,
} from 'firebase/firestore';

const root = new URL('../../', import.meta.url);
const rules = fs.readFileSync(
  fileURLToPath(new URL('firestore.rules', root)),
  'utf8',
);
const projectId = 'demo-pallijob-rules-test';
const mode = process.env.PALLIJOB_RULE_TEST_MODE;
const ownershipOnly = mode === 'ownership-only';
if (process.env.PALLIJOB_RULE_TEST_PROJECT !== projectId ||
    process.env.GCLOUD_PROJECT !== projectId ||
    process.env.FIRESTORE_EMULATOR_HOST !== '127.0.0.1:8187' ||
    !['enforced', 'ownership-only'].includes(mode)) {
  throw new Error('Run npm --prefix test/firestore test to start the dedicated rules emulator.');
}
const jobACreatedAt = new Date('2026-10-01T00:00:00Z');
const environment = await initializeTestEnvironment({
  projectId,
  firestore: {
    host: '127.0.0.1',
    port: 8187,
    rules: ownershipOnly ? ownershipOnlyRules(rules) : rules,
  },
});

try {
  await environment.clearFirestore();
  await environment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await Promise.all([
      setDoc(doc(db, 'users/employer-a'), {
        role: 'employer',
        fullName: 'Employer A',
        companyName: '\u3000PalliJob Cafe\u00a0',
        businessName: 'Legacy Cafe',
        email: 'private@example.test',
      }),
      setDoc(doc(db, 'users/employer-b'), {
        role: 'employer',
        fullName: 'Employer B',
        companyName: '\u3000\u00a0',
        businessName: '\t부산 카페\n',
      }),
      setDoc(doc(db, 'users/student-a'), { role: 'student', fullName: 'Student A' }),
      setDoc(doc(db, 'users/student-b'), { role: 'student', fullName: 'Student B' }),
      setDoc(doc(db, 'users/student-new'), { role: 'student', fullName: 'Student New' }),
      setDoc(doc(db, 'users/student-atomic'), {
        role: 'student',
        fullName: '김민지',
      }),
      setDoc(doc(db, 'jobs/job-a'), {
        employerId: 'employer-a',
        title: 'Employer A job',
        createdAt: jobACreatedAt,
      }),
      setDoc(doc(db, 'jobs/job-b'), {
        employerId: 'employer-b',
        title: 'Employer B job',
      }),
      setDoc(doc(db, 'applications/job-a_student-a'), {
        jobId: 'job-a',
        studentId: 'student-a',
        employerId: 'employer-a',
        verifiedEmployerId: 'employer-a',
        status: 'pending',
        dateApplied: new Date('2026-11-01T00:00:00Z'),
      }),
      setDoc(doc(db, 'applications/job-a_student-b'), {
        jobId: 'job-a',
        studentId: 'student-b',
        employerId: 'employer-a',
        status: 'pending',
        dateApplied: new Date('2026-11-02T00:00:00Z'),
      }),
      setDoc(doc(db, 'applications/job-b_student-b'), {
        jobId: 'job-b',
        studentId: 'student-b',
        employerId: 'employer-b',
        verifiedEmployerId: 'employer-b',
        status: 'pending',
        dateApplied: new Date(),
      }),
      setDoc(doc(db, 'applications/job-b_student-mismatch'), {
        jobId: 'job-b',
        studentId: 'student-b',
        employerId: 'employer-a',
        status: 'pending',
        dateApplied: new Date(),
      }),
      setDoc(doc(db, 'applications/legacy-job-a_student-b'), {
        jobId: 'job-a',
        employerId: 'employer-a',
        studentId: 'student-b',
        status: 'pending',
        dateApplied: new Date(),
      }),
      setDoc(doc(db, 'applications/missing-job_student-a'), {
        jobId: 'missing-job',
        studentId: 'student-a',
        status: 'pending',
        dateApplied: new Date(),
      }),
      setDoc(doc(db, 'applications/deleted-job_student-a'), {
        jobId: 'deleted-job',
        studentId: 'student-a',
        employerId: 'employer-a',
        status: 'pending',
        dateApplied: new Date(),
      }),
      setDoc(doc(db, 'applications/deleted-parent_student-a'), {
        jobId: 'job-a',
        studentId: 'student-a',
        employerId: 'employer-a',
        status: 'pending',
        dateApplied: new Date(),
      }),
    ]);
    await setDoc(
      doc(db, 'applications/deleted-parent_student-a/messages/orphan'),
      {
        senderId: 'student-a',
        receiverId: 'employer-a',
        content: 'Orphaned message',
        timestamp: new Date('2000-01-01T00:00:00.000Z'),
      },
    );
    await deleteDoc(doc(db, 'applications/deleted-parent_student-a'));
  });

  const employerA = environment.authenticatedContext('employer-a', { email_verified: true }).firestore();
  const employerB = environment.authenticatedContext('employer-b', { email_verified: true }).firestore();
  const studentA = environment.authenticatedContext('student-a', { email_verified: true }).firestore();
  const studentB = environment.authenticatedContext('student-b', { email_verified: true }).firestore();
  const studentNew = environment.authenticatedContext('student-new', { email_verified: true }).firestore();
  const studentAtomic = environment.authenticatedContext('student-atomic', { email_verified: true }).firestore();


  const signedOut = environment.unauthenticatedContext().firestore();

  const postsPath = 'communityPosts';
  const studentPost = doc(studentA, postsPath, 'A'.repeat(20));
  const hiddenPostId = 'H'.repeat(20);
  const deletedPostId = 'D'.repeat(20);
  const otherPostId = 'B'.repeat(20);
  const newPost = {
    authorUid: 'student-a',
    category: 'general',
    title: 'A student question',
    body: 'First line.\nSecond line.',
    createdAt: serverTimestamp(),
    state: 'visible',
  };
  await environment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    for (const [id, state] of [[hiddenPostId, 'hidden'], [deletedPostId, 'deleted'], [otherPostId, 'visible']]) {
      await setDoc(doc(db, postsPath, id), {
        ...newPost,
        authorUid: 'student-b',
        category: 'korean_life',
        state,
        createdAt: new Date('2026-01-01T00:00:00Z'),
      });
    }
  });
  const noProfile = environment.authenticatedContext('community-missing-profile', { email_verified: true }).firestore();
  const newestPosts = (db, ...constraints) => query(
    collection(db, postsPath),
    where('state', '==', 'visible'),
    orderBy('createdAt', 'desc'),
    ...constraints,
  );
  for (const [db, uid] of [[employerA, 'employer-a'], [signedOut, 'student-a'], [noProfile, 'community-missing-profile']]) {
    await assertFails(setDoc(doc(db, studentPost.path), { ...newPost, authorUid: uid }));
    await assertFails(getDoc(doc(db, postsPath, otherPostId)));
    await assertFails(getDocs(newestPosts(db, limit(20))));
  }
  for (const invalid of [
    { authorUid: 'student-b' },
    { category: 'fake_category' },
    { title: ' ' },
    { title: '한'.repeat(121) },
    { title: ' Leading space' },
    { body: 5 },
    { body: '한'.repeat(2001) },
    { body: '\u3000\n' },
    { createdAt: new Date(0) },
    { state: 'hidden' },
    { moderator: true },
    { displayName: 'Another person' },
  ]) {
    await assertFails(setDoc(studentPost, { ...newPost, ...invalid }));
  }
  const { body: omittedBody, ...missingBody } = newPost;
  await assertFails(setDoc(studentPost, missingBody));
  await assertFails(setDoc(doc(studentA, postsPath, 'invalid-id'), newPost));
  await assertSucceeds(setDoc(studentPost, { ...newPost, title: '한'.repeat(120), body: '한'.repeat(2000) }));
  const storedPost = await assertSucceeds(getDoc(doc(studentB, studentPost.path)));
  assert.equal(storedPost.data().authorUid, 'student-a');
  assert.equal(storedPost.data().body.length, 2000);
  await assertFails(getDoc(doc(studentA, postsPath, hiddenPostId)));
  await assertFails(getDoc(doc(studentB, postsPath, deletedPostId)));
  await assertFails(getDocs(newestPosts(studentA)));
  await assertFails(getDocs(newestPosts(studentA, limit(21))));
  await assertFails(getDocs(query(collection(studentA, postsPath), limit(20))));
  await assertFails(getDocs(query(collection(studentA, postsPath), where('state', '==', 'hidden'), limit(20))));
  const firstPostPage = await assertSucceeds(getDocs(newestPosts(studentA, limit(1))));
  assert.deepEqual(firstPostPage.docs.map((post) => post.id), [studentPost.id]);
  const nextPostPage = await assertSucceeds(getDocs(newestPosts(studentA, startAfter(firstPostPage.docs[0]), limit(1))));
  assert.deepEqual(nextPostPage.docs.map((post) => post.id), [otherPostId]);
  const koreanLife = await assertSucceeds(getDocs(newestPosts(
    studentA, where('category', '==', 'korean_life'), limit(20),
  )));
  assert.deepEqual(koreanLife.docs.map((post) => post.id), [otherPostId]);
  await assertFails(updateDoc(studentPost, { title: 'Edited' }));
  await assertFails(updateDoc(studentPost, { state: 'hidden' }));
  await assertFails(deleteDoc(studentPost));
  await assertFails(updateDoc(doc(studentB, studentPost.path), { title: 'Edited by another student' }));
  await assertFails(deleteDoc(doc(studentB, studentPost.path)));
  await assertFails(getDoc(doc(studentB, 'users/student-a')));
  console.log('PASS Community student-only post creation, validation, pagination, and visibility');

  const commentCollection = 'communityComments';
  const firstCommentId = 'C'.repeat(20);
  const secondCommentId = 'E'.repeat(20);
  const threadId = studentPost.id;
  const commentRef = (db, postId, commentId = firstCommentId) =>
    doc(db, postsPath, postId, commentCollection, commentId);
  const commentPage = (db, postId, ...constraints) => query(
    collection(db, postsPath, postId, commentCollection),
    where('state', '==', 'visible'),
    orderBy('createdAt', 'desc'),
    ...constraints,
  );
  const newComment = {
    authorUid: 'student-b',
    createdAt: serverTimestamp(),
    body: 'A student response',
    state: 'visible',
  };
  const secondComment = commentRef(studentB, threadId, secondCommentId);
  const firstComment = commentRef(studentB, threadId);
  const missingPostId = 'M'.repeat(20);
  await environment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    for (const postId of [hiddenPostId, deletedPostId, missingPostId]) {
      await setDoc(commentRef(db, postId), {
        ...newComment,
        createdAt: new Date('2026-01-01T00:00:00Z'),
      });
    }
    await setDoc(commentRef(db, threadId, secondCommentId), {
      ...newComment,
      createdAt: new Date('2026-01-01T00:00:00Z'),
    });
  });
  for (const [db, uid] of [[employerA, 'employer-a'], [signedOut, 'student-b'], [noProfile, 'community-missing-profile']]) {
    await assertFails(getDoc(commentRef(db, threadId, secondCommentId)));
    await assertFails(getDocs(commentPage(db, threadId, limit(20))));
    await assertFails(setDoc(commentRef(db, threadId), { ...newComment, authorUid: uid }));
  }
  for (const state of ['hidden', 'deleted']) {
    await assertFails(setDoc(firstComment, { ...newComment, state }));
  }
  for (const fields of [
    { authorUid: 'student-a' },
    { createdAt: new Date(0) },
    { body: '한'.repeat(1001) },
    { body: ['invalid'] },
    { body: '\u3000\n' },
    { body: 'Trailing space ' },
    { moderator: true },
  ]) {
    await assertFails(setDoc(firstComment, { ...newComment, ...fields }));
  }
  await assertFails(setDoc(commentRef(studentB, threadId, 'invalid-id'), newComment));
  for (const postId of [hiddenPostId, deletedPostId, missingPostId]) {
    await assertFails(getDoc(commentRef(studentA, postId)));
    await assertFails(getDocs(commentPage(studentA, postId, limit(20))));
    await assertFails(setDoc(commentRef(studentB, postId, secondCommentId), newComment));
  }
  await assertSucceeds(setDoc(firstComment, { ...newComment, body: '한'.repeat(1000) }));
  assert.equal((await assertSucceeds(getDoc(commentRef(studentA, threadId)))).data().body.length, 1000);
  const firstCommentPage = await assertSucceeds(getDocs(commentPage(studentA, threadId, limit(1))));
  assert.deepEqual(firstCommentPage.docs.map((item) => item.id), [firstCommentId]);
  const nextCommentPage = await assertSucceeds(getDocs(commentPage(studentA, threadId, startAfter(firstCommentPage.docs[0]), limit(1))));
  assert.deepEqual(nextCommentPage.docs.map((item) => item.id), [secondCommentId]);
  await assertFails(getDocs(commentPage(studentA, threadId)));
  await assertFails(getDocs(commentPage(studentA, threadId, limit(21))));
  await assertFails(getDocs(query(collection(studentA, postsPath, threadId, commentCollection), limit(20))));
  await assertFails(getDocs(query(collectionGroup(studentA, commentCollection), where('state', '==', 'visible'), limit(20))));

  const removeComment = { state: 'deleted', body: deleteField() };
  await assertFails(updateDoc(commentRef(studentA, threadId), removeComment));
  await assertFails(updateDoc(firstComment, { state: 'deleted' }));
  await assertFails(updateDoc(firstComment, { body: 'Edited' }));
  await assertFails(updateDoc(firstComment, { ...removeComment, createdAt: serverTimestamp() }));
  await assertFails(updateDoc(firstComment, { ...removeComment, authorUid: 'student-a' }));
  await assertFails(deleteDoc(firstComment));
  await assertSucceeds(updateDoc(firstComment, removeComment));
  await assertFails(getDoc(firstComment));
  await assertFails(setDoc(firstComment, newComment));
  await assertFails(updateDoc(firstComment, { state: 'visible', body: 'Restored' }));
  assert.deepEqual((await assertSucceeds(getDocs(commentPage(studentA, threadId, limit(20))))).docs.map((item) => item.id), [secondCommentId]);

  const removePost = { state: 'deleted', title: deleteField(), body: deleteField() };
  await assertFails(updateDoc(doc(studentB, studentPost.path), removePost));
  await assertFails(updateDoc(studentPost, { state: 'deleted', title: deleteField() }));
  for (const fields of [
    { authorUid: 'student-b' },
    { createdAt: serverTimestamp() },
    { category: 'korean_life' },
    { moderator: true },
  ]) {
    await assertFails(updateDoc(studentPost, { ...removePost, ...fields }));
  }

  const racedComment = commentRef(studentA, threadId, 'R'.repeat(20));
  const race = writeBatch(studentA);
  race.update(studentPost, removePost);
  race.set(racedComment, { ...newComment, authorUid: 'student-a' });
  await assertFails(race.commit());
  assert.equal((await assertSucceeds(getDoc(studentPost))).data().state, 'visible');

  // A viewer already listening to the post must lose access after tombstoning.
  const viewerPost = doc(studentB, studentPost.path);
  let stopWatching;
  let markWatching;
  let failWatching;
  const watching = new Promise((resolve, reject) => {
    markWatching = resolve;
    failWatching = reject;
  });
  let markUnavailable;
  const unavailable = new Promise((resolve) => { markUnavailable = resolve; });
  stopWatching = onSnapshot(viewerPost, (snapshot) => {
    if (snapshot.data()?.state === 'visible') markWatching();
    else markUnavailable('unexpected-read');
  }, (error) => {
    failWatching(error);
    markUnavailable(error.code);
  });
  const timeout = setTimeout(() => {
    failWatching(new Error('Timed out starting post listener'));
    markUnavailable('timeout');
  }, 5000);
  try {
    await watching;
    await assertSucceeds(updateDoc(studentPost, removePost));
    assert.equal(await unavailable, 'permission-denied');
  } finally {
    clearTimeout(timeout);
    stopWatching();
  }

  await assertFails(getDoc(studentPost));
  await assertFails(getDoc(secondComment));
  await assertFails(getDocs(commentPage(studentA, threadId, limit(20))));
  await assertFails(setDoc(racedComment, { ...newComment, authorUid: 'student-a' }));
  await assertFails(updateDoc(secondComment, removeComment));
  await assertFails(setDoc(studentPost, newPost));
  await assertFails(updateDoc(studentPost, { state: 'visible', title: 'Restored', body: 'Restored' }));
  await environment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    const post = (await getDoc(doc(db, studentPost.path))).data();
    assert.deepEqual(Object.keys(post).sort(), ['authorUid', 'category', 'createdAt', 'state']);
    assert.equal(post.authorUid, 'student-a');
    assert.equal(post.category, 'general');
    assert.equal(post.state, 'deleted');
    assert.ok(post.createdAt.isEqual(storedPost.data().createdAt));
    const comment = (await getDoc(doc(db, firstComment.path))).data();
    assert.deepEqual(Object.keys(comment).sort(), ['authorUid', 'createdAt', 'state']);
    assert.equal(comment.authorUid, 'student-b');
    assert.equal(comment.state, 'deleted');
    assert.equal((await getDoc(doc(db, racedComment.path))).exists(), false);
  });
  console.log('PASS Community comments, parent visibility, listener revocation, and author tombstones');

  const reportPostId = 'P'.repeat(20);
  const reportOtherPostId = 'Q'.repeat(20);
  const reportVisibleCommentId = 'V'.repeat(20);
  const reportHiddenCommentId = 'I'.repeat(20);
  const reportDeletedCommentId = 'J'.repeat(20);
  const reportsPath = 'communityReports';
  const targetKey = (postId, commentId) => commentId
    ? 'c_' + postId + '_' + commentId
    : 'p_' + postId;
  const receiptRef = (db, uid, key) =>
    doc(db, 'communityReportReceipts', uid, 'targets', key);
  const reportPayload = (uid, postId, commentId) => ({
    reporterUid: uid,
    targetType: commentId ? 'comment' : 'post',
    postId,
    ...(commentId ? { commentId } : {}),
    reason: 'harassment',
    createdAt: serverTimestamp(),
    reviewState: 'pending',
  });
  function reportBatch(db, uid, postId, commentId, overrides = {}, idOverride) {
    const key = targetKey(postId, commentId);
    const batch = writeBatch(db);
    batch.set(doc(db, reportsPath, idOverride ?? key + '_' + uid), {
      ...reportPayload(uid, postId, commentId),
      ...overrides,
    });
    batch.set(receiptRef(db, uid, key), { createdAt: serverTimestamp() });
    return batch;
  }

  await assertSucceeds(setDoc(doc(studentA, postsPath, reportPostId), newPost));
  const otherPost = doc(studentB, postsPath, reportOtherPostId);
  await assertSucceeds(setDoc(otherPost, { ...newPost, authorUid: 'student-b' }));
  const reportComment = commentRef(studentB, reportPostId, reportVisibleCommentId);
  await assertSucceeds(setDoc(reportComment, newComment));
  await environment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    for (const [id, state] of [[reportHiddenCommentId, 'hidden'], [reportDeletedCommentId, 'deleted']]) {
      await setDoc(commentRef(db, reportPostId, id), {
        ...newComment,
        createdAt: new Date(0),
        state,
      });
    }
  });

  for (const [db, uid] of [[employerA, 'employer-a'], [signedOut, 'student-a'], [noProfile, 'community-missing-profile']]) {
    await assertFails(reportBatch(db, uid, reportPostId).commit());
  }
  for (const invalid of [
    { reporterUid: 'student-a' },
    { reason: 'fake_reason' },
    { createdAt: new Date(0) },
    { targetType: 'profile' },
    { targetType: 'comment' },
    { postId: 'invalid-id' },
    { commentId: reportVisibleCommentId },
    { reviewState: 'resolved' },
    { reviewedAt: serverTimestamp() },
    { moderator: true },
    { note: '한'.repeat(301) },
    { note: '' },
    { note: ' Leading space' },
    { note: 42 },
  ]) {
    await assertFails(reportBatch(studentB, 'student-b', reportPostId, undefined, invalid).commit());
  }
  await assertFails(reportBatch(studentB, 'student-b', reportPostId, undefined, {}, 'forged-id').commit());
  await assertFails(reportBatch(studentA, 'student-a', reportPostId).commit());
  await assertFails(reportBatch(studentB, 'student-b', reportPostId, reportVisibleCommentId).commit());
  for (const postId of [missingPostId, hiddenPostId, deletedPostId]) {
    await assertFails(reportBatch(studentA, 'student-a', postId).commit());
    await assertFails(reportBatch(studentA, 'student-a', postId, firstCommentId).commit());
  }
  for (const commentId of [reportHiddenCommentId, reportDeletedCommentId, missingPostId]) {
    await assertFails(reportBatch(studentA, 'student-a', reportPostId, commentId).commit());
  }

  const reportKey = targetKey(reportPostId);
  const savedReport = doc(studentB, reportsPath, reportKey + '_student-b');
  const savedReceipt = receiptRef(studentB, 'student-b', reportKey);
  await assertFails(setDoc(savedReport, reportPayload('student-b', reportPostId)));
  await assertFails(setDoc(savedReceipt, { createdAt: serverTimestamp() }));
  assert.equal((await assertSucceeds(getDoc(savedReceipt))).exists(), false);
  await assertSucceeds(reportBatch(studentB, 'student-b', reportPostId, undefined, { note: '한'.repeat(300) }).commit());
  assert.deepEqual(Object.keys((await assertSucceeds(getDoc(savedReceipt))).data()), ['createdAt']);
  await assertFails(reportBatch(studentB, 'student-b', reportPostId).commit());
  await assertSucceeds(reportBatch(studentNew, 'student-new', reportPostId).commit());
  for (const db of [studentB, studentA, employerA, signedOut, noProfile]) {
    await assertFails(getDoc(doc(db, savedReport.path)));
    await assertFails(getDocs(query(collection(db, reportsPath), limit(20))));
    await assertFails(updateDoc(doc(db, savedReport.path), { reviewState: 'resolved' }));
    await assertFails(deleteDoc(doc(db, savedReport.path)));
    await assertFails(getDocs(query(collection(db, 'communityReportReceipts/student-b/targets'), limit(20))));
    if (db !== studentB) await assertFails(getDoc(doc(db, savedReceipt.path)));
  }
  await assertFails(updateDoc(savedReceipt, { createdAt: serverTimestamp() }));
  await assertFails(deleteDoc(savedReceipt));
  await assertFails(getDoc(commentRef(studentA, reportPostId, reportHiddenCommentId)));
  assert.deepEqual((await assertSucceeds(getDocs(commentPage(studentA, reportPostId, limit(20))))).docs.map((item) => item.id), [reportVisibleCommentId]);

  const reportRace = reportBatch(studentA, 'student-a', reportPostId, reportVisibleCommentId);
  reportRace.update(doc(studentA, postsPath, reportPostId), removePost);
  await assertFails(reportRace.commit());
  assert.equal((await assertSucceeds(getDoc(doc(studentA, postsPath, reportPostId)))).data().state, 'visible');
  await assertSucceeds(reportBatch(studentA, 'student-a', reportPostId, reportVisibleCommentId, { reason: 'personal_information' }).commit());
  await assertFails(reportBatch(studentA, 'student-a', reportPostId, reportVisibleCommentId).commit());

  const restrictionPath = 'communityRestrictions/student-a';
  const restrictedPost = doc(studentA, postsPath, 'X'.repeat(20));
  const restrictedComment = commentRef(studentA, reportOtherPostId, 'Y'.repeat(20));
  const ownComment = commentRef(studentA, reportOtherPostId, 'Z'.repeat(20));
  const reportableComment = { ...newComment, authorUid: 'student-a' };
  await assertSucceeds(setDoc(ownComment, reportableComment));
  await environment.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), restrictionPath), {
      writesPausedUntil: new Date('2099-01-01T00:00:00Z'),
    });
  });
  for (const db of [studentA, studentB, employerA, signedOut]) {
    const restriction = doc(db, restrictionPath);
    await assertFails(getDoc(restriction));
    await assertFails(setDoc(restriction, { writesPausedUntil: new Date(0) }));
    await assertFails(deleteDoc(restriction));
  }
  await assertFails(getDocs(query(collection(studentA, 'communityRestrictions'), limit(20))));
  await assertFails(setDoc(restrictedPost, newPost));
  await assertFails(setDoc(restrictedComment, reportableComment));
  await assertFails(reportBatch(studentA, 'student-a', reportOtherPostId).commit());
  await assertSucceeds(getDoc(doc(studentA, otherPost.path)));
  await assertSucceeds(updateDoc(ownComment, removeComment));
  await assertSucceeds(updateDoc(doc(studentA, postsPath, reportPostId), removePost));
  await environment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, restrictionPath), { writesPausedUntil: new Date(0) });
    assert.equal((await getDoc(doc(db, savedReport.path))).data().reviewState, 'pending');
    assert.equal((await getDoc(doc(db, otherPost.path))).data().state, 'visible');
  });
  await assertSucceeds(setDoc(restrictedPost, newPost));
  await assertSucceeds(setDoc(restrictedComment, reportableComment));
  await assertSucceeds(reportBatch(studentA, 'student-a', reportOtherPostId).commit());
  console.log('PASS Community private reports, receipts, moderation boundaries, and write pauses');

  const cvPath = 'users/student-a/studentCv/current';
  const cv = doc(studentA, cvPath);
  const draft = { schemaVersion: 1, summary: 'Cafe experience\nAvailable weekends.' };
  assert.equal((await assertSucceeds(getDoc(cv))).exists(), false);
  await assertSucceeds(setDoc(cv, draft));
  assert.deepEqual((await assertSucceeds(getDoc(cv))).data(), draft);
  for (const db of [employerA, studentB, signedOut]) {
    const privateCv = doc(db, cvPath);
    await assertFails(getDoc(privateCv));
    await assertFails(setDoc(privateCv, draft));
    await assertFails(updateDoc(privateCv, { summary: 'Changed' }));
    await assertFails(deleteDoc(privateCv));
    await assertFails(setDoc(doc(db, 'users/student-a/studentCv/other'), draft));
  }
  const employerCv = doc(employerA, 'users/employer-a/studentCv/current');
  await assertFails(setDoc(employerCv, draft));
  await environment.withSecurityRulesDisabled(async (context) => {
    await setDoc(doc(context.firestore(), employerCv.path), draft);
  });
  await assertFails(getDoc(employerCv));
  await assertFails(updateDoc(employerCv, { summary: 'Changed' }));
  await assertFails(deleteDoc(employerCv));
  await assertFails(getDocs(collection(studentA, 'users/student-a/studentCv')));
  await assertFails(getDocs(collectionGroup(studentA, 'studentCv')));
  await assertFails(getDocs(collectionGroup(employerA, 'studentCv')));
  await assertFails(setDoc(doc(studentA, 'users/student-a/studentCv/other'), draft));

  const limits = { summary: 600, education: 300, experience: 1000, skillsAndLanguages: 400 };
  for (const [field, limit] of Object.entries(limits)) {
    await assertSucceeds(setDoc(cv, { schemaVersion: 1, [field]: '한'.repeat(limit) }));
    await assertFails(setDoc(cv, { schemaVersion: 1, [field]: '한'.repeat(limit + 1) }));
  }
  for (const invalid of [
    { summary: 'Missing version' },
    { ...draft, schemaVersion: 2 },
    { ...draft, schemaVersion: '1' },
    { ...draft, email: 'private@example.com' },
    { schemaVersion: 1 },
    { schemaVersion: 1, summary: '' },
    { schemaVersion: 1, summary: '\u3000\n' },
    { ...draft, education: ' Leading space' },
    { ...draft, education: 'Trailing newline\n' },
    { ...draft, education: null },
    { ...draft, experience: ['Invalid'] },
  ]) {
    await assertFails(setDoc(cv, invalid));
  }
  await assertFails(updateDoc(cv, { schemaVersion: deleteField() }));
  await assertSucceeds(setDoc(cv, { schemaVersion: 1, summary: 'Updated' }));
  assert.deepEqual((await assertSucceeds(getDoc(cv))).data(),
    { schemaVersion: 1, summary: 'Updated' });
  await assertSucceeds(deleteDoc(cv));
  assert.equal((await assertSucceeds(getDoc(cv))).exists(), false);
  console.log('PASS student CV ownership, schema validation, listing denial, and deletion');

  const namedJob = doc(employerA, 'jobs/employer-company-name');
  const jobNameFixture = (employerId) => ({
    title: 'Cafe listing',
    description: 'Help customers.',
    location: 'Seoul',
    requirements: 'Experience preferred.',
    employerId,
    createdAt: serverTimestamp(),
  });
  for (const invalidName of [
    'Forged Cafe', 'Legacy Cafe', 'PalliJob Cafe ', 'private@example.test',
    'employer-a', '', ' ', 42, null, 'a'.repeat(101),
  ]) {
    await assertFails(setDoc(namedJob, {
      ...jobNameFixture('employer-a'),
      employerDisplayName: invalidName,
    }));
  }
  await assertSucceeds(setDoc(namedJob, {
    ...jobNameFixture('employer-a'),
    employerDisplayName: 'PalliJob Cafe',
  }));
  const fallbackJob = doc(employerB, 'jobs/employer-business-name');
  await assertSucceeds(setDoc(fallbackJob, {
    ...jobNameFixture('employer-b'),
    employerDisplayName: '부산 카페',
  }));

  const employerBProfile = doc(employerB, 'users/employer-b');
  const boundsJob = doc(employerB, 'jobs/employer-name-bounds');
  const maxName = '가'.repeat(100);
  await assertSucceeds(updateDoc(employerBProfile, { companyName: maxName }));
  await assertSucceeds(setDoc(boundsJob, {
    ...jobNameFixture('employer-b'),
    employerDisplayName: maxName,
  }));
  const oversizedName = maxName + '가';
  await assertSucceeds(updateDoc(employerBProfile, { companyName: oversizedName }));
  await assertFails(setDoc(doc(employerB, 'jobs/employer-name-oversized'), {
    ...jobNameFixture('employer-b'),
    employerDisplayName: oversizedName,
  }));

  await assertFails(updateDoc(namedJob, { employerDisplayName: 'Legacy Cafe' }));
  await assertFails(updateDoc(namedJob, { employerDisplayName: deleteField() }));
  await assertSucceeds(updateDoc(namedJob, { location: 'Busan' }));
  for (const [id, name] of [['employer-company-name', 'PalliJob Cafe'], ['employer-business-name', '부산 카페']]) {
    const snapshot = await assertSucceeds(getDoc(doc(studentA, 'jobs', id)));
    assert.equal(snapshot.data().employerDisplayName, name);
  }
  await assertFails(getDoc(doc(studentA, 'users/employer-a')));
  await assertFails(getDoc(doc(employerA, 'users/student-a')));

  const legacyJobWrite = doc(employerA, 'jobs/legacy-job-write');
  await assertSucceeds(
    setDoc(legacyJobWrite, {
      title: 'Legacy listing',
      description: 'Created without the optional work type.',
      location: 'Seoul',
      requirements: 'Experience preferred.',
      employerId: 'employer-a',
      createdAt: serverTimestamp(),
    }),
  );
  const legacyJobSnapshot = await assertSucceeds(getDoc(doc(studentA, legacyJobWrite.path)));
  assert.equal('employerDisplayName' in legacyJobSnapshot.data(), false);
  await assertFails(updateDoc(legacyJobWrite, { employerDisplayName: 'PalliJob Cafe' }));
  const typedJobWrite = doc(employerA, 'jobs/typed-job-write');
  await assertSucceeds(
    setDoc(typedJobWrite, {
      title: 'Typed listing',
      description: 'Created with a structured work type.',
      location: 'Seoul',
      requirements: 'Experience preferred.',
      employerId: 'employer-a',
      createdAt: serverTimestamp(),
      workType: 'Part-time',
      schedule: 'Weekdays',
    }),
  );
  await assertSucceeds(
    updateDoc(typedJobWrite, { workType: 'Temporary/Contract' }),
  );
  await assertSucceeds(updateDoc(typedJobWrite, { schedule: 'Weekends' }));
  await assertSucceeds(updateDoc(typedJobWrite, { schedule: 'Flexible' }));
  await assertFails(
    updateDoc(typedJobWrite, { schedule: 'Overnight/Unlisted' }),
  );
  await assertFails(
    updateDoc(typedJobWrite, { workType: 'Seasonal/Unlisted' }),
  );
  await assertFails(
    updateDoc(doc(employerB, 'jobs/typed-job-write'), {
      workType: 'Full-time',
    }),
  );
  await assertFails(
    updateDoc(doc(employerB, 'jobs/typed-job-write'), {
      schedule: 'Weekdays',
    }),
  );
  await assertFails(
    setDoc(doc(employerA, 'jobs/forged-work-type'), {
      title: 'Invalid work type',
      description: 'Must use a supported value.',
      location: 'Seoul',
      requirements: 'Experience preferred.',
      employerId: 'employer-a',
      createdAt: serverTimestamp(),
      workType: 'Seasonal/Unlisted',
    }),
  );
  await assertFails(
    setDoc(doc(employerA, 'jobs/forged-schedule'), {
      title: 'Invalid schedule',
      description: 'Must use a supported value.',
      location: 'Seoul',
      requirements: 'Experience preferred.',
      employerId: 'employer-a',
      createdAt: serverTimestamp(),
      schedule: 'Overnight/Unlisted',
    }),
  );

  const postingTermsJob = doc(employerA, 'jobs/posting-terms');
  const postingTermsBase = {
    title: 'Posting terms',
    description: 'Example job.',
    location: 'Seoul',
    requirements: 'Experience preferred.',
    employerId: 'employer-a',
    createdAt: serverTimestamp(),
  };
  for (const fields of [
    { hourlyWage: 0 },
    { hourlyWage: -1 },
    { hourlyWage: 12000.5 },
    { hourlyWage: 1000001 },
    { hourlyWage: '12000' },
    { hourlyWage: null },
    { visaRequirements: 'D-2' },
    { visaRequirements: ['D-2', 4] },
    { visaRequirements: ['D-9'] },
    { visaRequirements: ['D-2', 'D-2'] },
    { visaRequirements: ['D-2', 'D-4', 'D-2'] },
    { visaRequirements: null },
  ]) {
    await assertFails(setDoc(postingTermsJob, { ...postingTermsBase, ...fields }));
    await assertFails(updateDoc(legacyJobWrite, fields));
  }
  await assertSucceeds(setDoc(postingTermsJob, {
    ...postingTermsBase,
    hourlyWage: 12000,
    visaRequirements: ['D-2', 'D-4'],
  }));
  const studentPostingTermsJob = doc(studentA, 'jobs/posting-terms');
  const publishedTerms = (await assertSucceeds(getDoc(studentPostingTermsJob))).data();
  assert.equal(publishedTerms.hourlyWage, 12000);
  assert.deepEqual(publishedTerms.visaRequirements, ['D-2', 'D-4']);
  await assertFails(updateDoc(studentPostingTermsJob, { hourlyWage: 1 }));
  await assertFails(updateDoc(doc(employerB, 'jobs/posting-terms'), {
    visaRequirements: ['D-4'],
  }));
  await assertSucceeds(updateDoc(postingTermsJob, {
    hourlyWage: 1000000,
    visaRequirements: ['D-4'],
  }));
  await assertSucceeds(updateDoc(postingTermsJob, { hourlyWage: 1 }));
  await assertSucceeds(updateDoc(postingTermsJob, {
    hourlyWage: deleteField(),
    visaRequirements: deleteField(),
  }));
  const clearedTerms = (await assertSucceeds(getDoc(studentPostingTermsJob))).data();
  assert.equal('hourlyWage' in clearedTerms, false);
  assert.equal('visaRequirements' in clearedTerms, false);
  assert.equal(clearedTerms.createdAt.isEqual(publishedTerms.createdAt), true);
  await assertSucceeds(updateDoc(legacyJobWrite, { hourlyWage: 12000 }));

  function employerApplications(db, employerId) {
    return getDocs(query(
      collection(db, 'applications'),
      where('verifiedEmployerId', '==', employerId),
    ));
  }

  const employerAApplications = await assertSucceeds(employerApplications(employerA, 'employer-a'));
  assert.deepEqual(employerAApplications.docs.map((application) => application.id), [
    'job-a_student-a',
  ]);
  const employerBApplications = await assertSucceeds(employerApplications(employerB, 'employer-b'));
  assert.deepEqual(employerBApplications.docs.map((application) => application.id), [
    'job-b_student-b',
  ]);

  await assertSucceeds(getDoc(doc(employerA, 'applications/job-a_student-a')));
  await assertFails(getDoc(doc(employerB, 'applications/job-a_student-a')));
  await assertFails(employerApplications(employerB, 'employer-a'));
  await assertFails(employerApplications(studentA, 'employer-a'));
  await assertFails(employerApplications(signedOut, 'employer-a'));
  for (const id of ['job-a_student-b', 'legacy-job-a_student-b', 'deleted-job_student-a', 'job-b_student-mismatch']) {
    await assertFails(getDoc(doc(employerA, 'applications', id)));
  }
  await assertFails(getDoc(doc(employerB, 'applications/job-b_student-mismatch')));
  for (const [field, value] of [['jobId', 'job-a'], ['employerId', 'employer-a']]) {
    await assertFails(getDocs(query(collection(employerA, 'applications'), where(field, '==', value))));
  }
  await assertFails(getDocs(collection(employerA, 'applications')));

  const studentAApplications = await assertSucceeds(
    getDocs(
      query(
        collection(studentA, 'applications'),
        where('studentId', '==', 'student-a'),
      ),
    ),
  );
  assert.deepEqual(
    studentAApplications.docs.map((application) => application.id).sort(),
    [
      'deleted-job_student-a',
      'job-a_student-a',
      'missing-job_student-a',
    ],
  );
  await assertFails(getDoc(doc(studentA, 'applications/job-a_student-b')));
  await assertFails(
    getDocs(
      query(
        collection(studentA, 'applications'),
        where('employerId', '==', 'employer-a'),
      ),
    ),
  );
  await assertFails(getDocs(collection(studentA, 'applications')));
  await assertFails(getDocs(collection(signedOut, 'applications')));

  const studentAMessages = collection(
    studentA,
    'applications/job-a_student-a/messages',
  );
  const employerAMessages = collection(
    employerA,
    'applications/job-a_student-a/messages',
  );
  await assertSucceeds(getDocs(studentAMessages));
  await assertSucceeds(getDocs(employerAMessages));
  await assertFails(
    getDocs(collection(studentB, 'applications/job-a_student-a/messages')),
  );
  await assertFails(
    getDocs(collection(employerB, 'applications/job-a_student-a/messages')),
  );
  await assertFails(
    getDocs(collection(studentNew, 'applications/job-a_student-a/messages')),
  );
  await assertFails(
    getDocs(collection(signedOut, 'applications/job-a_student-a/messages')),
  );

  const studentMessage = doc(studentAMessages, 'student-message');
  const studentMessageNotification = doc(
    studentA,
    'users/employer-a/notifications/job-a_student-a__student-message',
  );
  const studentMessageBatch = writeBatch(studentA);
  studentMessageBatch.set(studentMessage, {
    senderId: 'student-a',
    receiverId: 'employer-a',
    content: 'Hello employer',
    timestamp: serverTimestamp(),
  });
  studentMessageBatch.set(studentMessageNotification, {
    type: 'new_message',
    applicationId: 'job-a_student-a',
    jobTitle: 'Employer A job',
    messageId: 'student-message',
    createdAt: serverTimestamp(),
    readAt: null,
  });
  await assertSucceeds(
    studentMessageBatch.commit(),
  );
  const employerMessage = doc(employerAMessages, 'employer-message');
  const employerMessageBatch = writeBatch(employerA);
  employerMessageBatch.set(employerMessage, {
    senderId: 'employer-a',
    receiverId: 'student-a',
    content: 'Hello student',
    timestamp: serverTimestamp(),
  });
  employerMessageBatch.set(
    doc(employerA, 'users/student-a/notifications/job-a_student-a__employer-message'),
    {
      type: 'new_message',
      applicationId: 'job-a_student-a',
      jobTitle: 'Employer A job',
      messageId: 'employer-message',
      createdAt: serverTimestamp(),
      readAt: null,
    },
  );
  await assertSucceeds(employerMessageBatch.commit());
  for (const uid of ['student-a', 'employer-a']) {
    // Reopen the conversation with a fresh client and read persisted messages.
    const db = environment.authenticatedContext(uid, { email_verified: true }).firestore();
    const history = await assertSucceeds(getDocsFromServer(query(
      collection(db, 'applications/job-a_student-a/messages'),
      orderBy('timestamp'),
    )));
    assert.deepEqual(history.docs.map((doc) => doc.data().content), [
      'Hello employer',
      'Hello student',
    ]);
  }

  const wrongRecipientBatch = writeBatch(studentA);
  wrongRecipientBatch.set(
    doc(studentAMessages, 'wrong-notification-recipient'),
    {
      senderId: 'student-a',
      receiverId: 'employer-a',
      content: 'Notification recipient must match the message',
      timestamp: serverTimestamp(),
    },
  );
  wrongRecipientBatch.set(
    doc(
      studentA,
      'users/student-b/notifications/job-a_student-a__wrong-notification-recipient',
    ),
    {
      type: 'new_message',
      applicationId: 'job-a_student-a',
      jobTitle: 'Employer A job',
      messageId: 'wrong-notification-recipient',
      createdAt: serverTimestamp(),
      readAt: null,
    },
  );
  await assertFails(wrongRecipientBatch.commit());

  const wrongTimestampBatch = writeBatch(studentA);
  wrongTimestampBatch.set(
    doc(studentAMessages, 'wrong-notification-timestamp'),
    {
      senderId: 'student-a',
      receiverId: 'employer-a',
      content: 'Notification timestamp must match the message event',
      timestamp: serverTimestamp(),
    },
  );
  wrongTimestampBatch.set(
    doc(
      studentA,
      'users/employer-a/notifications/job-a_student-a__wrong-notification-timestamp',
    ),
    {
      type: 'new_message',
      applicationId: 'job-a_student-a',
      jobTitle: 'Employer A job',
      messageId: 'wrong-notification-timestamp',
      createdAt: new Date('2026-11-01T00:00:00Z'),
      readAt: null,
    },
  );
  await assertFails(wrongTimestampBatch.commit());

  const wrongNotificationIdBatch = writeBatch(studentA);
  wrongNotificationIdBatch.set(
    doc(studentAMessages, 'wrong-notification-id'),
    {
      senderId: 'student-a',
      receiverId: 'employer-a',
      content: 'Notification ID must be deterministic',
      timestamp: serverTimestamp(),
    },
  );
  wrongNotificationIdBatch.set(
    doc(studentA, 'users/employer-a/notifications/wrong-deterministic-id'),
    {
      type: 'new_message',
      applicationId: 'job-a_student-a',
      jobTitle: 'Employer A job',
      messageId: 'wrong-notification-id',
      createdAt: serverTimestamp(),
      readAt: null,
    },
  );
  await assertFails(wrongNotificationIdBatch.commit());

  const wrongNotificationTypeBatch = writeBatch(studentA);
  wrongNotificationTypeBatch.set(
    doc(studentAMessages, 'wrong-notification-type'),
    {
      senderId: 'student-a',
      receiverId: 'employer-a',
      content: 'Notification type must match the source event',
      timestamp: serverTimestamp(),
    },
  );
  wrongNotificationTypeBatch.set(
    doc(
      studentA,
      'users/employer-a/notifications/job-a_student-a__wrong-notification-type',
    ),
    {
      type: 'application_accepted',
      applicationId: 'job-a_student-a',
      jobTitle: 'Employer A job',
      createdAt: serverTimestamp(),
      readAt: null,
    },
  );
  await assertFails(wrongNotificationTypeBatch.commit());

  await assertFails(
    setDoc(doc(studentAMessages, 'impersonated-sender'), {
      senderId: 'employer-a',
      receiverId: 'student-a',
      content: 'Not the sender',
      timestamp: serverTimestamp(),
    }),
  );
  await assertSucceeds(
    setDoc(doc(studentAMessages, 'missing-notification'), {
      senderId: 'student-a',
      receiverId: 'employer-a',
      content: 'Legacy message without a notification',
      timestamp: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(
      doc(
        studentA,
        'users/employer-a/notifications/job-a_student-a__missing-notification',
      ),
      {
        type: 'new_message',
        applicationId: 'job-a_student-a',
        jobTitle: 'Employer A job',
        messageId: 'missing-notification',
        createdAt: serverTimestamp(),
        readAt: null,
      },
    ),
  );
  await assertFails(
    setDoc(doc(studentAMessages, 'wrong-receiver'), {
      senderId: 'student-a',
      receiverId: 'student-b',
      content: 'Wrong recipient',
      timestamp: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(doc(employerAMessages, 'employer-impersonation'), {
      senderId: 'student-a',
      receiverId: 'employer-a',
      content: 'Not the sender',
      timestamp: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(doc(studentAMessages, 'extra-field'), {
      senderId: 'student-a',
      receiverId: 'employer-a',
      content: 'Unexpected metadata',
      timestamp: serverTimestamp(),
      edited: false,
    }),
  );
  await assertFails(
    setDoc(doc(studentAMessages, 'blank-content'), {
      senderId: 'student-a',
      receiverId: 'employer-a',
      content: '   ',
      timestamp: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(doc(studentAMessages, 'long-content'), {
      senderId: 'student-a',
      receiverId: 'employer-a',
      content: 'x'.repeat(2001),
      timestamp: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(doc(studentAMessages, 'wrong-timestamp'), {
      senderId: 'student-a',
      receiverId: 'employer-a',
      content: 'Invalid timestamp',
      timestamp: new Date(0),
    }),
  );
  await assertFails(
    setDoc(doc(studentAMessages, 'missing-receiver'), {
      senderId: 'student-a',
      content: 'Missing receiver',
      timestamp: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(studentMessage, { content: 'Edited message' }),
  );
  await assertFails(deleteDoc(studentMessage));
  await assertFails(
    getDocs(collection(studentA, 'applications/missing-job_student-a/messages')),
  );
  await assertFails(
    getDocs(collection(studentA, 'applications/deleted-job_student-a/messages')),
  );
  await assertFails(
    setDoc(
      doc(studentA, 'applications/missing-job_student-a/messages/new'),
      {
        senderId: 'student-a',
        receiverId: 'employer-a',
        content: 'Missing job',
        timestamp: serverTimestamp(),
      },
    ),
  );
  await assertFails(
    getDocs(
      collection(studentA, 'applications/deleted-parent_student-a/messages'),
    ),
  );
  await assertFails(
    setDoc(
      doc(studentA, 'applications/deleted-parent_student-a/messages/new'),
      {
        senderId: 'student-a',
        receiverId: 'employer-a',
        content: 'Missing application',
        timestamp: serverTimestamp(),
      },
    ),
  );

  const legacyMessages = collection(
    studentB,
    'applications/legacy-job-a_student-b/messages',
  );
  await assertSucceeds(getDocs(legacyMessages));
  const legacyMessage = doc(legacyMessages, 'legacy-message');
  await assertSucceeds(
    setDoc(legacyMessage, {
      senderId: 'student-b',
      receiverId: 'employer-a',
      content: 'Legacy application chat works',
      timestamp: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(
      doc(
        studentB,
        'users/employer-a/notifications/legacy-job-a_student-b__legacy-message',
      ),
      {
        type: 'new_message',
        applicationId: 'legacy-job-a_student-b',
        jobTitle: 'Employer A job',
        messageId: 'legacy-message',
        createdAt: serverTimestamp(),
        readAt: null,
      },
    ),
  );
  await assertSucceeds(
    getDocs(
      collection(
        employerA,
        'applications/legacy-job-a_student-b/messages',
      ),
    ),
  );
  const legacyDecisionBatch = writeBatch(employerA);
  legacyDecisionBatch.update(
    doc(employerA, 'applications/legacy-job-a_student-b'),
    {
      status: 'accepted',
      statusUpdatedAt: serverTimestamp(),
    },
  );
  legacyDecisionBatch.set(
    doc(
      employerA,
      'users/student-b/notifications/status__accepted__legacy-job-a_student-b',
    ),
    {
      type: 'application_accepted',
      applicationId: 'legacy-job-a_student-b',
      jobTitle: 'Employer A job',
      createdAt: serverTimestamp(),
      readAt: null,
    },
  );
  await assertSucceeds(legacyDecisionBatch.commit());

  const newApplicationId = 'job-a_student-new';
  const newApplication = doc(studentNew, 'applications', newApplicationId);
  const notificationId = 'new-application__' + newApplicationId;
  const notification = doc(studentNew, 'users', 'employer-a', 'notifications', notificationId);
  const employerNotification = doc(employerA, notification.path);
  const legacyPayload = {
    jobId: 'job-a',
    studentId: 'student-new',
    employerId: 'employer-a',
    status: 'pending',
    dateApplied: serverTimestamp(),
  };
  const notificationData = {
    type: 'new_application',
    applicationId: newApplicationId,
    jobTitle: 'Employer A job',
    createdAt: serverTimestamp(),
    readAt: null,
  };

  await assertFails(setDoc(newApplication, legacyPayload));
  for (const fields of [{}, { verifiedEmployerId: 'employer-b' }]) {
    const invalidBatch = writeBatch(studentNew);
    invalidBatch.set(newApplication, { ...legacyPayload, ...fields });
    invalidBatch.set(notification, notificationData);
    await assertFails(invalidBatch.commit());
    assert.equal((await assertSucceeds(getDoc(newApplication))).exists(), false);
    assert.equal((await assertSucceeds(getDoc(employerNotification))).exists(), false);
  }
  await assertFails(setDoc(notification, notificationData));

  const phaseOneBatch = writeBatch(studentNew);
  phaseOneBatch.set(newApplication, {
    ...legacyPayload,
    verifiedEmployerId: 'employer-a',
  });
  phaseOneBatch.set(notification, notificationData);
  await assertSucceeds(phaseOneBatch.commit());
  const phaseOneApplication = doc(employerA, newApplication.path);
  const phaseOneData = (await assertSucceeds(getDoc(phaseOneApplication))).data();
  assert.equal(phaseOneData.verifiedEmployerId, 'employer-a');
  assert.equal('jobCreatedAt' in phaseOneData, false);
  assert.equal('cvSnapshot' in phaseOneData, false);
  assert.equal((await assertSucceeds(getDoc(employerNotification))).exists(), true);
  assert.ok((await assertSucceeds(employerApplications(employerA, 'employer-a')))
    .docs.some((application) => application.id === newApplicationId));
  await assertFails(getDoc(doc(employerB, newApplication.path)));

  const legacyApplication = doc(employerA, 'applications/job-a_student-b');
  await assertFails(getDoc(legacyApplication));
  const legacyStudentHistory = doc(studentB, legacyApplication.path);
  const legacyApplicationData = (await assertSucceeds(getDoc(legacyStudentHistory))).data();
  assert.equal('verifiedEmployerId' in legacyApplicationData, false);
  await assertFails(updateDoc(legacyApplication, {
    status: 'accepted',
    verifiedEmployerId: 'employer-a',
  }));
  await assertFails(updateDoc(legacyApplication, {
    status: 'accepted',
    jobCreatedAt: jobACreatedAt,
  }));
  await assertFails(
    setDoc(
      doc(
        studentNew,
        'users/employer-a/notifications/new-application__job-a_nonexistent',
      ),
      {
        type: 'new_application',
        applicationId: 'job-a_nonexistent',
        jobTitle: 'Employer A job',
        createdAt: serverTimestamp(),
        readAt: null,
      },
    ),
  );

  const atomicApplication = doc(
    studentAtomic,
    'applications/job-a_student-atomic',
  );
  const atomicApplicationData = {
    jobId: 'job-a',
    studentId: 'student-atomic',
    employerId: 'employer-a',
    verifiedEmployerId: 'employer-a',
    status: 'pending',
    dateApplied: serverTimestamp(),
  };
  for (const verifiedEmployerId of [null, 42, '', 'employer-b']) {
    await assertFails(setDoc(atomicApplication, {
      ...atomicApplicationData,
      verifiedEmployerId,
    }));
  }
  await assertFails(setDoc(atomicApplication, {
    ...atomicApplicationData,
    employerId: 'employer-b',
    verifiedEmployerId: 'employer-b',
  }));
  for (const jobCreatedAt of [null, '2026-10-01', new Date(0), serverTimestamp()]) {
    await assertFails(setDoc(atomicApplication, {
      ...atomicApplicationData,
      jobCreatedAt,
    }));
  }
  await assertSucceeds(getDoc(doc(studentAtomic, 'users/student-atomic')));
  await assertFails(getDoc(doc(employerA, 'users/student-atomic')));
  await assertFails(getDocs(collection(employerA, 'users')));
  for (const applicantName of [null, 42, '', '   ', '다른 이름', '\u3000김민지\u00a0']) {
    await assertFails(setDoc(atomicApplication, {
      ...atomicApplicationData,
      applicantName,
    }));
  }
  const longName = '가'.repeat(101);
  await assertSucceeds(updateDoc(doc(studentAtomic, 'users/student-atomic'), {
    fullName: longName,
  }));
  await assertFails(setDoc(atomicApplication, {
    ...atomicApplicationData,
    applicantName: longName,
  }));
  await assertSucceeds(updateDoc(doc(studentAtomic, 'users/student-atomic'), {
    fullName: '김민지',
  }));
  const applicationCv = doc(studentAtomic, 'users/student-atomic/studentCv/current');
  const approvedCv = {
    schemaVersion: 1,
    summary: 'Customer service',
    education: 'University',
    experience: 'Cafe assistant',
    skillsAndLanguages: 'English and Korean',
  };
  const changedCv = { ...approvedCv, experience: 'Shop assistant' };
  const withCv = {
    ...atomicApplicationData,
    applicantName: '김민지',
    jobCreatedAt: jobACreatedAt,
    cvSnapshot: approvedCv,
  };
  const cvNotification = doc(
    studentAtomic,
    'users/employer-a/notifications/new-application__job-a_student-atomic',
  );
  const cvNotificationData = {
    type: 'new_application',
    applicationId: atomicApplication.id,
    jobTitle: 'Employer A job',
    createdAt: serverTimestamp(),
    readAt: null,
  };
  const employerCvNotification = doc(employerA, cvNotification.path);

  await assertFails(setDoc(atomicApplication, withCv)); // No saved CV.
  const createDraftBatch = writeBatch(studentAtomic);
  createDraftBatch.set(applicationCv, approvedCv);
  createDraftBatch.set(atomicApplication, withCv);
  await assertFails(createDraftBatch.commit());
  assert.equal((await assertSucceeds(getDoc(applicationCv))).exists(), false);

  await assertSucceeds(setDoc(applicationCv, approvedCv));
  for (const cvSnapshot of [
    null,
    'CV',
    { schemaVersion: 1 },
    { ...approvedCv, schemaVersion: 2 },
    { ...approvedCv, summary: ['Customer service'] },
    { ...approvedCv, summary: '가'.repeat(601) },
    { ...approvedCv, email: 'private@example.com' },
    changedCv,
  ]) {
    await assertFails(setDoc(atomicApplication, { ...withCv, cvSnapshot }));
  }
  await assertFails(setDoc(doc(studentB, atomicApplication.path), withCv));
  await assertFails(setDoc(doc(employerA, atomicApplication.path), withCv));
  await assertFails(setDoc(atomicApplication, {
    ...withCv, studentId: 'student-b',
  }));
  const { jobCreatedAt: _, ...withoutJobTimestamp } = withCv;
  await assertFails(setDoc(atomicApplication, withoutJobTimestamp));
  await assertFails(setDoc(atomicApplication, { ...withCv, jobCreatedAt: new Date(0) }));

  for (const cvSnapshot of [approvedCv, changedCv]) {
    const changeDraftBatch = writeBatch(studentAtomic);
    changeDraftBatch.set(applicationCv, changedCv);
    changeDraftBatch.set(atomicApplication, { ...withCv, cvSnapshot });
    changeDraftBatch.set(cvNotification, cvNotificationData);
    await assertFails(changeDraftBatch.commit());
    assert.deepEqual((await assertSucceeds(getDoc(applicationCv))).data(), approvedCv);
    assert.equal((await assertSucceeds(getDoc(atomicApplication))).exists(), false);
    assert.equal((await assertSucceeds(getDoc(employerCvNotification))).exists(), false);
  }
  const deleteDraftBatch = writeBatch(studentAtomic);
  deleteDraftBatch.delete(applicationCv);
  deleteDraftBatch.set(atomicApplication, withCv);
  await assertFails(deleteDraftBatch.commit());
  await assertSucceeds(setDoc(applicationCv, changedCv));
  await assertFails(setDoc(atomicApplication, withCv)); // Preview is stale.
  await assertSucceeds(deleteDoc(applicationCv));
  await assertFails(setDoc(atomicApplication, withCv)); // Previewed draft was deleted.
  await assertSucceeds(setDoc(applicationCv, approvedCv));

  const wrongNotificationBatch = writeBatch(studentAtomic);
  wrongNotificationBatch.set(atomicApplication, withCv);
  wrongNotificationBatch.set(cvNotification, { ...cvNotificationData, jobTitle: 'Wrong job title' });
  await assertFails(wrongNotificationBatch.commit());
  assert.equal((await assertSucceeds(getDoc(atomicApplication))).exists(), false);
  assert.equal((await assertSucceeds(getDoc(employerCvNotification))).exists(), false);

  const newApplicationBatch = writeBatch(studentAtomic);
  newApplicationBatch.set(atomicApplication, withCv);
  newApplicationBatch.set(cvNotification, cvNotificationData);
  await assertSucceeds(newApplicationBatch.commit());
  assert.equal((await assertSucceeds(getDoc(employerCvNotification))).exists(), true);
  assert.equal('cvSnapshot' in (await assertSucceeds(getDoc(employerCvNotification))).data(), false);
  await assertFails(setDoc(atomicApplication, withCv));
  const namedApplication = doc(employerA, 'applications/job-a_student-atomic');
  const namedApplicationData = (await assertSucceeds(getDoc(namedApplication))).data();
  assert.deepEqual(namedApplicationData.cvSnapshot, approvedCv);
  assert.deepEqual((await assertSucceeds(getDoc(atomicApplication))).data().cvSnapshot, approvedCv);
  await assertFails(getDoc(doc(employerA, applicationCv.path)));
  await assertFails(getDoc(doc(employerB, namedApplication.path)));
  await assertFails(getDoc(doc(studentB, namedApplication.path)));
  for (const cvSnapshot of [changedCv, deleteField()]) {
    await assertFails(updateDoc(namedApplication, { status: 'accepted', cvSnapshot }));
    await assertFails(updateDoc(atomicApplication, { cvSnapshot }));
  }
  await assertSucceeds(setDoc(applicationCv, changedCv));
  await assertSucceeds(deleteDoc(applicationCv));
  assert.deepEqual((await assertSucceeds(getDoc(namedApplication))).data().cvSnapshot, approvedCv);
  console.log('PASS explicit CV snapshots authorize exact drafts, reject same-batch changes, and use verified application access');
  assert.equal(namedApplicationData.applicantName, '김민지');
  assert.equal(namedApplicationData.verifiedEmployerId, 'employer-a');
  assert.equal(namedApplicationData.jobCreatedAt.toMillis(), jobACreatedAt.getTime());
  assert.ok((await assertSucceeds(employerApplications(employerA, 'employer-a')))
    .docs.some((application) => application.id === atomicApplication.id));
  await assertFails(getDoc(doc(employerB, 'applications/job-a_student-atomic')));
  await assertFails(updateDoc(atomicApplication, {
    verifiedEmployerId: 'employer-b',
  }));
  for (const verifiedEmployerId of ['employer-b', deleteField()]) {
    await assertFails(updateDoc(namedApplication, {
      status: 'accepted',
      verifiedEmployerId,
    }));
  }
  for (const jobCreatedAt of [new Date(0), deleteField()]) {
    await assertFails(updateDoc(namedApplication, {
      status: 'accepted',
      jobCreatedAt,
    }));
  }
  await assertFails(updateDoc(atomicApplication, { applicantName: '다른 이름' }));
  await assertFails(updateDoc(namedApplication, {
    status: 'accepted',
    applicantName: '다른 이름',
  }));
  await assertSucceeds(updateDoc(doc(studentAtomic, 'users/student-atomic'), {
    fullName: '새 이름',
  }));
  assert.equal((await assertSucceeds(getDoc(namedApplication))).data().applicantName, '김민지');
  await assertFails(
    setDoc(
      doc(
        studentAtomic,
        'users/employer-a/notifications/new-application__job-a_student-atomic',
      ),
      {
        type: 'new_application',
        applicationId: 'job-a_student-atomic',
        jobTitle: 'Employer A job',
        createdAt: serverTimestamp(),
        readAt: null,
      },
    ),
  );
  await assertFails(
    setDoc(doc(studentNew, 'applications/job-b_student-new'), {
      jobId: 'job-b',
      studentId: 'student-new',
      employerId: 'employer-a',
      verifiedEmployerId: 'employer-a',
      status: 'pending',
      dateApplied: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(doc(studentNew, 'applications/job-a_student-new-2'), {
      jobId: 'job-a',
      studentId: 'student-new',
      employerId: 'employer-a',
      verifiedEmployerId: 'employer-a',
      status: 'pending',
      dateApplied: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(newApplication, {
      employerId: 'employer-b',
    }),
  );
  await assertFails(
    updateDoc(newApplication, {
      studentId: 'student-b',
    }),
  );
  await assertFails(
    updateDoc(newApplication, {
      status: 'accepted',
    }),
  );
  await assertFails(
    setDoc(newApplication, {
      jobId: 'job-a',
      studentId: 'student-new',
      employerId: 'employer-a',
      verifiedEmployerId: 'employer-a',
      status: 'pending',
      dateApplied: serverTimestamp(),
    }),
  );

  const employerAApplication = doc(employerA, 'applications/job-a_student-a');
  const employerASecondApplication = doc(
    employerA,
    'applications/job-a_student-b',
  );
  const mismatchedOwnerApplication = doc(
    employerA,
    'applications/job-b_student-mismatch',
  );

  await assertFails(
    updateDoc(doc(employerB, 'applications/job-a_student-a'), {
      status: 'accepted',
    }),
  );
  await assertFails(
    updateDoc(doc(studentA, 'applications/job-a_student-a'), {
      status: 'accepted',
    }),
  );
  await assertFails(
    updateDoc(doc(signedOut, 'applications/job-a_student-a'), {
      status: 'accepted',
    }),
  );
  await assertFails(
    updateDoc(mismatchedOwnerApplication, {
      status: 'accepted',
    }),
  );

  await assertFails(
    updateDoc(employerASecondApplication, {
      jobId: 'job-b',
    }),
  );
  await assertFails(
    updateDoc(employerASecondApplication, {
      studentId: 'student-a',
    }),
  );
  await assertFails(
    updateDoc(employerASecondApplication, {
      employerId: 'employer-b',
    }),
  );
  await assertFails(
    updateDoc(employerASecondApplication, {
      dateApplied: new Date('2026-12-01T00:00:00Z'),
    }),
  );
  await assertFails(
    updateDoc(employerASecondApplication, {
      status: 'withdrawn',
    }),
  );
  await assertFails(
    updateDoc(employerASecondApplication, {
      status: 'pending',
    }),
  );
  await assertFails(
    updateDoc(employerASecondApplication, {
      status: 'rejected',
      statusUpdatedAt: serverTimestamp(),
    }),
  );
  const invalidStatusTimestampBatch = writeBatch(employerA);
  invalidStatusTimestampBatch.update(
    employerASecondApplication,
    {
      status: 'rejected',
      statusUpdatedAt: new Date('2026-11-01T00:00:00Z'),
    },
  );
  invalidStatusTimestampBatch.set(
    doc(
      employerA,
      'users/student-b/notifications/status__rejected__job-a_student-b',
    ),
    {
      type: 'application_rejected',
      applicationId: 'job-a_student-b',
      jobTitle: 'Employer A job',
      createdAt: serverTimestamp(),
      readAt: null,
    },
  );
  await assertFails(invalidStatusTimestampBatch.commit());

  await assertSucceeds(
    updateDoc(employerAApplication, {
      status: 'accepted',
    }),
  );
  await assertSucceeds(
    updateDoc(employerASecondApplication, {
      status: 'rejected',
    }),
  );
  await assertFails(
    setDoc(
      doc(
        employerA,
        'users/student-a/notifications/status__accepted__job-a_student-a',
      ),
      {
        type: 'application_accepted',
        applicationId: 'job-a_student-a',
        jobTitle: 'Employer A job',
        createdAt: serverTimestamp(),
        readAt: null,
      },
    ),
  );

  const acceptedBatch = writeBatch(employerA);
  acceptedBatch.update(
    doc(employerA, 'applications/job-a_student-atomic'),
    {
      status: 'accepted',
      statusUpdatedAt: serverTimestamp(),
    },
  );
  acceptedBatch.set(
    doc(
      employerA,
      'users/student-atomic/notifications/status__accepted__job-a_student-atomic',
    ),
    {
      type: 'application_accepted',
      applicationId: 'job-a_student-atomic',
      jobTitle: 'Employer A job',
      createdAt: serverTimestamp(),
      readAt: null,
    },
  );
  await assertSucceeds(acceptedBatch.commit());
  assert.deepEqual((await assertSucceeds(getDoc(namedApplication))).data().cvSnapshot, approvedCv);
  assert.equal(
    (await assertSucceeds(getDoc(namedApplication))).data().verifiedEmployerId,
    'employer-a',
  );

  const rejectedBatch = writeBatch(employerB);
  rejectedBatch.update(doc(employerB, 'applications/job-b_student-b'), {
    status: 'rejected',
    statusUpdatedAt: serverTimestamp(),
  });
  rejectedBatch.set(
    doc(
      employerB,
      'users/student-b/notifications/status__rejected__job-b_student-b',
    ),
    {
      type: 'application_rejected',
      applicationId: 'job-b_student-b',
      jobTitle: 'Employer B job',
      createdAt: serverTimestamp(),
      readAt: null,
    },
  );
  await assertSucceeds(rejectedBatch.commit());

  const studentANotifications = collection(
    studentA,
    'users/student-a/notifications',
  );
  const studentAEvents = await assertSucceeds(
    getDocs(studentANotifications),
  );
  assert.equal(studentAEvents.size, 1);
  const employerAEvents = await assertSucceeds(
    getDocs(collection(employerA, 'users/employer-a/notifications')),
  );
  assert.equal(employerAEvents.size, 3);
  await assertFails(
    getDoc(
      doc(
        studentB,
        'users/student-atomic/notifications/status__accepted__job-a_student-atomic',
      ),
    ),
  );
  await assertFails(
    getDocs(collection(studentA, 'users/employer-a/notifications')),
  );

  const studentAStatusNotification = doc(
    studentAtomic,
    'users/student-atomic/notifications/status__accepted__job-a_student-atomic',
  );
  await assertSucceeds(
    updateDoc(studentAStatusNotification, {
      readAt: serverTimestamp(),
    }),
  );
  await assertFails(
    updateDoc(studentAStatusNotification, {
      jobTitle: 'Changed job title',
    }),
  );
  await assertFails(
    updateDoc(studentAStatusNotification, {
      readAt: serverTimestamp(),
    }),
  );
  await assertFails(
    setDoc(
      doc(studentA, 'users/student-a/notifications/forged-event'),
      {
        type: 'application_accepted',
        applicationId: 'job-a_student-a',
        jobTitle: 'Employer A job',
        createdAt: serverTimestamp(),
        readAt: null,
      },
    ),
  );
  await assertFails(
    setDoc(
      doc(studentA, 'users/student-b/notifications/forged-recipient'),
      {
        type: 'new_message',
        applicationId: 'job-a_student-a',
        jobTitle: 'Employer A job',
        messageId: 'missing-message',
        createdAt: serverTimestamp(),
        readAt: null,
      },
    ),
  );

  let finalizedApplication;
  await environment.withSecurityRulesDisabled(async (context) => {
    const snapshot = await getDoc(
      doc(context.firestore(), 'applications/job-a_student-a'),
    );
    finalizedApplication = snapshot.data();
  });
  assert.equal(finalizedApplication.status, 'accepted');
  assert.equal(finalizedApplication.jobId, 'job-a');
  assert.equal(finalizedApplication.studentId, 'student-a');
  assert.equal(finalizedApplication.employerId, 'employer-a');
  assert.equal(
    finalizedApplication.dateApplied.toMillis(),
    new Date('2026-11-01T00:00:00Z').getTime(),
  );

  await assertFails(deleteDoc(doc(employerA, 'jobs/job-a')));
  await assertSucceeds(updateDoc(doc(employerA, 'jobs/job-a'), { jobStatus: 'deleted' }));
  assert.equal(
    (await assertSucceeds(getDoc(namedApplication))).data().verifiedEmployerId,
    'employer-a',
  );
  await assertFails(getDoc(doc(employerB, 'applications/job-a_student-atomic')));

  const reuseJobId = 'typed-job-write';
  const reuseApplicationId = reuseJobId + '_student-atomic';
  const reuseTitle = 'Typed listing';
  const originalCreatedAt = (await assertSucceeds(getDoc(typedJobWrite))).data().createdAt;
  await assertFails(updateDoc(typedJobWrite, { createdAt: serverTimestamp() }));
  await assertSucceeds(setDoc(doc(studentAtomic, 'applications', reuseApplicationId), {
    jobId: reuseJobId,
    studentId: 'student-atomic',
    employerId: 'employer-a',
    verifiedEmployerId: 'employer-a',
    jobCreatedAt: originalCreatedAt,
    status: 'pending',
    dateApplied: serverTimestamp(),
  }));

  await assertSucceeds(updateDoc(typedJobWrite, {
    hourlyWage: 15000,
    visaRequirements: ['D-2', 'D-4'],
  }));
  assert.equal(
    (await assertSucceeds(getDoc(typedJobWrite))).data().createdAt.isEqual(originalCreatedAt),
    true,
  );

  function writeInstanceMessage(messageId, receiverId) {
    const batch = writeBatch(studentAtomic);
    batch.set(doc(studentAtomic, 'applications', reuseApplicationId, 'messages', messageId), {
      senderId: 'student-atomic',
      receiverId,
      content: 'Application message',
      timestamp: serverTimestamp(),
    });
    batch.set(doc(studentAtomic, 'users', receiverId, 'notifications', reuseApplicationId + '__' + messageId), {
      type: 'new_message',
      applicationId: reuseApplicationId,
      jobTitle: reuseTitle,
      messageId,
      createdAt: serverTimestamp(),
      readAt: null,
    });
    return batch.commit();
  }

  function readInstanceMessages(db) {
    return getDocs(collection(db, 'applications', reuseApplicationId, 'messages'));
  }

  function instanceDecision(applicationId, { notify, deleteJob = false, employer = employerA }) {
    const batch = writeBatch(employer);
    if (deleteJob) batch.delete(doc(employer, 'jobs', reuseJobId));
    batch.update(doc(employer, 'applications', applicationId), {
      status: 'accepted',
      ...(notify ? { statusUpdatedAt: serverTimestamp() } : {}),
    });
    if (notify) {
      const studentId = applicationId.slice(reuseJobId.length + 1);
      batch.set(doc(employer, 'users', studentId, 'notifications', 'status__accepted__' + applicationId), {
        type: 'application_accepted',
        applicationId,
        jobTitle: reuseTitle,
        createdAt: serverTimestamp(),
        readAt: null,
      });
    }
    return batch.commit();
  }

  function employerInstanceMessage(messageId, { notify, deleteJob = false }) {
    const batch = writeBatch(employerA);
    if (deleteJob) batch.delete(typedJobWrite);
    batch.set(doc(employerA, 'applications', reuseApplicationId, 'messages', messageId), {
      senderId: 'employer-a',
      receiverId: 'student-atomic',
      content: 'Employer message',
      timestamp: serverTimestamp(),
    });
    if (notify) {
      batch.set(doc(employerA, 'users', 'student-atomic', 'notifications', reuseApplicationId + '__' + messageId), {
        type: 'new_message',
        applicationId: reuseApplicationId,
        jobTitle: reuseTitle,
        messageId,
        createdAt: serverTimestamp(),
        readAt: null,
      });
    }
    return batch.commit();
  }

  async function assertInactiveInstance(employer, employerId) {
    await assertFails(instanceDecision(reuseApplicationId, { notify: true, employer }));
    await assertFails(readInstanceMessages(employer));
    await assertFails(readInstanceMessages(studentAtomic));
    await assertFails(writeInstanceMessage('blocked', employerId));
    assert.equal(
      (await assertSucceeds(getDoc(doc(studentAtomic, 'users', 'student-atomic', 'notifications', 'status__accepted__' + reuseApplicationId)))).exists(),
      false,
    );
    assert.equal(
      (await assertSucceeds(getDoc(doc(employer, 'users', employerId, 'notifications', reuseApplicationId + '__blocked')))).exists(),
      false,
    );
  }

  await assertSucceeds(writeInstanceMessage('original', 'employer-a'));
  assert.equal((await assertSucceeds(readInstanceMessages(employerA))).size, 1);
  assert.equal((await assertSucceeds(readInstanceMessages(studentAtomic))).size, 1);
  const snapshotApplication = doc(studentAtomic, 'applications', reuseApplicationId);
  const snapshotNotifications = collection(studentAtomic, 'users', 'student-atomic', 'notifications');
  const originalJobData = (await assertSucceeds(getDoc(typedJobWrite))).data();
  const originalApplicationData = (await assertSucceeds(getDoc(snapshotApplication))).data();
  const originalMessages = (await assertSucceeds(readInstanceMessages(studentAtomic)))
    .docs.map((message) => [message.id, message.data()]);
  const originalNotifications = (await assertSucceeds(getDocs(snapshotNotifications)))
    .docs.map((notification) => [notification.id, notification.data()]);

  async function assertInstanceBatchLeftDocumentsUnchanged() {
    assert.deepEqual((await assertSucceeds(getDoc(typedJobWrite))).data(), originalJobData);
    assert.deepEqual((await assertSucceeds(getDoc(snapshotApplication))).data(), originalApplicationData);
    assert.deepEqual(
      (await assertSucceeds(readInstanceMessages(studentAtomic)))
        .docs.map((message) => [message.id, message.data()]),
      originalMessages,
    );
    assert.deepEqual(
      (await assertSucceeds(getDocs(snapshotNotifications)))
        .docs.map((notification) => [notification.id, notification.data()]),
      originalNotifications,
    );
  }

  for (const notify of [false, true]) {
    await assertFails(instanceDecision(reuseApplicationId, { notify, deleteJob: true }));
    await assertInstanceBatchLeftDocumentsUnchanged();
    await assertFails(employerInstanceMessage('delete-job-message', { notify, deleteJob: true }));
    await assertInstanceBatchLeftDocumentsUnchanged();
  }

  await assertSucceeds(employerInstanceMessage('valid-employer-message', { notify: true }));
  assert.equal(
    (await assertSucceeds(getDoc(doc(snapshotNotifications, reuseApplicationId + '__valid-employer-message')))).data().type,
    'new_message',
  );

  const validDecisionId = reuseJobId + '_student-new';
  const validDecisionApplication = doc(studentNew, 'applications', validDecisionId);
  await assertSucceeds(setDoc(validDecisionApplication, {
    jobId: reuseJobId,
    studentId: 'student-new',
    employerId: 'employer-a',
    verifiedEmployerId: 'employer-a',
    jobCreatedAt: originalCreatedAt,
    status: 'pending',
    dateApplied: serverTimestamp(),
  }));
  await assertSucceeds(instanceDecision(validDecisionId, { notify: true }));
  assert.equal((await assertSucceeds(getDoc(validDecisionApplication))).data().status, 'accepted');
  assert.equal(
    (await assertSucceeds(getDoc(doc(studentNew, 'users', 'student-new', 'notifications', 'status__accepted__' + validDecisionId)))).data().type,
    'application_accepted',
  );

  // Simulate an old listing removed out of band before its ID was reused.
  await environment.withSecurityRulesDisabled(async (context) => {
    await deleteDoc(doc(context.firestore(), typedJobWrite.path));
  });
  await assertInactiveInstance(employerA, 'employer-a');
  const history = doc(employerA, 'applications', reuseApplicationId);
  async function assertVerifiedHistoryVisibility() {
    assert.equal((await assertSucceeds(getDoc(history))).data().status, 'pending');
    const originalEmployerHistory = await assertSucceeds(employerApplications(employerA, 'employer-a'));
    assert.ok(originalEmployerHistory.docs.some((application) => application.id === reuseApplicationId));
    await assertFails(getDoc(doc(employerB, 'applications', reuseApplicationId)));
    const unrelatedEmployerHistory = await assertSucceeds(employerApplications(employerB, 'employer-b'));
    assert.ok(!unrelatedEmployerHistory.docs.some((application) => application.id === reuseApplicationId));
    await assertFails(getDocs(query(
      collection(employerB, 'applications'),
      where('jobId', '==', reuseJobId),
    )));
    await assertFails(employerApplications(employerB, 'employer-a'));
    assert.equal((await assertSucceeds(getDoc(snapshotApplication))).data().status, 'pending');
    const studentHistory = await assertSucceeds(getDocs(query(
      collection(studentAtomic, 'applications'),
      where('studentId', '==', 'student-atomic'),
    )));
    assert.ok(studentHistory.docs.some((application) => application.id === reuseApplicationId));
  }

  await assertVerifiedHistoryVisibility();

  const replacementStudentCv = doc(studentA, cvPath);
  await assertSucceeds(setDoc(replacementStudentCv, approvedCv));
  for (const [employer, employerId] of [[employerA, 'employer-a'], [employerB, 'employer-b']]) {
    const replacement = doc(employer, 'jobs', reuseJobId);
    await assertFails(setDoc(replacement, {
      title: reuseTitle,
      description: 'Replacement listing',
      location: 'Seoul',
      requirements: 'Experience preferred.',
      employerId,
      createdAt: originalCreatedAt,
    }));
    await assertSucceeds(setDoc(replacement, {
      title: reuseTitle,
      description: 'Replacement listing',
      location: 'Seoul',
      requirements: 'Experience preferred.',
      employerId,
      createdAt: serverTimestamp(),
    }));
    const replacementCreatedAt = (await assertSucceeds(getDoc(replacement))).data().createdAt;
    assert.equal(replacementCreatedAt.isEqual(originalCreatedAt), false);
    await assertFails(setDoc(doc(studentA, 'applications', reuseJobId + '_student-a'), {
      jobId: reuseJobId,
      studentId: 'student-a',
      employerId,
      verifiedEmployerId: employerId,
      jobCreatedAt: originalCreatedAt,
      status: 'pending',
      dateApplied: serverTimestamp(),
      cvSnapshot: approvedCv,
    }));

    await assertInactiveInstance(employer, employerId);
    await assertVerifiedHistoryVisibility();
    await environment.withSecurityRulesDisabled(async (context) => {
      await deleteDoc(doc(context.firestore(), replacement.path));
    });
  }

  // A fresh employer inbox can access multiple eligible threads independently.
  const inboxThreads = [
    { jobId: 'inbox-cafe', studentId: 'student-a', reply: 'Cafe interview' },
    { jobId: 'inbox-library', studentId: 'student-b', reply: 'Library interview' },
  ];
  const unavailableApplication = 'inbox-deleted_student-a';
  await environment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    for (const { jobId, studentId } of inboxThreads) {
      await setDoc(doc(db, 'jobs', jobId), { employerId: 'employer-a' });
      await setDoc(doc(db, 'applications', `${jobId}_${studentId}`), {
        jobId,
        studentId,
        employerId: 'employer-a',
        verifiedEmployerId: 'employer-a',
        status: 'pending',
      });
    }
    await setDoc(doc(db, 'applications', unavailableApplication), {
      jobId: 'inbox-deleted',
      studentId: 'student-a',
      employerId: 'employer-a',
      verifiedEmployerId: 'employer-a',
      status: 'pending',
    });
  });

  const inbox = await assertSucceeds(getDocsFromServer(query(
    collection(employerA, 'applications'),
    where('verifiedEmployerId', '==', 'employer-a'),
  )));
  const inboxIds = inbox.docs.map((application) => application.id);
  for (const { jobId, studentId, reply } of inboxThreads) {
    const applicationId = `${jobId}_${studentId}`;
    assert.ok(inboxIds.includes(applicationId));
    const path = `applications/${applicationId}/messages`;
    await assertSucceeds(setDoc(doc(employerA, path, 'employer-reply'), {
      senderId: 'employer-a',
      receiverId: studentId,
      content: reply,
      timestamp: serverTimestamp(),
    }));
    for (const uid of ['employer-a', studentId]) {
      const freshClient = environment.authenticatedContext(uid, { email_verified: true }).firestore();
      const message = await assertSucceeds(getDoc(doc(freshClient, path, 'employer-reply')));
      assert.equal(message.data()?.content, reply);
      const history = await assertSucceeds(getDocsFromServer(
        query(collection(freshClient, path), orderBy('timestamp')),
      ));
      assert.deepEqual(history.docs.map((message) => message.data().content), [reply]);
    }
    await assertFails(getDoc(doc(employerB, path, 'employer-reply')));
    await assertFails(getDocsFromServer(collection(employerB, path)));
  }

  assert.ok(inboxIds.includes(unavailableApplication));
  const unavailablePath = `applications/${unavailableApplication}/messages`;
  await assertFails(getDocsFromServer(collection(employerA, unavailablePath)));
  await assertFails(setDoc(doc(employerA, unavailablePath, 'invalid-reply'), {
    senderId: 'employer-a',
    receiverId: 'student-a',
    content: 'Unavailable conversation',
    timestamp: serverTimestamp(),
  }));
  const ambiguousPath = 'applications/legacy-unbound/messages';
  await environment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'applications/legacy-unbound'), {
      jobId: 'inbox-cafe', studentId: 'student-a', status: 'pending',
    });
    await setDoc(doc(db, ambiguousPath, 'historical'), {
      senderId: 'student-a', receiverId: 'employer-a', content: 'Synthetic history',
    });
  });
  for (const client of [studentA, employerA, employerB, studentB, signedOut]) {
    await assertFails(getDoc(doc(client, ambiguousPath, 'historical')));
    await assertFails(getDocsFromServer(collection(client, ambiguousPath)));
    await assertFails(setDoc(doc(client, ambiguousPath, 'new'), {
      senderId: 'student-a', receiverId: 'employer-a',
      content: 'Synthetic message', timestamp: serverTimestamp(),
    }));
  }
  const unverified = environment.authenticatedContext('unverified-test', {
    email_verified: false,
  }).firestore();
  const unverifiedProfile = doc(unverified, 'users/unverified-test');
  await assertSucceeds(setDoc(unverifiedProfile, {
    role: 'employer', fullName: 'Synthetic Employer', businessName: 'Synthetic Business',
  }));
  await assertSucceeds(getDoc(unverifiedProfile));
  await assertFails(updateDoc(unverifiedProfile, { role: 'student' }));
  await assertFails(updateDoc(unverifiedProfile, { employerApproved: true }));
  if (ownershipOnly) {
    await assertSucceeds(getDocs(collection(unverified, 'jobs')));
    await assertFails(getDocsFromServer(collection(unverified, ambiguousPath)));
    console.log('PASS ownership-only rollout supports old sessions without opening ambiguous history');
  } else {
    await assertFails(getDocs(collection(unverified, 'jobs')));
    await assertFails(setDoc(doc(unverified, 'jobs/unverified-test-job'), {
      employerId: 'unverified-test', title: 'Synthetic job',
      requirements: 'None', description: 'Synthetic description',
      location: 'Synthetic location', createdAt: serverTimestamp(),
    }));
    const unverifiedParticipant = environment.authenticatedContext('student-a', {
      email_verified: false,
    }).firestore();
    await assertFails(getDocsFromServer(
      collection(unverifiedParticipant, 'applications/inbox-cafe_student-a/messages'),
    ));
    const unverifiedEmployer = environment.authenticatedContext('employer-a', {
      email_verified: false,
    }).firestore();
    const protectedApplication = 'applications/inbox-cafe_student-a';
    await assertFails(updateDoc(doc(unverifiedEmployer, 'jobs/inbox-cafe'), { title: 'Synthetic edit' }));
    await assertFails(setDoc(doc(unverifiedParticipant, 'applications/inbox-library_student-a'), {
      jobId: 'inbox-library', studentId: 'student-a', employerId: 'employer-a',
      verifiedEmployerId: 'employer-a', status: 'pending', dateApplied: serverTimestamp(),
    }));
    for (const status of ['accepted', 'rejected']) {
      await assertFails(updateDoc(doc(unverifiedEmployer, protectedApplication), { status }));
    }
    await assertFails(getDoc(doc(unverifiedParticipant, protectedApplication)));
    await assertFails(setDoc(doc(unverifiedParticipant, protectedApplication, 'messages', 'unverified'), {
      senderId: 'student-a', receiverId: 'employer-a', content: 'Synthetic message',
      timestamp: serverTimestamp(),
    }));
    const privateCv = doc(unverifiedParticipant, 'users/student-a/studentCv/current');
    await assertFails(getDoc(privateCv));
    await assertFails(setDoc(privateCv, { schemaVersion: 1, summary: 'Synthetic CV' }));
    await assertFails(getDocs(collection(unverifiedParticipant, 'users/student-a/notifications')));
    await assertFails(getDocs(query(collection(unverifiedParticipant, 'communityPosts'),
      where('state', '==', 'visible'), limit(10))));
    await assertFails(setDoc(doc(collection(unverifiedParticipant, 'communityPosts')), {
      authorUid: 'student-a', state: 'visible', category: 'general',
      title: 'Synthetic post', body: 'Synthetic text', createdAt: serverTimestamp(),
    }));

    console.log('PASS unverified users can recover profiles but cannot use protected features');
  }

  const emailOwner = (verified, email) => environment.authenticatedContext('email-correction-test', {
    email_verified: verified, email,
  }).firestore();
  const profilePath = 'users/email-correction-test';
  const originalEmail = 'original@example.test';
  const correctedEmail = 'corrected@example.test';
  const original = emailOwner(false, originalEmail);
  const prior = emailOwner(true, originalEmail);
  const ownedApplication = 'applications/inbox-library_email-correction-test';
  await assertFails(setDoc(doc(original, profilePath), { role: 'student', fullName: 'Email owner', email: correctedEmail }));
  await assertSucceeds(setDoc(doc(original, profilePath), { role: 'student', fullName: 'Email owner', email: originalEmail }));
  await assertFails(updateDoc(doc(original, profilePath), { email: correctedEmail }));
  await assertFails(updateDoc(doc(emailOwner(false, correctedEmail), profilePath), { email: correctedEmail }));
  await assertSucceeds(setDoc(doc(prior, ownedApplication), {
    jobId: 'inbox-library', studentId: 'email-correction-test',
    employerId: 'employer-a', verifiedEmployerId: 'employer-a',
    status: 'pending', dateApplied: serverTimestamp(),
  }));
  await assertSucceeds(setDoc(doc(prior, profilePath, 'studentCv', 'current'), {
    schemaVersion: 1, summary: 'Synthetic CV under the same owner',
  }));
  const corrected = emailOwner(true, correctedEmail);
  await assertSucceeds(getDoc(doc(corrected, ownedApplication)));
  await assertSucceeds(updateDoc(doc(corrected, profilePath), { email: correctedEmail }));
  await assertFails(updateDoc(doc(studentB, profilePath), { email: correctedEmail }));
  await assertSucceeds(getDoc(doc(emailOwner(true, correctedEmail), profilePath, 'studentCv', 'current')));
  await assertFails(getDoc(doc(studentB, profilePath, 'studentCv', 'current')));
  console.log('PASS profile email mirrors the verified token and CV ownership remains UID-based');

  const profileRules = environment.authenticatedContext('profile-validation', {
    email_verified: true,
    email: 'profile-validation@example.test',
  }).firestore();
  const profileDoc = doc(profileRules, 'users/profile-validation');
  for (const invalid of [
    { role: 'student' },
    { role: 'employer' },
    { role: 'employer', businessName: 'Business' },
    { role: 'student', fullName: '' },
    { role: 'student', fullName: ' \t\u3000' },
    { role: 'student', fullName: 42 },
    { role: 'employer', fullName: 'Employer' },
    { role: 'employer', fullName: 'Employer', businessName: '' },
    { role: 'employer', fullName: 'Employer', businessName: ' \n' },
    { role: 'employer', fullName: 'Employer', businessName: false },
    { role: 'admin', fullName: 'Admin' },
  ]) {
    await assertFails(setDoc(profileDoc, invalid));
  }
  await assertSucceeds(setDoc(profileDoc, {
    role: 'student', fullName: 'Valid Student', email: 'profile-validation@example.test',
  }));
  await assertFails(updateDoc(profileDoc, { role: 'employer' }));
  await assertFails(updateDoc(profileDoc, { fullName: deleteField() }));
  const newEmployer = environment.authenticatedContext('new-employer', {
    email_verified: true,
  }).firestore();
  await assertSucceeds(setDoc(doc(newEmployer, 'users/new-employer'), {
    role: 'employer', fullName: 'Valid Employer', businessName: 'Valid Business',
  }));
  await assertFails(updateDoc(doc(newEmployer, 'users/new-employer'), { businessName: deleteField() }));
  const legacyStudentUid = 'legacy-repair-student';
  const legacyStudentPath = `users/${legacyStudentUid}`;
  const legacyCvPath = `${legacyStudentPath}/studentCv/current`;
  const legacyEmployerUid = 'legacy-incomplete';
  const legacyPath = `users/${legacyEmployerUid}`;
  const legacyJobPath = 'jobs/legacy-repair-job';
  const legacyJob = { employerId: legacyEmployerUid, title: 'Synthetic repair test job' };
  await environment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await Promise.all([
      setDoc(doc(db, legacyStudentPath), { role: 'student' }),
      setDoc(doc(db, legacyCvPath), draft),
      setDoc(doc(db, legacyPath), { role: 'employer', fullName: 42, businessName: '  ', retained: 'data' }),
      setDoc(doc(db, legacyJobPath), legacyJob),
    ]);
  });
  const legacyStudent = environment.authenticatedContext(legacyStudentUid, {
    email_verified: true,
  }).firestore();
  const studentProfile = doc(legacyStudent, legacyStudentPath);
  const studentCv = doc(legacyStudent, legacyCvPath);
  await assertSucceeds(getDoc(studentProfile));
  await assertFails(getDoc(studentCv));
  await assertFails(updateDoc(studentCv, { summary: 'Denied before repair' }));
  await assertFails(getDocs(collection(legacyStudent, 'jobs')));
  await assertFails(updateDoc(studentProfile, { role: 'employer', fullName: 'Legacy Student', businessName: 'Example' }));
  await assertSucceeds(updateDoc(studentProfile, { fullName: 'Legacy Student' }));
  const repairedStudent = await assertSucceeds(getDoc(studentProfile));
  assert.equal(repairedStudent.id, legacyStudentUid);
  assert.equal(repairedStudent.data().role, 'student');
  assert.deepEqual((await assertSucceeds(getDoc(studentCv))).data(), draft);
  await assertSucceeds(getDoc(doc(legacyStudent, legacyJobPath)));

  const legacy = environment.authenticatedContext(legacyEmployerUid, {
    email_verified: true, email: 'legacy@example.test',
  }).firestore();
  const ownJob = doc(legacy, legacyJobPath);
  await assertFails(getDocs(collection(legacy, 'jobs')));
  await assertFails(updateDoc(ownJob, { title: 'Denied before repair' }));
  await assertSucceeds(updateDoc(doc(legacy, legacyPath), { email: 'legacy@example.test' }));
  await assertFails(updateDoc(doc(legacy, legacyPath), { role: 'student', fullName: 'Legacy Employer' }));
  await assertSucceeds(updateDoc(doc(legacy, legacyPath), { fullName: 'Legacy Employer' }));
  await assertFails(getDoc(doc(legacy, 'jobs/job-a')));
  await assertSucceeds(updateDoc(doc(legacy, legacyPath), { businessName: 'Legacy Business' }));
  const repaired = await assertSucceeds(getDoc(doc(legacy, legacyPath)));
  assert.equal(repaired.id, legacyEmployerUid);
  assert.equal(repaired.data().role, 'employer');
  assert.equal(repaired.data().retained, 'data');
  assert.deepEqual((await assertSucceeds(getDoc(ownJob))).data(), legacyJob);
  console.log('PASS required profile fields, in-place student and employer repair, and unchanged CV/job ownership');

  await environment.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    for (const [id, data] of [
      ['legacy-recorded', { employerId: 'employer-a' }],
      ['legacy-conflict', { employerId: 'employer-b', verifiedEmployerId: 'employer-a' }],
    ]) {
      await setDoc(doc(db, 'applications', id), {
        jobId: 'inbox-cafe', studentId: 'student-a', status: 'pending', ...data,
      });
    }
  });
  await assertFails(getDoc(doc(employerA, 'applications/legacy-recorded')));
  await assertSucceeds(getDoc(doc(studentA, 'applications/legacy-recorded')));
  await assertSucceeds(getDocsFromServer(collection(employerA, 'applications/legacy-recorded/messages')));
  await assertFails(getDocsFromServer(collection(employerB, 'applications/legacy-recorded/messages')));
  for (const client of [employerA, employerB, studentA]) {
    await assertFails(getDocsFromServer(collection(client, 'applications/legacy-conflict/messages')));
  }
  const referralPath = 'jobs/student-referral';
  const referral = doc(studentA, referralPath);
  const referralFields = {
    referralAuthorId: 'student-a',
    permissionToShare: true,
    title: 'Cafe referral',
    description: 'Prepare and serve drinks',
    location: 'Seoul',
    requirements: 'Weekend availability',
    workplaceName: 'Cafe A',
    workingHours: '10:00–14:00',
    vacancies: 2,
    employerContact: 'private@example.test',
    hourlyWage: 12000,
    workType: 'Part-time',
    createdAt: serverTimestamp(),
  };
  await assertFails(setDoc(referral, { ...referralFields, permissionToShare: false }));
  await assertFails(setDoc(referral, { ...referralFields, referralAuthorId: 'student-b' }));
  await assertFails(setDoc(referral, { ...referralFields, employerId: 'employer-a' }));
  await assertFails(setDoc(referral, { ...referralFields, vacancies: 0 }));
  await assertSucceeds(setDoc(referral, referralFields));
  assert.equal((await getDoc(doc(studentA, 'users/student-a'))).data().role, 'student');
  assert.equal((await assertSucceeds(getDoc(doc(studentB, referralPath)))).data().employerContact,
    'private@example.test');
  await assertFails(getDoc(doc(environment.unauthenticatedContext().firestore(), referralPath)));
  await assertFails(updateDoc(doc(employerA, referralPath), { title: 'Contact match confers no ownership' }));
  await assertFails(updateDoc(doc(employerA, referralPath), { employerId: 'employer-a' }));
  await assertFails(updateDoc(doc(studentB, referralPath), { jobStatus: 'deleted' }));
  await assertFails(updateDoc(referral, { employerId: 'employer-a' }));
  await assertFails(updateDoc(referral, { referralAuthorId: 'student-b' }));
  await assertFails(deleteDoc(referral));
  await assertSucceeds(updateDoc(referral, { vacancies: 3 }));

  const referralCreatedAt = (await getDoc(referral)).data().createdAt;
  function applyToReferral(db, studentId) {
    return setDoc(doc(db, 'applications', 'student-referral_' + studentId), {
      jobId: 'student-referral',
      studentId,
      employerId: 'employer-a',
      verifiedEmployerId: 'employer-a',
      jobCreatedAt: referralCreatedAt,
      status: 'pending',
      dateApplied: serverTimestamp(),
    });
  }
  await assertFails(applyToReferral(studentB, 'student-b'));
  await environment.withSecurityRulesDisabled(async (context) => {
    await updateDoc(doc(context.firestore(), referralPath), { employerId: 'employer-a' });
  });

  const employerReferral = doc(employerA, referralPath);
  await assertFails(updateDoc(doc(employerB, referralPath), { jobStatus: 'filled' }));
  await assertFails(updateDoc(employerReferral, { employerId: 'employer-b' }));
  await assertSucceeds(updateDoc(employerReferral, { workingHours: '11:00–15:00' }));
  await assertSucceeds(updateDoc(referral, { vacancies: 4 }));
  await assertSucceeds(applyToReferral(studentB, 'student-b'));
  const messagePath = 'applications/student-referral_student-b/messages/first';
  await assertSucceeds(setDoc(doc(studentB, messagePath), {
    senderId: 'student-b',
    receiverId: 'employer-a',
    content: 'Is the position still available?',
    timestamp: serverTimestamp(),
  }));
  await assertSucceeds(updateDoc(employerReferral, { jobStatus: 'filled' }));
  await assertFails(applyToReferral(studentNew, 'student-new'));
  await assertFails(updateDoc(employerReferral, { jobStatus: 'active' }));
  await assertSucceeds(updateDoc(employerReferral, { jobStatus: 'deleted' }));
  await assertFails(deleteDoc(employerReferral));
  await assertFails(applyToReferral(studentNew, 'student-new'));
  await assertSucceeds(getDoc(doc(employerA, 'applications/student-referral_student-b')));
  await assertSucceeds(getDoc(doc(employerA, messagePath)));
  await assertSucceeds(getDoc(doc(studentB, messagePath)));
  await assertFails(getDoc(doc(studentA, messagePath)));

  const authorManaged = doc(studentA, 'jobs/author-managed-referral');
  await assertSucceeds(setDoc(authorManaged, referralFields));
  await assertSucceeds(updateDoc(authorManaged, { jobStatus: 'filled' }));
  await assertSucceeds(updateDoc(authorManaged, { jobStatus: 'deleted' }));
  console.log('PASS student referral consent, authorization, linking, application routing, and history after closure/deletion');

  console.log('PASS legacy parent access requires a trusted inbox snapshot and conflicting chat ownership is denied');

  console.log('PASS ambiguous legacy history denies reads, queries and writes');

  console.log('PASS eligible inbox threads retain separate server history and unavailable chat is denied');

  console.log('PASS employer application GET and LIST require verifiedEmployerId and an employer profile');
  console.log('PASS job employer names match the profile source, remain immutable, and preserve profile privacy');
  console.log('PASS job work types and schedules are optional for legacy writes and validated for authorized employer writes');
  console.log('PASS Employer B cannot read Employer A applications');
  console.log('PASS unrelated students and signed-out users cannot list others’ applications');
  console.log('PASS students retain own-application reads');
  console.log('PASS create validates job-derived employerId and ownership is immutable');
  console.log('PASS only the owning Employer can accept or reject a pending application');
  console.log('PASS application ownership and date fields cannot change');
  console.log('PASS final decisions and invalid status transitions are denied');
  console.log('PASS verified application creates and legacy decisions and messages work without notifications');
  console.log('PASS updated application, decision, and message events atomically create notifications');
  console.log('PASS notifications cannot be forged, duplicated, stale, misaddressed, or mistimed');
  console.log('PASS users can read only their own notification records');
  console.log('PASS only recipients can mark notifications read and cannot forge events');
  console.log('PASS unverified applications are hidden from employer reads and remain visible to their students');
  console.log('PASS only application participants can read and send messages');
  console.log('PASS chat messages enforce participant identity, schema, and immutability');
  console.log('PASS deleted applications and missing jobs deny chat access');
  console.log('PASS legacy applications with recorded ownership retain authorized chat access');
  console.log('PASS verifiedEmployerId is required on create, bound to the job owner, immutable, and retained after job deletion');
  console.log('PASS unverified application batches create neither document and a Phase 1 retry reaches the verified employer inbox');
  console.log('PASS verified employer and student history survives job deletion and replacement without disclosure to unrelated employers');
  console.log('PASS timestamp snapshots are immutable and prevent replaced or missing jobs from enabling decisions, chat, or notifications');
  console.log('PASS valid snapshot-backed application decisions and messages create their notifications');
  console.log('PASS deleting the job in a decision or message batch, with or without notifications, leaves every affected document unchanged');
} finally {
  await environment.cleanup();
}
