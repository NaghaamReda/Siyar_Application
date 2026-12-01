# Siyar Al-Sahaba — Content Map Specification (Phase 00)
**Date**: 2026-09-18  
**Phase**: 00 — Project Audit  
**Author**: Antigravity  
**Status**: Complete

---
## 1. Overview
This document maps the exact representation, HTML structure, and field semantics for every content entity currently present in the Siyar Al-Sahaba website.

---
## 2. Entity Specifications

### 2.1 Stories (Biographies)

Each companion biography consists of two tightly coupled representations in `index.html`:
1. **Preview Card** (`<article class="card">`) located in `#cardsGrid`.
2. **Detailed Sheet Template** (`<template id="tpl-{story_id}">`) located at the bottom of the document.

#### Card HTML Schema
```html
<article class="card reveal" data-cat="kholafa muhajir" style="--d:.02s">
  <div class="medallion">أ</div>
  <h3>أبو بكرٍ الصِّدِّيق</h3>
  <p class="laqab">أمينُ هذه الأمة</p>
  <p class="teaser">أولُ من أسلم من الرجال، ورفيقُ الغار، وأولُ أئمة الهدى.</p>
  <button class="btn btn-card" data-story="abu-bakr">افتَحِ السِّيرة <span class="btn-star" aria-hidden="true">✦</span></button>
</article>
```

#### Template HTML Schema
```html
<template id="tpl-abu-bakr">
  <div class="story-summary">
    <p>عبد الله بن عثمان بن عامر القرشي التيمي، الملقب بالصديق...</p>
  </div>
  <button class="btn btn-expand" data-expand>تصفَّحِ السِّيرةَ الكاملة والمصادر <span aria-hidden="true">↓</span></button>
  <div class="story-full" hidden>
    <h4>إسلامُه وصحبتُه</h4>
    <p>أسلم رضي الله عنه دون تردد...</p>
    <!-- Additional sections with <h4> and <p> -->
  </div>
  <section class="story-refs" hidden>
    <h4>مراجع هذه السيرة</h4>
    <ul>
      <li>«السيرة النبوية» لابن هشام — قصة الغار والهجرة.</li>
      <li>صحيح البخاري — حديث الغار وبدء الوحي.</li>
    </ul>
  </section>
</template>
```

#### Field Dictionary for Stories
| Field Name | Current HTML Source | Target Firestore Field | Data Type | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `button[data-story]` / `template#tpl-{id}` | `id` / documentId | string | Unique kebab-case slug (e.g., `abu-bakr`) |
| `name` | `article.card > h3` | `name` | string | Full name in Arabic with occasional tashkeel |
| `laqab` | `article.card > p.laqab` | `laqab` | string | Honorific title / nickname |
| `medallion` | `article.card > .medallion` | `medallion` | string | Single Arabic letter (root letter, often stripping 'ال') |
| `teaser` | `article.card > p.teaser` | `teaser` | string | One-sentence intro on card |
| `categories` | `article.card[data-cat]` | `categoryIds` | array<string> | Space-separated tokens mapped to category IDs |
| `summary` | `.story-summary > p` | `summary` | string | Initial paragraph displayed in modal |
| `fullTextHtml` | `.story-full` | `fullContent` | string / map | Sections with `<h4>` titles and `<p>` paragraphs |
| `references` | `.story-refs > ul > li` | `references` | array<string> | List of cited historical & hadith works |
| `order` | DOM index (1-127) | `sortOrder` | number | Preserves original curation sequence |

### 2.2 Categories

Defined in the filter chips section (`.filters > button.chip`):

| Filter Token | Arabic Label | Story Count | Description |
| :--- | :--- | :---: | :--- |
| `all` | الكل | 127 | Shows all companions |
| `kholafa` | الخلفاء الراشدون | 4 | The four Rightly Guided Caliphs |
| `ulama` | العلماء والحفاظ | 40 | Companions known for jurisprudence, hadith, and Quran memorization |
| `qadah` | القادة والفرسان | 43 | Military leaders, warriors, and champions |
| `muhajir` | المهاجرون الأولون | 61 | Early emigrants from Mecca to Medina |
| `ansar` | الأنصار | 42 | The supporters and natives of Medina |
| `nisaa` | النساء | 27 | Mothers of the Believers and righteous female companions |

