# Builds und Profile

GEBÄUDE 1 / GEBÄUDE 2

Talentgruppe 1 und Talentgruppe 2 sind neutrale Build-Slots. Sie bedeuten nicht Main-Spec und Off-Spec. GearScore gehört zu der ausgerüsteten Ausrüstung für den aktiven Build; inaktive Ausrüstung, die in Beuteln gelagert wird, kann nicht so bewertet werden, als wäre sie ausgestattet.

Spec, GearScore und Berufe sind unabhängige optionale Komponenten. Ein teilweise bekanntes Profil bleibt nützlich. Manuelle Werte sind editierbare Fallbacks. Die nächste erfolgreiche Beobachtung derselben Komponente wird automatisch autoritativ; eine fehlgeschlagene Inspektion darf eine bekannte Komponente nicht löschen.

Vollständiges kanonisches Beispiel:
Ret/Holy, 6.2k/4.3k (Eng, JC)

Das native Note Limit beträgt 31 Bytes. Die Pünktlichkeit wird bei Bedarf kompaktiert; eine QDKP2-Nutzlast wird nie abgeschnitten.

GRM fordert Inspektion durch InspectData. GearLensScore ist eine separate versionierte Metrik, die aus InspectData gelesen wurde. Informelle Hinweise wie 6.3 MM und Prot 5.4 / Heilig 5.3 werden zur Anzeige interpretiert. Die Tank-Kurzschrift ist klassenscoped und explizite Spezifikationen haben Priorität. Automatische Notizen schreiben strengere Validierung.

GS und GLS werden unabhängig voneinander für Build 1 und Build 2 gespeichert, wenn diese Builds ausgestattet und beobachtet werden. Jedes GLS trägt sein GearLens-Profil, die Formelversion, die Eingabeidentität, die Beobachtungszeit und das Flag für Teilschätzungen. Der aktuelle InspectData-Schnappschuss muss mit der tatsächlichen Ausrüstung und den aktiven Talenten übereinstimmen, bevor GRM ihn aufzeichnet. Ein geändertes Set ohne gültiges neues GLS löscht das ehemalige GLS für diesen Build. Der andere Build behält seinen eigenen beobachteten Wert.

Gespeichertes GLS bleibt nach dem Ausloggen verfügbar und ist Teil des öffentlich synchronisierten Profils. Ein Leser kann das geteilte Ergebnis anzeigen, ohne diesen Charakter lokal zu inspizieren. GearLens 0.10.0-RC1 liefert Original GS auch wenn die Kompatibilitäts-API deaktiviert ist. Das native Guild Note verwendet das kompakte GS-basierte Format, während GLS in Addon-Profildaten reist. Ältere GRM-Peers erhalten das kompatible GS-only Profil. Upgraded Peers tauschen beide Werte aus.

Die automatische Erfassung wartet auf vollständige Talent-Ränge und Ausrüstungsdaten, dann für 10 Sekunden ohne echte Veränderung. Ein Talent-Schalter rüstet die Ausrüstung nicht aus: Der alte unveränderte Gang bleibt anhängig, es sei denn, ein exakt bekannter build/set stimmt überein. Unbekannte gemeinsame oder ungewöhnliche Spielerausrüstung kann mit /grm confirmgear anerkannt werden; Stabilität gilt weiterhin. Chicken Trinket 10725 und Kampf verschieben Gefangennahme. Stat Matching und ruhige Zeit können nicht beweisen, dass ein willkürlich neu geänderter Satz der beabsichtigte endgültige Satz ist.

Mehr als 50% intrinsische Widerstandsfähigkeit Stücke unter den ausgestatteten nicht-kosmetischen Elemente bedeutet PvP. Capture und automatische Guild Note Updates werden übersprungen, während das letzte zuverlässige PvE-Profil beibehalten wird. Ein oder zwei Teile sind akzeptabel; gem/enchant Resilienz ist ausgeschlossen. Die Rückkehr zu PvE erfordert ein neues Stabilitätswarten. /grm confirmgear kann den PvP-Ausschluss nicht umgehen.

Automatische Guild Note-Schreiben erfordern eine neue stabile Beobachtung und geänderte Daten, mit mindestens 60 Sekunden zwischen tatsächlichen Schreibvorgängen pro Zeichen. Gleiche spezifikationspaare /GS in einer anderen reihenfolge, aliase und veröffentlichte GS-präzision verursachen keine umschreibungen. Spec/GS Assoziation und doppelte Builds bleiben erhalten.

Geteilte Profile enthalten eine explizite Erlaubnisliste von Build-, Score- und Berufswerten. Rohprofiltabellen, interne Caches und verwaltete Officer Note-Nutzlasten werden nicht als öffentliche Profildaten gesendet.

Ein Viewer kann Beobachtungen über seinen eigenen Charakter automatisch an einen autorisierten Profil-Publisher melden. Dies ist keine Berechtigung zum Bearbeiten anderer Charaktere. Manuelle Profilanfragen erfordern weiterhin die Genehmigung des Offiziers.
