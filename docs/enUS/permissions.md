# Permissions

SIMPLE ACCESS MODEL

READER
Every current native guild member is a reader. Readers receive public addon data and cannot modify shared data.

EDITOR
The logged-in character is an Editor when the client says it can edit Guild Note or Officer Note (CanEditPublicNote / CanEditOfficerNote). There is no separate per-feature editor matrix to configure. Rank-flag discovery is only retained for validating remote peers. Editors can manage roster/main-alt, tags, profiles, Guild Note related actions and approve whisper requests.

PROTECTED ACCESS
There is one configurable inclusive reader rank threshold for Raid Notes, Private Notes and Warnings. Being at or above that threshold grants protected read access to Readers. Editors always have protected read/write access regardless of the threshold.

Any native Guild/Officer Note editor can change the protected threshold, the inactivity threshold and the Main-rank -> Alt-rank mapping. The inactivity threshold is shared guild setup, defaults to 3 months and accepts 1-24 30-day months. Main/alt relationships never grant permissions.

MAIN -> ALT RANK MATRIX
Each native guild rank is either Not eligible as Main, or maps to a target Alt rank. Example: Officer -> Officer Alt, Raider -> Alt. The mapping is the Main-eligibility rule and the desired native rank for linked alts.

Automatic rank enforcement is a local executor setting. It moves one native rank step at a time and waits for that exact native rank before advancing. Missing acknowledgment, unexpected ranks, guild/rank-list changes or permission loss stop execution without repeating the native command. Main ranks themselves are never auto-changed.

Choose target rank... in a character menu opens a dropdown for explicit multi-step changes, independently of the automatic Alt toggle. Stop cancels remaining steps. Self, Guild Master transfer and targets beyond native authority are excluded. A successful explicit Alt target differing from its mapping creates a local exception. Resume automatic Alt mapping clears it; changes to the Main/mapping/rank structure expire it. Use one automatic executor: exceptions are not synchronized.

Native writes require the local guild-write switch and the actual Blizzard permission at execution time.
