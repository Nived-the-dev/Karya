# Kārya calm redesign

The readable Flutter application at the repository root is the source of truth for this change. The versioned ZIP archives and their historical workflows are not the redesigned application.

## Design decisions

- Today puts tasks due today and overdue tasks before subjects and statistics. Habit check-ins follow; subject management has one secondary entry.
- Standard Material navigation preserves five stable destinations and exposes selected states to accessibility services.
- Neutral surfaces, a single accent, ordinary-weight task titles and fewer decorative containers reduce competing visual emphasis. Five accent personalities and light/system/true-black dark appearances remain.
- Task creation starts with one title; additional details are optional. Task search and one visible status selector replace a bank of filters. Subject and sort controls remain in the filter menu.
- Habits use compact check-in rows and explicit weekday names. Progress focuses on seven-day summaries and accessible daily history instead of simultaneous charts and metrics.
- Ideas indicate actual save status. Back flushes changes; drag/outside dismissal cannot bypass saving. Failed writes retain the editor, with retry and explicit discard available. Copy-to-task preserves the full idea in the description.
- Brain Dump suggestions can be edited before saving. Batch inserts are transactional and trigger one state refresh. Input parsing remains deterministic and offline.
- Settings groups appearance, reminders, data and help. Backup/restore uses Android's document picker; no new storage permission or automatic upload is introduced.

## Research informing the direction

These are design hypotheses applied to Kārya, not claims that the papers tested this application or established numerical layout rules.

- Rosenholtz, Li & Nakano (2007), *Measuring visual clutter*, Journal of Vision, DOI 10.1167/7.2.17: visual feature competition and visual search. https://pubmed.ncbi.nlm.nih.gov/18217832/
- Tuch et al. (2012), *The role of visual complexity and prototypicality regarding first impression of websites*, DOI 10.1016/j.ijhcs.2012.06.003: complexity and familiarity affect aesthetic impressions of website screenshots. https://edoc.unibas.ch/entities/publication/5752512e-9b52-4af9-9140-d07fed6b562e
- Hick (1952), *On the rate of gain of information*, DOI 10.1080/17470215208416600: choice reaction time depends on uncertainty. This does not establish that five navigation destinations are too many. https://www2.psychology.uiowa.edu/faculty/mordkoff/InfoProc/pdfs/Hick%201952.pdf

## Verification and release limits

Regression tests cover long-title duplication, v1 migration preservation, backup roundtrip and rollback, reminder planning, note dismissal and failed saving, and a narrow Today screen with large text. An Android integration flow exercises navigation, completion and idea persistence and captures representative light/dark screens with sample data.

CI formats and analyzes the source and builds a debug APK; it no longer applies automatic lint fixes that could change behavior before validation. The SDK is pinned to the previously verified Flutter 3.47.7. Runner disk cleanup addresses the earlier APK-packaging failure.

Emulator screenshots do not establish physical-device performance, TalkBack quality, real notification timing/reboot restoration, native document-picker compatibility or signed-release readiness. Verify those before release. Never use sample screenshots to claim a physical-device test happened.

Backup files are readable JSON records (not preferences). Restoring replaces the current database within one transaction after structural validation. Exported files remain outside app deletion. Publisher contact, hosted privacy-policy URL, upload key and store-console declarations must be supplied/confirmed by the publisher; this change does not invent them or publish the app.
