# DKP und native Notes

QDKP2 / GUILDDKP SICHERHEIT

Für eine verknüpfte alt ist die kanonische native officer note-beziehung der bloße hauptname. Automatische Abgleichs- und Flüsteranfrage-Beziehungen bleiben konservativ: anerkannte QDKP2-Nutzlasten bleiben erhalten, und unsicher/ambiguous notes werden abgelehnt statt gekürzt.

GuildDKP 1.7.78 besitzt die gesamte N:<net> B:<brutto> Officer Note, optional G für eine Bank. Net/gross-Werte und verknüpfte Besitzersalden werden lokal interpretiert, wenn die Sichtbarkeit von nativen Officer Notes dies zulässt. GRM fügt niemals Text an, ändert Salden oder Bankmarkierungen, konvertiert einen Saldo in einen Alt-Link oder stellt einen älteren Saldo wieder her. Schutz funktioniert ohne geladenes GuildDKP. Bankbesitz ist nicht automatisch Personenbesitz; Verwalten von DKP ownership/balance Änderungen in GuildDKP.

Explizite Speicher, Force-Bulk-Schreiben und Rollback können den DKP-Schutz nicht umgehen. Ein sicheres QDKP2-Hauptnamenpräfix kann nur geändert werden, während jedes Payload-Byte beibehalten wird. Prefixless/ambiguous Nutzlasten werden abgelehnt und nichts wird gekürzt, um 31 Bytes zu passen. Nicht-DKP-Freiformnotizen können nach einem Snapshot weiterhin durch eine explizite Editor-Aktion ersetzt werden. DKP-Nummern werden niemals als GearScore analysiert.

Der Bulk-Schriftsteller, der normale Profilschreiber und der Request-Schriftsteller überprüfen alle Berechtigungen erneut, bevor native Schreibvorgänge ausgeführt werden. Der Massenautor vergleicht auch die aktuelle native Note mit dem vorbereiteten Wert und überspringt veraltete Einträge, anstatt eine gleichzeitige DKP-Änderung zu überschreiben.

Für main/alt requests, die eine native Officer Note-Änderung benötigen, bestätigt der Schreiber zuerst die Notiz und wendet dann die Addon-Beziehung an. Eine Profilgenehmigung kann das manuelle Fallback aktualisieren, bevor die native Gilde-Notiz bestätigt wird. Diese Stores sind keine einzelne Server-Transaktion; ein fehlgeschlagenes oder unterbrochenes Schreiben wird zur Überprüfung gemeldet. Überprüfen Sie sowohl den Addon-Status als auch die tatsächliche Notiz, bevor Sie erneut versuchen.

Das Addon hält auch lokale native-Note Rollback Snapshots. Bevor ein von GRM initiierter nativer Guild/Officer Note geschrieben wird, wird ein Sicherheits-Snapshot erstellt (bulk apply erzeugt einen vollständigen Pre-Apply-Snapshot). Öffnen Sie ElvUI Einstellungen -> Note Management -> Backups, um einen Snapshot mit aktuellen Notizen zu vergleichen und Guild Notes, Officer Notes oder beides wiederherzustellen. Restore erstellt einen weiteren Snapshot vor der Wiederherstellung und überspringt geänderte oder DKP-geschützte Notizen. Raw Officer Note/DKP backup Text wird nie synchronisiert. Backups können Rangänderungen oder Gildenentfernungen nicht rückgängig machen.
