# Siyar Al-Sahaba — Offline Storage & Synchronization Architecture

**Document Version**: 1.0.0  
**Phase**: 01 — Architecture & Technical Design  
**Status**: Ready for Human Approval  
**Author**: Antigravity  

---

## 1. Offline-First Principles & Invariants

The application must be fully functional in offline environments (such as flights, travels, or areas with intermittent connectivity). The offline architecture is governed by four non-negotiable invariants:

1. **Local Database as Single Source of Truth (SSOT)**: The presentation layer binds exclusively to local storage. Screen rendering is instantaneous and does not block on network requests.
2. **Idempotent Synchronization**: Re-running any sync operation (downstream delta fetch or upstream queue flush) multiple times produces the exact same final state.
3. **Monotonic Progress Guarantee**: Once a story is marked completed (`isCompleted: true`), stale background syncs or older offline updates can never demote the status back to incomplete.
4. **Resilient Local Queue**: All local mutations are written to a durable SQLite/Isar queue before network dispatch, surviving app termination, OS memory reclaim, and crashes.

---

## 2. Local Database Schema & Entities

The local storage layer will use **Isar Database** (or **Drift**) with typed entity models mirroring the clean domain:

```
Local Database
├── LocalStory             (id, name, laqab, medallion, teaser, categoryIds, summary, fullHtml, refs, sortOrder)
├── LocalCategory          (id, nameAr, descriptionAr, sortOrder, storyCount)
├── LocalTimelineEvent     (id, yearCE, badge, title, description, sortOrder)
├── LocalReferenceWork     (id, title, author, deathYear, sortOrder)
├── LocalWisdomArticle     (id, numberBadge, title, body, sortOrder)
├── LocalQuote             (id, text, source, sortOrder)
├── LocalReadingProgress   (storyId, isStarted, isCompleted, scrollPercent, lastReadAt, completedAt, isDirty)
├── LocalBookmark          (storyId, createdAt, isDirty)
└── SyncQueueItem          (id, entityType, entityId, operationType, payloadJson, timestamp, retryCount)
```

---

## 3. Two-Way Synchronization Lifecycle

```
[ User Interaction ]
        │
        ▼
[ Write to Local DB ] ─── (Immediate UI Update)
        │
        ▼
[ Enqueue SyncQueueItem ] ─── (Persistent Transaction)
        │
        ▼
[ Network Listener: Online? ]
   ├── NO  ──► Wait for ConnectivityRestored event
   └── YES ──► Flush Sync Queue in Chronological Batches
                    │
                    ▼
          [ Firestore Batch Write ]
                    │
                    ▼
          [ Mark Queue Item Completed / Delete Item ]
```

### 3.1 Downstream Sync (Cloud → Local Device)
- **Startup Delta Sync**: When the app initializes with internet access, it performs a lightweight check:
  ```dart
  final lastSync = await prefs.getLastContentSyncTimestamp();
  final updatedStories = await firestore
      .collection('stories')
      .where('updatedAt', '>', lastSync)
      .get();
  
  if (updatedStories.docs.isNotEmpty) {
    await localDb.upsertStories(updatedStories.docs.map(StoryDto.fromFirestore));
    await prefs.setLastContentSyncTimestamp(DateTime.now());
  }
  ```
- **Bandwidth Efficiency**: If no content has been updated by an admin, the query returns 0 documents, consuming minimal Firestore read quota.

### 3.2 Upstream Sync (Device → Cloud)
1. When the user bookmarks a companion or completes a biography, the local entity is updated with `isDirty = true` and a `SyncQueueItem` is generated.
2. The `SyncCoordinator` monitors `connectivity_plus`. When connectivity is active:
   - Items are dequeued in batches (up to 20 operations).
   - Firestore batched writes are executed atomically.
   - Upon confirmed server acknowledgment, the local queue items are pruned.

---

## 4. Conflict Resolution Policy

### 4.1 Multi-Device Reading Progress Conflict Resolution
Consider a user reading on a tablet (offline) and a phone (online):

| Scenario | Local Device State | Incoming Cloud State | Resolution Rule | Final State |
| :--- | :--- | :--- | :--- | :--- |
| **Story Completion** | `isCompleted: true` | `isCompleted: false` | **Monotonic Rule**: Completion always wins over non-completion. | `isCompleted: true` |
| **Scroll Progress** | `scroll: 0.40, time: T1` | `scroll: 0.85, time: T2 (T2 > T1)` | **Last-Write-Wins (LWW)** based on newer timestamp. | `scroll: 0.85` |
| **Bookmarks** | Deleted locally while offline | Active on cloud | If local action occurred after cloud state timestamp, local delete takes precedence. | Bookmark removed |

### 4.2 Achievement Engine Determinism
- Achievements are evaluated deterministically by the local engine using the combined progress records.
- When an achievement is unlocked offline:
  1. The user immediately receives the visual celebration in the UI.
  2. The unlocked badge is stored locally with `unlockedAt = DateTime.now()`.
  3. A sync operation is scheduled for `users/{uid}/achievements/{achievementId}`.
  4. Server-side duplicate writes are idempotent (`SetOptions(merge: true)`).

---

## 5. Retry Policy & Resilience

1. **Exponential Backoff**:
   - If upstream sync fails due to network dropouts or Firestore rate limits:
     $$\text{Delay} = \min(2^{\text{retryCount}} \times 1.5\text{s} + \text{jitter}, 60\text{s})$$
2. **Crash Resilience**:
   - Because the queue is committed to SQLite/Isar in the same transaction as the local progress update, app kill or battery death never leaves un-enqueued operations.
3. **Poison Pill Handling**:
   - If a queue item fails with a non-retryable error (e.g. schema rejection or authorization revocation), it is moved to a `DeadLetterQueue` table for diagnostic inspection rather than halting the sync pipeline.
