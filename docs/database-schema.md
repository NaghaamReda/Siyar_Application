# Siyar Al-Sahaba — Database Schema & Firestore Data Model

**Document Version**: 1.0.0  
**Phase**: 01 — Architecture & Technical Design  
**Status**: Ready for Human Approval  
**Author**: Antigravity  

---

## 1. Design Principles & Query Pattern Rationale

The database schema is designed around **Firestore cost minimization, offline-read performance, and query efficiency**, strictly avoiding naive patterns that cause unbounded reads or write hotspots.

### 1.1 Document Size & Bandwidth Economics
- In the existing site, the entire 127 biographies total ~389 KB of HTML (average ~715 characters per full biography, maximum ~1,906 characters).
- Firestore allows up to **1 MB per document**. A single biography with sections, summary, and citations averages **1.5 KB to 3.5 KB**, well below the limit.
- **Decision**: Embed the full biography sections and references inside each `stories/{storyId}` document. Storing sections in subcollections would require 2x–3x more read operations per story read. By embedding them, a single document read retrieves the complete biography.
- **Pre-computed Normalization**: Each document stores a `normalizedName` and `searchKeywords` array computed during migration, enabling instant prefix and token matching without client-side CPU overhead.

---

## 2. Collection Architecture & Document Specifications

```
firestore/
├── stories/{storyId}                     # 127 Companions (Public Read, Admin Write)
├── categories/{categoryId}               # 6 Categories (Public Read, Admin Write)
├── timeline_events/{eventId}             # 14 Milestones (Public Read, Admin Write)
├── reference_works/{refId}               # 10 Reference Books (Public Read, Admin Write)
├── wisdom_articles/{articleId}           # 3 Lessons (Public Read, Admin Write)
├── quotes/{quoteId}                      # 3 Hadith / Quran Slides (Public Read, Admin Write)
├── achievements/{achievementId}          # System Badges (Public Read, Admin Write)
│
└── users/{uid}/                          # User Root Document
    ├── progress/{storyId}                # Reading Progress per Story (User Owner Read/Write)
    ├── bookmarks/{storyId}               # User Bookmarks (User Owner Read/Write)
    └── achievements/{achievementId}      # Unlocked Badges (User Owner Read/Write)
```

---

### 2.1 Collection: `stories`
- **Path**: `stories/{storyId}`
- **Security**: Public read (`resource.data.isPublished == true`), Admin write only.
- **Canonical ID Strategy**: Alphanumeric kebab-case slug. For Card #41 (`bura'a`), canonical ID is `bura-a` with `legacyId: "bura'a"` stored explicitly.

#### Document Example (`stories/abu-bakr`):
```json
{
  "id": "abu-bakr",
  "legacyId": "abu-bakr",
  "name": "أبو بكرٍ الصِّدِّيق",
  "normalizedName": "ابو بكر الصديق",
  "searchKeywords": ["ابو", "بكر", "الصديق", "امين", "الامه", "عتيق"],
  "laqab": "أمينُ هذه الأمة",
  "medallion": "أ",
  "teaser": "أولُ من أسلم من الرجال، ورفيقُ الغار، وأولُ أئمة الهدى.",
  "categoryIds": ["kholafa", "muhajir"],
  "summary": "عبد الله بن عثمان بن عامر القرشي التيمي، الملقب بالصديق، رفيق رسول الله ﷺ وأول الخلفاء الراشدين...",
  "sections": [
    {
      "title": "إسلامُه وصحبتُه",
      "body": "أسلم رضي الله عنه دون تردد، فكان أول رجلٍ يدخل في الإسلام..."
    },
    {
      "title": "خلافتُه وأثرُه",
      "body": "اجتمع الصحابة في سقيفة بني ساعدة بعد وفاة النبي ﷺ فبايعوه، فكان أول خلفاء الراشدين..."
    },
    {
      "title": "وفاتُه",
      "body": "أصيب بحمى ذات النطقين بعد خلافةٍ قاربت العامين والنصف... وتوفي سنة ١٣هـ."
    }
  ],
  "citations": [
    {
      "rawText": "«السيرة النبوية» لابن هشام — قصة الغار والهجرة.",
      "workTitle": "السيرة النبوية",
      "author": "ابن هشام",
      "context": "قصة الغار والهجرة",
      "refId": "ref-01"
    },
    {
      "rawText": "صحيح البخاري — حديث الغار وبدء الوحي.",
      "workTitle": "صحيح البخاري",
      "author": "الإمام البخاري",
      "context": "حديث الغار وبدء الوحي",
      "refId": "ref-02"
    }
  ],
  "sortOrder": 1,
  "isPublished": true,
  "version": 1,
  "createdAt": "2026-09-18T00:00:00Z",
  "updatedAt": "2026-09-18T00:00:00Z"
}
```

