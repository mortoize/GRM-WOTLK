# Genehmigungen

EINFACHZUGANGSMODELL

READER
Jedes aktuelle native Gildenmitglied ist ein Leser. Leser erhalten öffentliche Addon-Daten und können freigegebene Daten nicht ändern.

EDITOR
Das angemeldete Zeichen ist ein Editor, wenn der Client sagt, dass er Guild Note oder Officer Note (CanEditPublicNote / CanEditOfficerNote) bearbeiten kann. Es gibt keine separate Editormatrix pro Feature, die konfiguriert werden muss. Die Erkennung von Rangflaggen wird nur für die Validierung entfernter Peers beibehalten. Editoren können roster/main-alt, Tags, Profile und Aktionen im Zusammenhang mit Gildennotizen verwalten und Flüsternanfragen genehmigen.

GESCHÜTZTER ZUGANG
Es gibt einen konfigurierbaren inklusiven Leserrang für Raid Notes, Private Notes und Warnings. Bei oder über diesem Schwellenwert gewährt geschützten Lesezugang für Leser. Editoren haben immer einen geschützten read/write-Zugriff, unabhängig vom Schwellenwert.

Jeder native Guild/Officer Note-Editor kann den geschützten Schwellenwert, den Inaktivitätsschwellenwert und das Main-rank -> Alt-rank Mapping ändern. Die Inaktivitätsschwelle wird geteilt Gilden-Setup, standardmäßig auf 3 Monate und akzeptiert 1-24 30-Tage-Monate. Main/alt-Beziehungen gewähren niemals Berechtigungen.

MAIN -> ALT RANK MATRIX
Jeder native Gildenrang ist entweder Nicht als Main berechtigt oder bildet einen Ziel-Alt-Rang ab. Beispiel: Officer -> Officer Alt, Raider -> Alt. Das Mapping ist die Main-Eligibility-Regel und der gewünschte native Rang für verknüpfte Alts.

Automatische Rangdurchsetzung ist eine lokale Executor-Einstellung. Es bewegt einen nativen Rang Schritt für Schritt und wartet auf genau diesen nativen Rang, bevor es voranschreitet. Fehlende Bestätigung, unerwartete Ränge, Änderungen an der Liste der guild/rank-Liste oder Berechtigungsverlust stoppen die Ausführung, ohne den nativen Befehl zu wiederholen. Die Hauptränge selbst werden nie automatisch geändert.

Wählen Sie Zielrang... in einem Charaktermenü öffnet sich eine Dropdown für explizite mehrstufige Änderungen, unabhängig vom automatischen Alt-Schalter. Stop storniert die verbleibenden Schritte. Selbst-, Gildenmeister-Transfer und Ziele jenseits der einheimischen Autorität sind ausgeschlossen. Ein erfolgreiches explizites Alt-Ziel, das sich von seinem Mapping unterscheidet, schafft eine lokale Ausnahme. Automatisches Alt-Mapping löscht es; Änderungen an der Main/mapping/rank-Struktur laufen ab. Verwenden Sie einen automatischen Executor: Ausnahmen werden nicht synchronisiert.

Native Writes erfordern den lokalen Gilden-Schreibschalter und die tatsächliche Blizzard-Berechtigung zur Ausführungszeit.