*Note: A companion can belong to multiple categories simultaneously (e.g., Omar ibn al-Khattab is both `kholafa` and `muhajir`).*

### 2.3 Quotes and Hadiths

Located in `#quoteSlider` with rotating slides:

| # | Text | Attribution / Source |
| :-: | :--- | :--- |
| 1 | «خِيَارُكُمْ قَرْنِي، ثُمَّ الَّذِينَ يَلُونَهُمْ، ثُمَّ الَّذِينَ يَلُونَهُمْ» | متفق عليه — البخاري ومسلم |
| 2 | «لَا تَسُبُّوا أَحَدًا مِنْ أَصْحَابِي، فَإِنَّ أَحَدَكُمْ لَوْ أَنْفَقَ مِثْلَ أُحُدٍ ذَهَبًا مَا أَدْرَكَ مُدَّ أَحَدِهِمْ وَلَا نَصِيفَهُ» | رواه مسلم |
| 3 | ﴿رَضِيَ اللهُ عَنْهُمْ وَرَضُوا عَنْهُ ۚ ذَٰلِكَ لِمَنْ خَشِيَ رَبَّهُ﴾ | [البينة: ٨] |

### 2.4 Wisdom (العِبَر)

Located in `#wisdom .wisdom-grid` with three core lessons:

| # | Number Badge | Title | Lesson Content |
| :-: | :-: | :--- | :--- |
| ١ | ١ | **الثباتُ على الحق** | ثبت الصحابةُ على دينهم وما يُرغِبهم العذابُ ولا الفتنة؛ فعَلَّمونا أن الإيمانَ يُشترى بما لا تُشترى به الدنيا، وأن الثمن الغالي لا يساوي ثمنَ الهدى. |
| ٢ | ٢ | **العدلُ والرحمة** | حكموا بالعدل في أنفسهم قبل غيرهم، ورحموا الضعيفَ والمستضعف؛ فكانت دولتهم قوةً للحق ورحمةً للعالمين لا استبدادًا ولا طغيانًا. |
| ٣ | ٣ | **طلبُ العلم والعمل** | تعلموا العلم ثم عملوا به وعلموه الناس؛ فكانت سيرتهم قرآنًا يمشي على الأرض، وحفظوا الدين حفظًا بلغنا به إلى اليوم. |

### 2.5 Historical Timeline (مسيرةُ الزمن)

Located in `#timeline ol.tl` with 14 chronological milestones:

