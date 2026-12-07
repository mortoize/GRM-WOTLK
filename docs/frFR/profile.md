# Constructions et profils

BÂTIMENT 1 / BÂTIMENT 2

Le groupe de talents 1 et le groupe de talents 2 sont des créneaux neutres.  Ils ne signifient pas "principale" et "hors-spéc". GearScore appartient à l'engin équipé pour la construction active; les engins inactifs stockés dans des sacs ne peuvent pas être marqués comme s'ils étaient équipés.

Spec, GearScore et les professions sont des composants optionnels indépendants. Un profil partiellement connu reste utile. Les valeurs manuelles sont des replis modifiables. La prochaine observation réussie du même composant devient automatiquement autorisée; une inspection ratée ne doit pas effacer un composant connu.

Exemple complet canonique:
Ret/Holy, 6,2k/4,3k (en anglais, JC)

La limite de note native est de 31 octets. La ponctuation est compactée au besoin; une charge utile QDKP2 n'est jamais tronquée.

GRM demande l'inspection par InspectData. GearLensScore est une version séparée de InspectData. Des notes informelles telles que 6,3 MM et Prot 5.4 / Sacré 5.3 sont interprétées pour l'affichage. Le shorthand du réservoir est de classe-scoped et les spécifications explicites prennent la priorité. Note automatique écrit utiliser une validation plus stricte.

GS et GLS sont enregistrés indépendamment pour les constructions 1 et 2 lorsque ces constructions sont équipées et observées.  Chaque GLS porte son profil GearLens, sa version de formule, son identité d'entrée, son temps d'observation et son drapeau d'estimation partielle. L'instantané InspectData actuel doit correspondre à l'équipement réel et aux talents actifs avant que GRM ne l'enregistre. Un jeu modifié sans nouveau GLS valide efface l'ancien GLS pour cette construction. L'autre construction conserve sa propre valeur observée.

Stored GLS reste disponible après l'ouverture de session et fait partie du profil public synchronisé. Un lecteur peut voir le résultat partagé sans inspecter ce caractère localement. GearLens 0.10.0-RC1 fournit GS d'origine même lorsque son API de compatibilité est désactivé. La note de guilde native utilise le format compact GS, tandis que GLS voyage dans des données de profil supplémentaires. Les anciens pairs GRM reçoivent le profil GS compatible uniquement. Les pairs améliorés échangent les deux scores.

La capture automatique attend des talents complets et des données d'équipement, puis pendant 10 secondes sans changement réel. Un interrupteur de talent n'équipe pas les rapports : les anciens rapports inchangés restent en attente à moins qu'un build/set ne corresponde exactement. Un équipement de joueur partagé inconnu ou inhabituel peut être reconnu avec /grm confirmgear; la stabilité s'applique toujours. Boireau de poulet 10725 et le combat retarder la capture. Stat matching et le temps tranquille ne peuvent pas prouver qu'un nouvel ensemble arbitraire changé est l'ensemble final prévu.

Plus de 50% pièces de résilience intrinsèque parmi les articles non cosmétiques équipés signifie PvP. Les mises à jour de la capture et de la guilde Note automatique sont ignorées tout en conservant le dernier profil PvE fiable.  Une ou deux pièces sont acceptables; la résilience gem/enchant est exclue. Le retour à PvE nécessite une nouvelle attente de stabilité. /grm confirmgear ne peut pas contourner l'exclusion PvP.

La note de guilde automatique nécessite une nouvelle observation stable et des données modifiées, avec au moins 60 secondes entre les écritures réelles par caractère. Même spec/GS paires dans un ordre différent, alias et publié GS la précision ne provoque pas de réécritures./GS les constructions d'association et de duplicata sont préservées.

Les profils partagés contiennent une liste explicite des valeurs de construction, de score et de profession. Les tableaux de profil bruts, les caches internes et les charges utiles gérées par l'agent Note ne sont pas envoyés comme données de profil public.

Un téléspectateur peut automatiquement signaler des observations sur son propre caractère à un éditeur de profil autorisé. Ce n'est pas la permission de modifier d'autres caractères. Les demandes de profil manuel doivent toujours être approuvées par l'agent.
