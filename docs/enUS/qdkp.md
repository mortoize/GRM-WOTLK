# DKP and native notes

QDKP2 / GUILDDKP SAFETY

For a linked alt, the canonical native Officer Note relationship is the bare main name. Automatic reconciliation and whisper-request relationship handling remain conservative: recognized QDKP2 payloads are preserved, and unsafe/ambiguous notes are refused rather than truncated.

GuildDKP 1.7.78 owns the entire N:<net> B:<gross> Officer Note, optionally G for a bank. Net/gross values and linked owner balances are interpreted locally when native Officer Note visibility allows them. GRM never appends text, changes balances or bank markers, converts a balance into an Alt link, or restores an older balance. Protection works without GuildDKP loaded. Bank ownership is not automatically person ownership; manage DKP ownership/balance changes in GuildDKP.

Explicit saves, Force bulk writes and rollback cannot bypass DKP protection. A safe QDKP2 main-name prefix can be changed only while keeping every payload byte. Prefixless/ambiguous payloads are refused and nothing is truncated to fit 31 bytes. Non-DKP free-form notes can still be replaced by an explicit Editor action after a snapshot. DKP numbers are never parsed as GearScore.

The bulk writer, normal profile writer and request writer all re-check permissions before native writes. The bulk writer also compares the current native note with the prepared value and skips stale entries instead of overwriting a concurrent DKP change.

For main/alt requests that need a native Officer Note change, the writer confirms the note first, then applies the addon relationship. A profile approval can update its manual fallback before the native Guild Note is confirmed. These stores are not a single server transaction; a failed or interrupted write is reported for review. Verify both the addon state and actual note before retrying.

The addon also keeps local native-note rollback snapshots. Before a GRM-initiated native Guild/Officer Note write, a safety snapshot is created (bulk apply creates one full pre-apply snapshot). Open ElvUI settings -> Note management -> Backups to compare a snapshot with current notes and restore Guild Notes, Officer Notes, or both. Restore creates another pre-restore snapshot and skips changed or DKP-protected notes. Raw Officer Note/DKP backup text is never synchronized. Backups cannot undo rank changes or guild removals.