| # | Datetime / Badge | Milestone Title | Historical Summary |
| :-: | :--- | :--- | :--- |
| 1 | `0610` (٦١٠م) | **نزولُ الوحي** | نزل جبريل عليه السلام بالنبيِّ ﷺ في غار حراء بقولِه تعالى: ﴿اقْرَأْ بِاسْمِ رَبِّكَ الَّذِي خَلَقَ﴾، فصدَّقته خديجةُ وكانت أول من أسلم من الناس أجمعين، وذهبت به إلى ورقة بن نوفل الذي بشَّره بالنبوة. |
| 2 | `0613` (٦١٣م) | **الجهرُ بالدعوة** | نزل قولُه تعالى: ﴿فَاصْدَعْ بِمَا تُؤْمَرُ﴾ [الحجر: ٩٤]، فقام على جبل الصفا ينادي قريشًا إلى التوحيد، وبدأ المشركون يعذِّبون المستضعفين من آل ياسر وبلال وغيرهم. |
| 3 | `0615` (٦١٥م) | **الهجرةُ إلى الحبشة** | هرب المسلمون الأولون إلى بلاد النجاشي «ملكٍ لا يُظلم عنده أحد» هربًا بدينهم، وكان جعفرُ بن أبي طالب خطيبَهم الذي قرأ على الملك من سورة مريم فبكى مجلسُه. |
| 4 | `0617` (٦١٧–٦١٩م) | **حصارُ الشِّعب وعامُ الحزن** | حاصر قريشٌ المسلمين وبني هاشم في الشِّعب نحو ثلاث سنين حتى أكلوها ورقَ الشجر، ثم توفي أبو طالب وخديجة في عام واحد، فسماه النبيُّ ﷺ «عامَ الحزن». |
| 5 | `0620` (٦٢٠م) | **الإسراءُ والمعراج** | أسرى بالنبيِّ ﷺ من المسجد الحرام إلى المسجد الأقصى، وعُرج به إلى السماوات الدنيا، وفُرِضت فيه الصلوات الخمس، وهي هديةُ هذه الأمة وكرامتُها. |
| 6 | `0621` (٦٢١–٦٢٢م) | **مبايعُ العقبة** | بايعه اثنا عشر رجلًا من أهل المدينة في العقبة الأولى، ثم ثلاثة وسبعون رجلًا وامرأتين في الثانية، فأرسل معهم مصعبَ بن عمير معلمًا للقرآن، فامتلأت المدينة إيمانًا قبل قدوم النبيِّ ﷺ. |
| 7 | `0622` (٦٢٢م · ١هـ) | **الهجرةُ النبوية** | هاجر النبيُّ ﷺ مع أبي بكرٍ مخلِّفًا عليًّا في فراشه، ونزل الغارَ فنزل قولُ الله فيه: ﴿لَا تَحْزَنْ إِنَّ اللَّهَ مَعَنَا﴾ [التوبة: ٤٠]، وبُني مسجدُ قباء ثم المسجدُ النبوي، وآخى النبيُّ ﷺ بين المهاجرين والأنصار. |
| 8 | `0624` (٦٢٤م · ٢هـ) | **بدرُ الكبرى** | «يوم الفرقان» الذي فرَّق الله فيه بين الحق والباطل؛ ثلاثمائة وثلاثة عشر مقاتلًا ضد ألفٍ من مشركي قريش، فكانوا هم السابقين المقربين الذين قال الله فيهم: ﴿وَالسَّابِقُونَ السَّابِقُونَ ۝ أُولَٰئِكَ الْمُقَرَّبُونَ﴾. |
| 9 | `0625` (٦٢٥م · ٣هـ) | **غزوةُ أُحد** | انكسرت الجيوش بعد بداية النصر، فاستُشهد سبعون من الصحابة بينهم حمزةُ بن عبد المطلب ومصعبُ بن عمير، وحمى طلحةٌ وأبو عبيدة النبيَّ ﷺ بأجسادهما حتى انكسرت يداه وذهب لُبانُه. |
| 10 | `0627` (٦٢٧م · ٥هـ) | **غزوةُ الخندق** | اجتمعت قريشٌ واليهود والأعراب على المدينة، فحُفر الخندق بمشورة سلمان الفارسي، وحفر النبيُّ ﷺ مع الصحابة، ثم أرسل الله عليهم ريحًا وبردًا أذهبت الأحزاب غافلين. |
| 11 | `0628` (٦٢٨م · ٦هـ) | **صلحُ الحديبية** | حال قريشٌ بين المسلمين والعمرة، فلما شقَّ الأمرُ على الصحابة نصحتهم أمُّ سلمة بأن يخرج النبيُّ ﷺ ويذبح هديه، وسماه اللهُ في كتابه «فَتْحًا مُبِينًا». |
| 12 | `0630` (٦٣٠م · ٨هـ) | **فتحُ مكة** | دخل النبيُّ ﷺ مكة بعشرة آلاف، ودخل متواضعًا مطأطئ الرأس شكرًا لله، وعفا عن أهلها القومَ بعد طُغيانهم، وأذَّن بلالٌ فوق سطح الكعبة بعد ما كان مذبوحًا تحت الأوطان. |
| 13 | `0632` (٦٣٢م · ١١هـ) | **رحيلُ النبيِّ ﷺ وبدايةُ عصر الصحابة** | حجَّ النبيُّ ﷺ حجةَ الوداع ثم انتقل إلى الرفيق الأعلى؛ فاجتمع الصحابةُ في سقيفة بني ساعدة وبايعوا أبا بكرٍ الصديق، فقهَر المرتدين، وجُمع القرآن بعد يوم اليمامة في مصحفٍ واحد. |
| 14 | `0661` (٦٣٤–٦٦١م · ١٣–٤٠هـ) | **عصرُ الخلفاء الراشدين** | في عهد عمر فُتحت المدائن الكبرى بعد اليرموك والقادسية، وأنشئ الديوانُ وضع التقويمُ الهجري سنة ١٧هـ، وفي عهد عثمان جُمع الأمةُ على مصحفٍ واحد، ثم ختم العهدُ بعلي، ثلاثين عامًا من العدل والوفاء. |

