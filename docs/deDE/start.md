# Angefangen haben

GUILD ROSTER MANAGER - WOTLK
ElvUI Release / Protokoll 2 - Mortoize@Eiskrone

Öffnen Sie /grm, die Minimap-Taste oder die Schaltfläche GRM im Fenster der Blizzard Gilde. Verwenden Sie English oder Magyar in der eingebetteten Hilfeseite ElvUI, um die Sprache zu wechseln. Laden Sie neu, um vorhandene Schnittstellenetiketten zu aktualisieren. Die Liste ist personenbasiert: eine Haupt- und alle verbundenen Alts bilden eine Gruppe. Ein Betrachter kann die Informationen durchsuchen, suchen, filtern und exportieren, die sein Charakter lesen darf.

/grm guilds oder die Gilden / Purge-Taste öffnet gespeicherte öffentliche Zunftschnappschüsse. Archive sind schreibgeschützt und wechseln niemals Live-Berechtigungen oder Synchronisierung. Purge entfernt ausgewählte lokale Daten, während Guild Setup und Notiz-Backups erhalten bleiben; es pausiert die Synchronisierung und native Automatisierung. Setzen Sie die Synchronisierung explizit fort und aktivieren Sie die Automatisierung in den ElvUI-Einstellungen erneut. Aktuelle native Roster-Daten können lokal nach der Bereinigung neu aufgebaut werden.

Charakteransichten: Die sechs Abschnitte sind Übersicht, Charakter, Speicher, Berufe, Quests und Sammlungen. Die Übersicht zeigt immer alle eigenen Charaktere. Das allgemeine Zeichenblatt enthält Währung, kompakte Reputationen und Aussperrungen. Die Ausrüstung zeigt anatomische Slots und gespeicherte Statistiken; Wählen Sie einen ausgestatteten Gegenstand und 5 / 10 / 25 Spieler aus, bevor Sie Upgrades finden. Merfin liefert exakte Beutequellen und GearLens bewertet den ausgewählten Slot. Die Suche bleibt auf dem aktuellen Panel. Rezepte laden Details bei der Auswahl; mount/companion-Galerien enthalten nur gelernte Einträge. Siehe Eigene Zeichen für den kompletten aktuellen Workflow.

Eigene Charaktere: /grm personal zeigt Ihre bekannten Charaktere und ihre lokal beobachteten GS/GLS unabhängig von der Gildenmitgliedschaft. Die Punkte werden pro Charakter und Talentgruppe gespeichert; ihr ursprüngliches Profil, partiell/model-Marker, Snapshot und Beobachtungszeit bleiben nach Gildenänderungen oder dem Logout verfügbar. Unbekannte Werte erfordern die Anmeldung in diesem Zeichen einmal und so dass GearLens zu beenden. Persönliches Surfen sendet keine Inspektionsanfrage oder Gildenaktualisierung.

Die Setup-Seiten sind Guild Setup (ElvUI-Einstellungen), Requests und Help. /grm help und /grmhelp open diese durchsuchbare ElvUI Dokumentationsseite. /grm requests öffnet den Genehmigungsposteingang und /grm setup öffnet das Guild Setup (/grm permissions bleibt ein Alias). /grm backups öffnet die native Rollback-Historie. /grm commands druckt die Befehlszusammenfassung aus.

Das Addon läuft nur auf dem ursprünglichen WoW 3.3.5a-Client, Build 12340, Interface 30300. Es ist kein Retail oder Wrath Classic Addon. ElvUI, InspectData und GearLens müssen aktiviert sein. PlayerAlias ist ein optionaler Verbraucher.

ERSTER GUILDSETUP
Jeder native Guild Note / Officer Note-Editor kann das Guild Setup öffnen, nachdem der Dienstplan geladen wurde. Legen Sie den Protected-Reader-Schwellenwert, den Inaktivitätsschwellenwert fest und überprüfen Sie das Main-rank -> Alt-rank Mapping. Diese Werte werden als Gildenrichtlinie synchronisiert.

Native Gildenänderungen sind standardmäßig deaktiviert. Ein autorisierter Editor kann sie unter /ec -> Mortoize’s GuildRosterManager -> Notizmanagement aktivieren. Die automatische native Rangdurchsetzung ist pro lokalem Charakter/client aktiviert. Schalten Sie es auf einem Offizier Charakter, der fördert/demote Rechte hat; Dies vermeidet zwei Online-Offiziere Rennen die gleiche mehrstufige Rangänderung.
