# Synchronisation

PROTOKOLL 2 SYNCHRONISIERUNG

Das Präfix ist GRM335V2. Protokoll-1-Pakete und gemischte Vollrekord-Snapshots werden nicht akzeptiert. Jeder Client, der zuvor geschützte Daten gespeichert hat, muss aktualisiert werden; Der neue Client kann einen alten Client nicht daran hindern, seinen eigenen alten Code auszuführen.

Der GUILD-Kanal wird nur für Entdeckungs- und öffentliche Änderungsmeldungen verwendet. Tatsächliche Zustandsübertragungen sind gezielte Addon WHISPER-Dokumente. Geschützte Mitteilungen, Manifeste und Daten richten sich nur an Empfänger, die diesen Umfang lesen dürfen.

Es gibt zwei Offenlegungsebenen, die als separate feldspezifische Ansichten implementiert sind, so dass Lese- und Schreibzuschüsse unabhängig bleiben: Dienstplan, Tags, Gildenhinweise, Raid-Notizen, Profile, Private Notizen, Warnungen und Anfrageposteingang. Separate Digests verhindern, dass eine Warnbearbeitung den öffentlichen Digest verändert.

Ein Manifest identifiziert veränderte Aufzeichnungen. Es werden nur fehlende /different-Datensätze angefordert. Explizite Grabsteine bewahren Löschungen gegen ältere Peers. Dies ist ein Rekord-Delta-Catch-up, keine wiederholte vollständige Datenbankübertragung. Jede Warnung hat ihren eigenen Datensatz, so dass eine lange Warnhistorie in begrenzte Seiten übertragen wird.

Ein Viewer wählt für jeden Bereich einen erreichbaren autorisierten Publisher aus, bevorzugt einen autorisierten GM und dann eine stabile Namensreihenfolge. Publisher Peers versöhnen sich miteinander. Dies reduziert doppelte Snapshot-Antworten; es handelt sich nicht um einen verteilten Leadership-Leasingvertrag oder einen partitionssicheren Konsens.

Pakete werden gedrosselt, begrenzt und checksummed. Fehlende ACKs lösen höchstens zwei Wiederholungen aus, die vom endgültigen übertragenen Fragment gezählt werden. Die Deduplizierung in abgeschlossener Sitzung macht ein Wiederholen sicher. Checksums erkennen versehentliche Korruption; Sie sind keine Verschlüsselung oder eine kryptographische Signatur.

Die Synchronisation läuft, während das Fenster geschlossen ist. Regelmäßige Entdeckungsüberprüfungen laufen alle 45 Sekunden; Online-Peers erhalten zusammengefaßte Änderungen. Offline-Charaktere holen auf, wenn sie zurückkehren. /grm sync und /grm fullsync bleiben für den manuellen Abgleich verfügbar. Um einen Link aus einer versteckten Officer Note freizugeben, kann ein autorisierter Client die automatische Veröffentlichung von Officer Note-Links aktivieren oder den Link manuell aufzeichnen.

Nach einer Demotion werden ausstehende Transfers erneut überprüft und unzugängliche zwischengespeicherte Daten von konformen Clients gelöscht. Daten, die zuvor außerhalb des Addons kopiert wurden, können nicht abgerufen werden.
