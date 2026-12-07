# Getting started

GUILD ROSTER MANAGER - WOTLK
ElvUI release / protocol 2 - Mortoize@Icecrown

Open /grm, the minimap button, or the GRM button in the Blizzard guild window. Use English or Magyar in the embedded ElvUI help page to switch language. Reload to refresh existing interface labels. The roster is person-based: a main and all linked alts form one group. A viewer can browse, search, filter and export the information their character is permitted to read.

/grm guilds or the Guilds / Purge button opens saved public guild snapshots. Archives are read-only and never switch live permissions or sync. Purge removes selected local data while preserving Guild Setup and note backups; it pauses sync and native automation. Resume sync explicitly and re-enable automation in ElvUI settings. Current native roster data can be rebuilt locally after purge.

Character views: the six sections are Overview, Character, Storage, Professions, Quests and Collections. Overview always shows all own characters. The general character sheet contains currency, compact reputations and lockouts. Equipment shows anatomical slots and saved stats; select one equipped item and 5 / 10 / 25 players before finding upgrades. Merfin supplies exact loot sources and GearLens evaluates the selected slot. Search stays on its current panel. Recipes load details on selection; mount/companion galleries contain learned entries only. See Own characters for the complete current workflow.

Own characters: /grm personal shows your known characters and their locally observed GS/GLS independently of guild membership. Scores are saved per character and talent group; their original profile, partial/model markers, snapshot and observation time remain available after guild changes or logout. Unknown scores require logging into that character once and allowing GearLens to finish. Personal browsing sends no inspect request or guild update.

The setup pages are Guild Setup (ElvUI settings), Requests and Help. /grm help and /grmhelp open this searchable ElvUI documentation page. /grm requests opens the approval inbox, and /grm setup opens Guild Setup (/grm permissions remains an alias). /grm backups opens native-note rollback history. /grm commands prints the command summary.

The addon runs only on the original WoW 3.3.5a client, build 12340, interface 30300. It is not a Retail or Wrath Classic addon. ElvUI, InspectData and GearLens must be enabled. PlayerAlias is an optional consumer.

FIRST GUILD SETUP
Any native Guild Note / Officer Note editor can open Guild Setup after the roster has loaded. Set the protected-reader threshold, the inactivity threshold and review the Main-rank -> Alt-rank mapping. These values are synchronized as guild policy.

Native guild changes are disabled by default. An authorized editor can enable them under /ec -> Mortoize’s GuildRosterManager -> Note management. Automatic native rank enforcement is enabled per local character/client. Turn it on on one officer character that has promote/demote rights; this avoids two online officers racing the same multi-step rank change.
