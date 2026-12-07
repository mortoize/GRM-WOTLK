# Upgrade und Troubleshooting

ERLÄUTERUNGSELVUI_GRM

Beenden Sie das Spiel und sichern Sie SavedVariables, bevor Sie den kompletten Addon-Ordner ersetzen. GRM335DB und GRM335CharDB beibehalten; Schema 1, Protokoll 2, Guild Setup V6 und editierbare Version-2 JSON bleiben unverändert. Lokale Regel/date/exception-Tabellen werden hinzugefügt, ohne vorhandene Daten zurückzusetzen. Aktualisieren Sie jeden Officer Note Writer für den DKP-Schutz; ältere Clients implementieren die neuen Guards nicht.

Führen Sie nicht zwei Kopien des Addons unter verschiedenen Ordnern aus. Ersetzen Sie den vollständigen ElvUI_GRM-Ordner. Jeder geschützte Daten-Peer sollte eine kompatible Protokoll-2-Version ausführen; Protokoll 2 greift absichtlich nicht auf Protokoll 1 zurück.

Jeder native Guild/Officer Note-Editor kann das Guild Setup verwalten. Die Autorisierung bleibt einfach: Editoren haben immer geschützten Zugriff und ein inklusiver Schwellenwert erweitert den geschützten Lesezugriff auf Leser. Die geteilte Main-Rank -> Alt-Rank-Matrix bleibt in der gleichen redaktionellen Richtlinie. Ältere Richtlinien werden von einem Editor auf V6 migriert. V6 fügt den Schwellenwert für die gemeinsame Inaktivität hinzu, während das Main-rank -> Alt-rank-Mapping beibehalten wird. Bestehende V5-Mappings und geschützte Leserschwellen bleiben erhalten, wo Rangnamen sicher identifiziert werden können; entfernte oder mehrdeutige Einträge werden nicht zulässig, anstatt erraten zu werden.

PROBLEM
Keine Peers: Überprüfen Sie die gleiche Gilde, die gleiche kompatible Version auf beiden Clients, vollständige Liste und aktivierte Synchronisierung. Die öffentliche Zustellung von Gildenchats unterliegt auch dem Verhalten des server/native guild-Chats.

Keine privaten Daten: Überprüfen Sie den tatsächlichen eingeloggten Zeichenrang, Policy/rank-Listenstatus und die entsprechende Leseregel. Main/alt-Links zählen nicht als Berechtigung.

Fehlende Haupt- oder Punktzahl: Überprüfen Sie lesbare Notizennachweise oder eingehende GRM-Synchronisierung. Überprüfen Sie für eine Punktzahl den InspectData-Schnappschuss und den GearLensScore, und prüfen Sie dann ein erreichbares Zeichen, um es zu aktualisieren.

Anfrage nicht genehmigt: Eigentümer überprüfen, Verifizierung, Baseline, klassengültiges Profil, Addon-Bearbeitungsfunktion und native Notizrechte. Lesen Sie das Anforderungsergebnis; fehlgeschlagene native Writes werden nicht blind wiederholt.

Reload während der Anwendung: Die Anforderung wird Review-benötigt. Überprüfen Sie die Addon-Beziehung und den aktuellen Blizzard-Hinweis, bevor Sie erneut einreichen.

Version-1 raw snapshot JSON import ist absichtlich deaktiviert, weil es umgangen Scoped-Validierung. Version-2-editierbares JSON und der ursprüngliche SavedVariables-Upgrade-Pfad werden weiterhin unterstützt. Zuschauer exportieren nur lesbare Felder; geschützte Felder werden weggelassen, nicht als destruktive leere Patches exportiert.

Dieses Paket hat automatisierte Scheintests, keine Warmane-Zertifizierung im Spiel. Testen Sie mit einem GM/officer, Raider-Viewer und gewöhnlichem Mitglied vor dem Gildenweiten Rollout.
