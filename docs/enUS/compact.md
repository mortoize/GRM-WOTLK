# Roster reports and traffic

Roster rows, character details and tooltips show source-labelled compact reports from the separate InspectData report store. There is no separate Guild profiles tab. Search supports spec:, profession: and gls:. Newer native/manual fields take precedence; incoming reports never become local inspect snapshots or automatic note-write inputs. A report contains only the online sender's identity, two specs/active build, GS, GLS with original model/profile/partial/time metadata, and primary profession ranks. Public main/alt relationships continue to use existing GRM permissions and protocol.

No inventory, raw equipped gear, bags, bank, mail, reputation, quest, achievement, currency, recipe list, glyphs or calendar enters the new guild profile payload. Talent trees are not transferred in this beta. Opening local data views sends nothing.

The compact report has a 512-byte payload budget; fragments are at most 245 bytes. Reports are coalesced and identical content is suppressed. All outgoing fragments share GRM's existing 0.16-second queue. Native guild membership is checked on reception and immediately before sending; unfinished requests expire. Peers need the matching new GRM and InspectData releases. Self-reported data never replaces an actual inspect snapshot or metric.
