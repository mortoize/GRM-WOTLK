# Roster and main / alt

ROSTER AND PERSON GROUPS

Expand a main to see linked alts. Selecting any character on the left shows the whole visible group on the right and keeps that character selected. Guild, External and Former are distinct statuses. External means a verified real player outside this guild; adding one never changes native guild membership.

Membership, presence and person-activity filters are independent. The Activity filter can show Active, Inactive or Unknown person groups. A person is Inactive only when every current guild character linked to that person has been offline for at least the Guild Setup threshold (default 3 months, calculated as 30-day months). If any linked guild character was seen more recently, the person is Active; incomplete last-online data is Unknown rather than guessed inactive. Party-only and Raid-only reveal the entire matching person group, including its alts, even when that group was locally collapsed. This preserves the swap roster.

ManageMainAlt permission is required to link/unlink characters, change a main, or add/remove verified External records. Retiring/merging a person record also requires protected read access and edit permission for any metadata that must move, so an editor cannot silently discard unseen notes. Raid Notes are preserved during person merges. A main with linked alts cannot casually be detached through a self-service whisper; use the roster editor to reorganize that group.

A main/alt relationship is NOT permission inheritance. Native guild rank still controls permissions. The addon can optionally reconcile an alt's native rank from the shared Main-rank -> Alt-rank matrix.

Automatic safe note-based link detection is retained. Manual main assignments honor rank eligibility. The opt-in Officer Note publisher may record an unambiguous existing relationship even without an Alt-rank mapping. Publishing that relationship does not change native ranks. Existing groups are not silently dismantled if a later rank-policy change makes their current Main ineligible; fix those groups explicitly.

An explicit editor link/unlink overrides the exact currently detected note relationship: the same unchanged Officer/Guild Note evidence cannot silently restore it. If the note evidence changes, the new relationship may be evaluated again; Apply detected explicitly accepts the current suggestion. The rejection marker is synchronized so other editor clients honor the same correction.
