# Upgrade and troubleshooting

UPGRADING ELVUI_GRM

Exit the game and back up SavedVariables before replacing the complete addon folder. Preserve GRM335DB and GRM335CharDB; schema 1, protocol 2, Guild Setup V6 and editable version-2 JSON stay unchanged. Local rule/date/exception tables are added without resetting existing data. Upgrade every Officer Note writer for DKP protection; older clients do not implement the new guards.

Do not run two copies of the addon under different folders. Replace the complete ElvUI_GRM folder. Every protected-data peer should run a compatible protocol-2 release; protocol 2 intentionally does not fall back to protocol 1.

Any native Guild/Officer Note editor can manage Guild Setup. Authorization remains simple: Editors always have protected access and one inclusive threshold extends protected read access to Readers. The shared Main-rank -> Alt-rank matrix remains in the same editor-owned policy. Older policies are migrated to V6 by an Editor. V6 adds the shared inactivity threshold while retaining the Main-rank -> Alt-rank mapping. Existing V5 mappings and protected-reader threshold are preserved where rank names can be identified safely; removed or ambiguous entries become Not eligible instead of being guessed.

PROBLEMS
No peers: verify same guild, the same compatible release on both clients, complete roster and enabled synchronization. Public guild-chat delivery is also subject to server/native guild-chat behavior.

No private data: check the actual logged-in character rank, policy/rank-list status and the relevant read rule. Main/alt links do not count as permission.

Missing main or score: check readable note evidence or incoming GRM sync. For a score, verify the InspectData snapshot and GearLensScore, then inspect a reachable character to refresh it.

Request not approved: check owner, verification, baseline, class-valid profile, addon edit capability and native note rights. Read the request result; failed native writes are not blindly repeated.

Reload during application: the request becomes review-needed. Inspect the addon relation and actual Blizzard note before resubmitting.

Version-1 raw snapshot JSON import is intentionally disabled because it bypassed scoped validation. Version-2 editable JSON and the original SavedVariables upgrade path remain supported. Viewers export only readable fields; protected fields are omitted, not exported as destructive empty patches.

This package has automated mock tests, not an in-game Warmane certification. Test with a GM/officer, Raider viewer and ordinary member before guild-wide rollout.
