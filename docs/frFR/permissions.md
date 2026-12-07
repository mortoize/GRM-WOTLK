# Autorisations

MODÈLE SIMPLE D'ACCÈS

LECTEUR
 Chaque membre natif de la guilde actuelle est un lecteur. Les lecteurs reçoivent des données complémentaires publiques et ne peuvent pas modifier les données partagées.

ÉDITEUR
Le caractère connecté est un éditeur lorsque le client dit qu'il peut éditer une note de guilde ou une note d'agent (CanEditPublicNote / CanEditOfficerNote). Il n'y a pas de matrice d'éditeur par fonction à configurer. La découverte du drapeau de classement n'est retenue que pour valider les pairs éloignés. Les éditeurs peuvent gérer les actions liées à l'alt /main, tags, profils, guild Note et approuver les demandes de chuchot.

ACCÈS PROTÉGÉ
Il y a un seuil de classement du lecteur inclusif configurable pour les notes de raid, les notes privées et les avertissements.  Être à ce seuil ou au-dessus accorde un accès protégé en lecture aux lecteurs. Les éditeurs ont toujours protégé l'accès read/write quel que soit le seuil.

Toute Guilde native/Officer Note l'éditeur peut modifier le seuil protégé, le seuil d'inactivité et la note principale -> La cartographie Alt-rank. Le seuil d'inactivité est la configuration partagée de la guilde, par défaut à 3 mois et accepte 1-24 30 jours mois./alt les relations n'accordent jamais de permissions.

PRINCIPAL -> ALT RANK MATRIX
 Chaque grade de guilde native est soit Non admissible en tant que Main, ou cartographie à un rang Alt cible.  Exemple : Officier -> Officier Alt, Raider -> Alt. La cartographie est la règle d'admissibilité principale et le rang natif souhaité pour les alts liés.

L'application automatique du rang est un réglage d'exécuteur local. Il déplace un rang natif pas à la fois et attend ce rang natif exact avant d'avancer. Disparu de la reconnaissance, des rangs inattendus, guild/rank-list change ou permission perte stop exécution sans répéter la commande native. Les rangs principaux eux-mêmes ne changent jamais automatiquement.

Choisissez le rang cible... dans un menu de caractères ouvre une liste déroulante pour des changements explicites en plusieurs étapes, indépendamment du basculement automatique Alt. Arrêter d'annuler les étapes restantes. Self, Guild Master transfert et des cibles au-delà de l'autorité native sont exclus. Une cible Alt explicite réussie différente de sa cartographie crée une exception locale./mapping/rank structuration expire. Utilisez un exécuteur automatique : les exceptions ne sont pas synchronisées.

Native écrit exiger le commutateur local guild-write et la permission Blizzard réelle au moment de l'exécution.