---

### 2.2 Collection: `categories`
- **Path**: `categories/{categoryId}`
- **Security**: Public read, Admin write.
- **Canonical IDs**: `kholafa`, `ulama`, `qadah`, `muhajir`, `ansar`, `nisaa`.

#### Document Example (`categories/kholafa`):
```json
{
  "id": "kholafa",
  "nameAr": "الخلفاء الراشدون",
  "descriptionAr": "أئمة الهدى وقادة الأمة الأربعة الذين تولوا الخلافة بعد رسول الله ﷺ.",
  "sortOrder": 1,
  "storyCount": 4,
  "isActive": true,
  "updatedAt": "2026-09-18T00:00:00Z"
}
```

---

### 2.3 Collection: `timeline_events`
- **Path**: `timeline_events/{eventId}`
- **Security**: Public read, Admin write.
- **Canonical IDs**: `event-01` to `event-14`.

#### Document Example (`timeline_events/event-01`):
```json
{
  "id": "event-01",
  "yearCE": 610,
  "yearAH": null,
  "badge": "٦١٠م",
  "datetimeTag": "0610",
  "title": "نزولُ الوحي",
  "description": "نزل جبريل عليه السلام بالنبيِّ ﷺ في غار حراء بقولِه تعالى: ﴿اقْرَأْ بِاسْمِ رَبِّكَ الَّذِي خَلَقَ﴾، فصدَّقته خديجةُ وكانت أول من أسلم من الناس أجمعين...",
  "sortOrder": 1,
  "updatedAt": "2026-09-18T00:00:00Z"
}
```

---

### 2.4 Collection: `reference_works`
- **Path**: `reference_works/{refId}`
- **Security**: Public read, Admin write.
- **Canonical IDs**: `ref-01` to `ref-10`.

#### Document Example (`reference_works/ref-01`):
```json
{
  "id": "ref-01",
  "title": "السِّيرة النبوية",
  "author": "ابن هشام عبد الملك",
  "deathYear": "ت ٢١٨هـ",
  "deathYearAH": 218,
  "sortOrder": 1,
  "updatedAt": "2026-09-18T00:00:00Z"
}
```

---

### 2.5 Collection: `wisdom_articles` & `quotes`
- **Paths**: `wisdom_articles/{articleId}` (3 docs) and `quotes/{quoteId}` (3 docs).
- **Security**: Public read, Admin write.

#### Document Example (`wisdom_articles/wisdom-01`):
```json
{
  "id": "wisdom-01",
  "numberBadge": "١",
  "title": "الثباتُ على الحق",
  "body": "ثبت الصحابةُ على دينهم وما يُرغِبهم العذابُ ولا الفتنة؛ فعَلَّمونا أن الإيمانَ يُشترى بما لا تُشترى به الدنيا، وأن الثمن الغالي لا يساوي ثمنَ الهدى.",
  "sortOrder": 1,
  "updatedAt": "2026-09-18T00:00:00Z"
}
```

---

### 2.6 Subcollection: `users/{uid}/progress/{storyId}`
- **Path**: `users/{uid}/progress/{storyId}`
- **Security**: Authenticated user read/write where `request.auth.uid == uid`.
- **Purpose**: Stores individual reading progress per story.

