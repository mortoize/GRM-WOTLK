# Rules and verified dates

REVIEWED GUILD RULES

Open Rules or /grm rules. Create a named Promote, Demote or Remove rule, edit its conditions, enable it deliberately and Save. New rules and the three optional examples start disabled. Examples use the guild's two lowest ranks: recruit promotion after 14 days at rank, inactivity demotion after 30 days and removal after 90 days. Review actual rank names first.

Conditions combine with AND: source/target rank, level range, Main/Alt scope, minimum days at rank/in guild/offline, visible literal case-insensitive or empty-note filters, and explicit character exceptions. Person-wide inactivity is selected by default; every current linked character must be inactive. Unknown dates/last-online values cannot satisfy time filters.

Preview performs no native action. It shows matched actions and rule names, missing-data/permission skips and conflicting rules. Contradictory matches exclude that character; identical actions merge reasons. Review the saved definitions and current preview, then Execute. Removal requires a separate confirmation displaying the names. Each native action revalidates context, permissions and conditions. A changed preview must be rebuilt. Stop cancels pending actions. Rules never run unattended on login, roster events or a timer.

Existing members have unknown historical join/current-rank dates at the first scan. firstSeenAt is not a real join date. Current-session observed joins/rank changes receive observation dates; downtime rank changes invalidate the old rank date. Rank renaming alone does not mean promotion. Enter independently verified dates as YYYY-MM-DD in the date fields; blank means unknown. Dates cannot be in the future or place current rank before join.

Definitions, filters, exceptions and membership dates are saved locally for this guild/client, not synchronized or published in guild snapshots. Use one officer executor. This is a native WotLK adaptation of original GRM macro-rule workflows; it does not import arbitrary Lua macros or the modern macro engine.