### 2.6 Authoritative Reference Works (المراجع والمصادر)

Located in `#references .refs-grid` documenting the 10 core biographical and hadith sources:

| # | Book Title | Author & Death Year |
| :-: | :--- | :--- |

---
## 3. Full Inventory of the 127 Biographies

The table below details all 127 biographies, their unique identifier, names, categories, and verified content metrics:

| # | Story ID | Companion Name | Honorific (Laqab) | Categories | Summary (chars) | Full Text (chars) | Refs Count |
| :-: | :--- | :--- | :--- | :--- | :-: | :-: | :-: |
| 1 | `abu-bakr` | أبو بكرٍ الصِّدِّيق | أمينُ هذه الأمة | kholafa, muhajir | 552 | 1906 | 4 |
| 2 | `omar` | عمر بن الخطاب | الفاروق | kholafa, muhajir | 474 | 1668 | 4 |
| 3 | `othman` | عثمان بن عفان | ذو النُّورين | kholafa, muhajir | 471 | 1330 | 4 |
| 4 | `ali` | علي بن أبي طالب | أسدُ الله | kholafa, muhajir | 460 | 1387 | 4 |
| 5 | `bilal` | بلال بن رباح | مؤذنُ الرسول ﷺ | muhajir | 369 | 1188 | 4 |
| 6 | `khaled` | خالد بن الوليد | سيفُ الله المسلول | qadah | 399 | 1417 | 4 |
| 7 | `saad` | سعد بن أبي وقاص | من العشرة المبشَّرين | qadah, muhajir | 369 | 1155 | 4 |
| 8 | `aisha` | عائشة بنت أبي بكر | أمُّ المؤمنين | nisaa, ulama | 366 | 1017 | 4 |
| 9 | `khadija` | خديجة بنت خويلد | الطاهرة | nisaa, muhajir | 571 | 1234 | 4 |
| 10 | `abu-obayda` | أبو عبيدة عامر بن الجراح | أمينُ هذه الأمة | muhajir, qadah | 377 | 1135 | 4 |
| 11 | `talha` | طلحة بن عبيد الله | من العشرة المبشَّرين | muhajir | 294 | 920 | 4 |
| 12 | `zubair` | الزبير بن العوام | حواريُّ رسول الله ﷺ | qadah, muhajir | 374 | 992 | 4 |
| 13 | `abdulrahman` | عبد الرحمن بن عوف | الهادي المليح | muhajir | 449 | 1030 | 4 |
| 14 | `jafar` | جعفر بن أبي طالب | أبو المساكين | muhajir | 443 | 1194 | 4 |
| 15 | `musab` | مصعب بن عمير | سفيرُ رسول الله ﷺ | muhajir, ulama | 586 | 1305 | 4 |
| 16 | `ammar` | عمار بن ياسر | من السابقين الأولين | muhajir | 534 | 1010 | 4 |
| 17 | `zaid` | زيد بن حارثة | الحبيب المسمَّى في القرآن | qadah | 484 | 1132 | 4 |
| 18 | `sumayya` | سمية أمُّ عمار | أولُ شهيدةٍ في الإسلام | nisaa, muhajir | 408 | 850 | 4 |
| 19 | `umm-salama` | أمُّ سلمة هند بنت أبي أمية | أمُّ المؤمنين | nisaa, muhajir, ulama | 473 | 1070 | 4 |
| 20 | `nusayba` | نصيبة بنت كعب أمُّ عمارة | بطلةُ أُحد | nisaa, ansar, qadah | 403 | 898 | 4 |
| 21 | `hamza` | حمزة بن عبد المطلب | أسدُ الله ورسوله | qadah, muhajir | 434 | 1139 | 3 |
| 22 | `abbas` | العباس بن عبد المطلب | عمُّ رسول الله ﷺ | ulama, muhajir | 396 | 881 | 3 |
| 23 | `ibn-abbas` | عبد الله بن عباس | ترجمانُ القرآن | ulama | 456 | 1019 | 3 |
| 24 | `ibn-omar` | عبد الله بن عمر | العابدُ النسك | ulama, muhajir | 412 | 907 | 3 |
| 25 | `ibn-amr` | عبد الله بن عمرو بن العاص | صاحبُ الصحيفة الصادقة | ulama, muhajir | 410 | 802 | 3 |
| 26 | `ibn-masud` | عبد الله بن مسعود | حِبرُ هذه الأمة | ulama, muhajir | 475 | 1171 | 3 |
| 27 | `ibn-salam` | عبد الله بن سلام | سيدُ الأحبار | ulama | 365 | 896 | 3 |
| 28 | `abu-dhar` | أبو ذر الغفاري | المتوحد الزاهد | muhajir | 369 | 807 | 3 |
| 29 | `abu-hurayra` | أبو هريرة | أكثر الصحابة روايةً | ulama, muhajir | 368 | 878 | 3 |
| 30 | `anas` | أنس بن مالك | خادمُ النبي ﷺ | ulama, ansar | 377 | 939 | 3 |
| 31 | `muadh` | معاذ بن جبل | فقيهُ الأمة | ulama, ansar, qadah | 449 | 1095 | 3 |
| 32 | `ubayy` | أُبي بن كعب | سيدُ القراء | ulama, ansar | 354 | 780 | 3 |
| 33 | `zaid-thabit` | زيد بن ثابت | كاتبُ الوحي | ulama, ansar | 380 | 876 | 3 |
| 34 | `salman` | سلمان الفارسي | من أهل البيت | ulama, ansar | 408 | 1020 | 3 |
| 35 | `suhayb` | صهيب الرومي | صاحبُ «سبق صهيب» | muhajir | 272 | 866 | 3 |
| 36 | `amr` | عمرو بن العاص | فاتحُ مصر | qadah, muhajir | 330 | 860 | 3 |
| 37 | `usama` | أسامة بن زيد | حبيبُ النبي وابنُ حبيبه | qadah, muhajir | 364 | 963 | 3 |
| 38 | `saad-muadh` | سعد بن معاذ | سيدُ الأوس | ansar, qadah | 444 | 835 | 3 |
| 39 | `asid` | أسيد بن حضير | صاحبُ النور | ansar, ulama | 386 | 776 | 3 |
| 40 | `saad-rabeea` | سعد بن الربيع | من كبار الأنصار | ansar | 360 | 850 | 3 |
| 41 | `bura'a` | البراء بن مالك | جابرُ الكنى | ansar, qadah | 382 | 819 | 3 |
| 42 | `khabbab` | خباب بن الأرت | حدادُ المستضعفين | muhajir | 408 | 938 | 3 |
| 43 | `yasir` | ياسر بن عامر | أولُ شهيد المهاجرين | muhajir | 375 | 838 | 3 |
| 44 | `uthman-mazun` | عثمان بن مظعون | أولُ مدفونٍ بالبقيع | muhajir, ulama | 322 | 824 | 3 |
| 45 | `hanzala` | حنظلة بن أبي عامر | غسيلُ الملائكة | ansar | 403 | 799 | 3 |
| 46 | `ibn-rawaha` | عبد الله بن رواحة | الشاعرُ الشهيد | ansar, qadah, ulama | 463 | 883 | 3 |
| 47 | `jabir` | جابر بن عبد الله | صاحبُ التسعَ عشرة غزوة | ansar, ulama | 405 | 888 | 3 |
| 48 | `said-zayd` | سعيد بن زيد | العاشرُ من العشرة | muhajir, qadah | 305 | 837 | 3 |
| 49 | `abu-darda` | أبو الدرداء | حكيمُ الأمة | ansar, ulama | 277 | 677 | 3 |
| 50 | `abu-musa` | أبو موسى الأشعري | صاحبُ الصوت الحسن | ulama, qadah | 366 | 764 | 3 |
| 51 | `adi` | عدي بن حاتم | سيدُ طيء | qadah | 240 | 642 | 3 |
| 52 | `tamim` | تميم الداري | أولُ القصاصين | ulama | 318 | 786 | 3 |
| 53 | `khalid-said` | خالد بن سعيد | من السابقين الأولين | muhajir | 336 | 719 | 3 |
| 54 | `abu-qatada` | أبو قتادة الأنصاري | فارسُ الأنصار | ansar, qadah | 255 | 644 | 3 |
| 55 | `ubada` | عبادة بن الصامت | كاتبُ العقبة | ansar, ulama, qadah | 268 | 709 | 3 |
| 56 | `muhammad-muslama` | محمد بن مسلمة | قائدُ الأنصار | ansar, qadah | 341 | 772 | 3 |
| 57 | `fatima` | فاطمة الزهراء بنت محمد ﷺ | سيدةُ نساء أهل الجنة | nisaa, muhajir | 367 | 955 | 3 |
| 58 | `hafsa` | حفصة بنت عمر | صاحبةُ المصحف | nisaa, ulama, muhajir | 296 | 780 | 3 |
| 59 | `zaynab-jahsh` | زينب بنت جحش | ذاتُ الحجاب | nisaa | 422 | 871 | 3 |
| 60 | `asma-abubakr` | أسماء بنت أبي بكر | ذاتُ النطاقين | nisaa, muhajir | 436 | 944 | 3 |
| 61 | `asma-umays` | أسماء بنت عميس | ذاتُ الهجرتين | nisaa, muhajir | 319 | 697 | 3 |
| 62 | `umm-ayman` | أم أيمن بركة | أمُّ النبي بعد أمه | nisaa, muhajir | 341 | 788 | 3 |
| 63 | `umm-sulaym` | أم سليم نفيسة | سيدةُ نساء الأنصار | nisaa, ansar | 321 | 758 | 3 |
| 64 | `shifa` | الشفاء بنت عبد الله | أولُ معلمة في الإسلام | nisaa, ulama | 360 | 780 | 3 |
| 65 | `safiyya` | صفية بنت عبد المطلب | عمةُ رسول الله ﷺ | nisaa | 352 | 797 | 3 |
| 66 | `umm-haram` | أم حرام بنت ملحان | أولُ غازيةٍ في البحر | nisaa, ansar | 342 | 861 | 3 |
| 67 | `khwla` | خولة بنت الأزور | نسابةُ العرب | nisaa, ansar | 360 | 839 | 3 |
| 68 | `lubaba` | لبابة الكبرى بنت الحارث | أمُّ عبد الله بن عباس | nisaa, muhajir | 359 | 779 | 3 |
| 69 | `abu-sufyan` | أبو سفيان بن الحرب | سيدُ قريش بعد الإسلام | muhajir | 285 | 755 | 3 |
| 70 | `muawiya` | معاوية بن أبي سفيان | كاتبُ الوحي | muhajir, ulama | 272 | 636 | 3 |
| 71 | `yazid-abi-sufyan` | يزيد بن أبي سفيان | أخو معاوية الأعلم | muhajir, qadah | 252 | 507 | 2 |
| 72 | `suhayl-amr` | سهيل بن عمرو | خطيبُ قريش | muhajir | 246 | 577 | 2 |
| 73 | `hakim-hizam` | حكيم بن حزام | المولودُ في الكعبة | muhajir | 309 | 545 | 2 |
| 74 | `uthman-talha` | عثمان بن طلحة | حاملُ مفاتيح الكعبة | muhajir, qadah | 222 | 573 | 2 |
| 75 | `ikrima` | عكرمة بن أبي جهل | ابنُ عدوِّ الله صار شهيدَه | muhajir, qadah | 254 | 697 | 2 |
| 76 | `hatib` | حاطب بن أبي بلتعة | صاحبُ الرسالة المعتذرة | muhajir | 266 | 743 | 2 |
| 77 | `khuzayma` | خزيمة بن ثابت | ذو الشهادتين | muhajir, qadah | 260 | 566 | 2 |
| 78 | `ayyash` | عيااش بن أبي ربيعة | الأسيرُ الصابر | muhajir | 239 | 433 | 2 |
| 79 | `saad-khudri` | أبو سعيد الخدري | فتى الصحابة العالم | ansar, ulama | 232 | 462 | 2 |
| 80 | `abdullah-zayd` | عبد الله بن زيد | صاحبُ رؤيا الأذان | ansar | 253 | 412 | 2 |
| 81 | `hudhayfa` | حذيفة بن اليمان | صاحبُ سرِّ رسول الله ﷺ | ansar, ulama | 222 | 487 | 2 |
| 82 | `hassan` | حسان بن ثابت | شاعرُ رسول الله ﷺ | ansar, ulama | 348 | 640 | 2 |
| 83 | `kaab-malik` | كعب بن مالك | صاحبُ التوبة المشهورة | ansar | 268 | 605 | 2 |
| 84 | `thabit-qays` | ثابت بن قيس بن شماس | خطيبُ الأنصار | ansar, qadah | 250 | 438 | 2 |
| 85 | `bashir-saad` | بشير بن سعد | نقيبُ العقبة الثانية | ansar, qadah | 203 | 395 | 2 |
| 86 | `saad-ubada` | سعد بن عبادة | سيدُ الخزرج | ansar, qadah | 211 | 439 | 2 |
| 87 | `abu-talha` | أبو طلحة أنس بن مالك | فارسُ الأنصار المجاهد | ansar, qadah | 224 | 457 | 2 |
| 88 | `salama-aku` | سلمة بن الأكوع | عدّاءُ الصحابة | ansar, qadah | 217 | 443 | 2 |
| 89 | `zayd-khattab` | زيد بن الخطاب | أخو عمر الشهيد | muhajir, qadah | 211 | 472 | 2 |
| 90 | `asim-thabit` | عاصم بن ثابت | شهيدُ بئر معونة | ansar, qadah | 196 | 415 | 2 |
| 91 | `amr-jumuh` | عمرو بن الجموع | شيخُ الأنصار الشهيد | ansar, qadah | 262 | 461 | 2 |
| 92 | `rafi-khadij` | رافع بن خديج | فقيهُ الأنصار | ansar, ulama | 237 | 326 | 2 |
| 93 | `jarir` | جرير بن عبد الله البجلي | سيدُ بجيل | qadah, muhajir | 362 | 580 | 2 |
| 94 | `rabia-aamir` | ربعى بن عامر | سفيرُ الرسالة إلى فارس | qadah | 301 | 526 | 2 |
| 95 | `burayda` | بريدة بن الحصيب | سيدُ أسلام | qadah | 197 | 354 | 2 |
| 96 | `zayd-arqam` | زيد بن أرقام | صحابيُّ جليل كثيرُ الرواية | ansar, ulama | 194 | 326 | 2 |
| 97 | `uqba-aamir` | عقبة بن عامر | رمايةُ الصحابة | qadah | 201 | 341 | 2 |
| 98 | `shurahbil` | شرحبيل بن حسنة | قائدٌ في الفتوحات | qadah | 240 | 300 | 2 |
| 99 | `utbah-ghazwan` | عتبة بن غزوان | أولُ ولاة البصرة | muhajir, qadah | 211 | 450 | 2 |
| 100 | `mughira` | المغيرة بن شعبة | الحاضرُ الذكي | qadah | 221 | 309 | 2 |
| 101 | `numan-muqarrin` | النعمان بن مقرن المزني | قائدُ الفتوح | qadah | 218 | 343 | 2 |
| 102 | `iyad-ghannam` | عياض بن غنم | قائدُ العراق والشام | qadah | 184 | 308 | 2 |
| 103 | `abdulrahman-abubakr` | عبد الرحمن بن أبي بكر | ابنُ الصديق المجاهد | muhajir | 204 | 326 | 2 |
| 104 | `qays-saad` | قيس بن سعد بن عبادة | دبلوماسيُّ الصحابة | ansar | 204 | 306 | 2 |
| 105 | `abdullah-abuawfa` | عبد الله بن أبي أوفى | آخرُ موالي النبيِّ ﷺ بالكوفة | muhajir, ulama | 207 | 364 | 2 |
| 106 | `uthman-abialas` | عثمان بن أبي العاص | غلامُ الطائف الأمين | ulama, qadah | 208 | 323 | 2 |
| 107 | `muqil-yasar` | معقل بن يسار الأنصاري | من الصحابة المخلصين | ansar, ulama | 199 | 262 | 2 |
| 108 | `aban-said` | أبان بن سعيد | أخو أم سلمة المؤمن | muhajir | 206 | 287 | 2 |
| 109 | `dihya` | دحية الكلبي | رسولُ الرسائل | muhajir, ulama | 207 | 439 | 2 |
| 110 | `salim-mawla` | سالم مولى أبي حذيفة | أحدُ الأربعة بالقرآن | muhajir, ulama | 215 | 483 | 2 |
| 111 | `amr-hamiq` | عمرو بن حمق الضهلي | قارئٌ مجاهد | ulama, qadah | 233 | 367 | 2 |
| 112 | `hujr-adi` | حجر بن عدي | العابدُ المجاهد | qadah | 224 | 290 | 2 |
| 113 | `uthman-hunayf` | عثمان بن حنيف | عالمُ الأنصار الفقيه | ansar, ulama | 208 | 521 | 2 |
| 114 | `amr-umiyya` | عمرو بن أمية الضمري | رسولُ النبيِّ ﷺ | muhajir | 182 | 279 | 2 |
| 115 | `naim-masud` | نعيم بن مسعود | أولُ الأنصار إسلاماً | ansar | 203 | 312 | 2 |
| 116 | `abu-masud` | أبو مسعود الأنصاري | من البدريين الأوائل | ansar, ulama | 196 | 355 | 2 |
| 117 | `kaab-ujra` | كعب بن عجره | من كثيري الرواية | ansar, ulama | 210 | 250 | 2 |
| 118 | `sawda` | سودة بنت زمعة | أولُ زوجات النبيِّ ﷺ بعد خديجة | nisaa, muhajir | 358 | 530 | 2 |
| 119 | `maymuna` | ميمونة بنت الحارث | آخرُ أمهات المؤمنين زواجاً | nisaa, muhajir | 307 | 395 | 2 |
| 120 | `juwayriya` | جويرية بنت الحارث | صاحبةُ دعاء الصباح | nisaa | 250 | 637 | 2 |
| 121 | `umm-habiba` | أم حبيبة رملة بنت أبي سفيان | ابنةُ أبي سفيان المؤمنة | nisaa, muhajir | 232 | 544 | 2 |
| 122 | `safiyya-bint-huyayy` | صفية بنت حيي بن أخطب | أمُّ المؤمنين من يهود خيبر | nisaa | 237 | 517 | 2 |
| 123 | `zaynab-khuzayma` | زينب بنت خزيمة | أمُّ المساكين | nisaa, muhajir | 232 | 365 | 2 |
| 124 | `khawla-thalaba` | خولة بنت ثعلبة | صاحبةُ المناجاة | nisaa, ansar | 246 | 524 | 2 |
| 125 | `umm-attiya` | أم عطية الأنصارية | نسائيةُ الجهاد والبيعة | nisaa, ansar | 226 | 330 | 2 |
| 126 | `umm-hani` | أم هانئ بنت أبي طالب | عمةُ رسول الله ﷺ | nisaa | 208 | 422 | 2 |
| 127 | `umm-khalid` | أم خالد بنت خالد بن سعيد | بنتُ المهاجرين الأولى | nisaa, muhajir | 247 | 481 | 2 |