#### Document Example (`users/user_123/progress/abu-bakr`):
```json
{
  "storyId": "abu-bakr",
  "isStarted": true,
  "isCompleted": true,
  "scrollPercent": 1.0,
  "lastReadAt": "2026-09-18T06:15:00Z",
  "completedAt": "2026-09-18T06:15:00Z",
  "updatedAt": "2026-09-18T06:15:00Z"
}
```

---

### 2.7 Subcollection: `users/{uid}/bookmarks/{storyId}`
- **Path**: `users/{uid}/bookmarks/{storyId}`
- **Security**: Authenticated user read/write where `request.auth.uid == uid`.

```json
{
  "storyId": "omar",
  "createdAt": "2026-09-18T06:10:00Z"
}
```

---

### 2.8 Subcollection: `users/{uid}/achievements/{achievementId}`
- **Path**: `users/{uid}/achievements/{achievementId}`
- **Security**: User read/write (verified deterministically).

```json
{
  "achievementId": "rashidun_complete",
  "isUnlocked": true,
  "unlockedAt": "2026-09-18T06:20:00Z",
  "progressValue": 4,
  "targetValue": 4
}
```

---

## 3. Query Patterns & Composite Indexes

### 3.1 Mobile App Query Patterns
1. **Fetch All Published Stories Ordered**:
   - Query: `stories.where('isPublished', '==', true).orderBy('sortOrder', 'asc')`
   - Index: Composite Index on `isPublished (ASC), sortOrder (ASC)`.
2. **Filter Stories by Category**:
   - Query: `stories.where('isPublished', '==', true).where('categoryIds', 'array-contains', categoryId).orderBy('sortOrder', 'asc')`
   - Index: Composite Index on `categoryIds (ARRAY), isPublished (ASC), sortOrder (ASC)`.
3. **Sync Delta Check**:
   - Query: `stories.where('updatedAt', '>', lastLocalSyncTimestamp).limit(150)`
   - Index: Single field index on `updatedAt (ASC)`.
4. **User Progress Fetch**:
   - Query: `users/{uid}/progress.orderBy('updatedAt', 'desc').limit(150)`
   - Used only during account sign-in/restore. In daily usage, progress reads come from the local database.

---

## 4. Write Frequency, Progress Throttling & Cost Analysis

### 4.1 Throttling Policy (Preventing Write Hotspots & Runaway Costs)
> [!WARNING]
> **Anti-Pattern**: Writing reading scroll progress to Firestore on every scroll event would trigger hundreds of network writes per user session, exhausting free tiers and draining battery.

**Target Architecture Strategy**:
1. **Local Writes**: Scroll position and progress are recorded to the **local database immediately**.
2. **Firestore Sync Throttling**:
   - Network synchronization only occurs:
     - When the reader sheet is closed (`onDispose` of reader controller).
     - Debounced with a 15-second timer while continuously reading.
     - When the user explicitly reaches 90%+ and clicks "Complete Biography".
3. **Monotonic Progress Guarantee**:
   - Once a story is marked `isCompleted: true`, subsequent partial reads never revert `isCompleted` back to `false`.

### 4.2 Aggregation Counters
- Instead of maintaining global aggregate document counters (which cause lock contention in Firestore), user-level stats (e.g. "Completed: 35 / 127") are computed **locally from the user's progress records**.
- This eliminates the need for distributed counter Cloud Functions and avoids distributed write costs.

---

## 5. Deletion & Archive Strategy

1. **Soft Delete / Archive for Stories**:
   - Admin deleting a story sets `isPublished: false` and `isArchived: true`.
   - The document remains in Firestore with an archive audit trail.
   - Preserves historical progress integrity: If a user read a story that is later archived, the user's `progress/{storyId}` document does not crash with foreign-key errors.
2. **User Account Deletion (GDPR & Religious Privacy Compliance)**:
   - When a user deletes their account, a secure Cloud Function performs a recursive batch delete on `users/{uid}`, deleting all subcollections (`progress`, `bookmarks`, `achievements`) and permanently deleting the Auth user record.
