# Regeln und verifizierte Daten

ÜBERPRÜFTE LEITUNGSREGELN

Offene Regeln oder /grm rules. Erstellen Sie eine benannte Promote, Demote oder Remove-Regel, bearbeiten Sie die Bedingungen, aktivieren Sie sie absichtlich und speichern Sie. Neue Regeln und die drei optionalen Beispiele werden deaktiviert. Beispiele verwenden die beiden niedrigsten Ränge der Gilde: Rekrutenförderung nach 14 Tagen im Rang, Inaktivitätsabwertung nach 30 Tagen und Entfernung nach 90 Tagen. Überprüfen Sie zuerst die tatsächlichen Rangnamen.

Bedingungen kombinieren sich mit AND: source/target Rang, Levelbereich, Main/Alt scope, Mindesttage bei rank/in guild/offline, sichtbare wörtliche Fall-unempfindlich oder leere Notizenfilter und explizite Zeichenausnahmen. Die personenweite Inaktivität wird standardmäßig ausgewählt; jedes aktuelle verknüpfte Zeichen muss inaktiv sein. Unbekannte date/last-online-Werte können Zeitfiltern nicht genügen.

Preview führt keine native Aktion aus. Es zeigt übereinstimmende Aktionen und Regelnamen, fehlende Daten/permission-Überspringungen und widersprüchliche Regeln. Widersprüchliche Übereinstimmungen schließen diesen Charakter aus; identische Aktionen verschmelzen mit Gründen. Überprüfen Sie die gespeicherten Definitionen und die aktuelle Vorschau, dann Ausführen. Die Entfernung erfordert eine separate Bestätigung mit den Namen. Jede native Aktion revalidiert Kontext, Berechtigungen und Bedingungen. Eine geänderte Vorschau muss neu erstellt werden. Stop annulliert ausstehende Aktionen. Regeln laufen nie unbeaufsichtigt bei Login, Roster-Events oder einem Timer.

Bestehende Mitglieder haben unbekannte historische join/current-Rangdaten beim ersten Scan. firstSeenAt ist kein echtes Beitrittsdatum. Current-session observed joins/rank changes erhalten Beobachtungsdaten; Downtime-Rankänderungen machen das alte Rangdatum ungültig. Rank-Umbenennung allein bedeutet nicht Promotion. In den Datumsfeldern sind unabhängig verifizierte Daten als JJJJ-MM-TT einzutragen; leer bedeutet unbekannt. Termine können nicht in der zukunft sein oder den aktuellen rang vor dem beitritt platzieren.

Definitionen, Filter, Ausnahmen und Mitgliedschaftsdaten werden lokal für diese guild/client gespeichert, nicht synchronisiert oder in guild Snapshots veröffentlicht. Verwenden Sie einen Offizier Executor. Dies ist eine native WotLK-Adaption von ursprünglichen GRM Makroregel-Workflows; es importiert keine willkürlichen Lua-Makros oder die moderne Makro-Engine.
