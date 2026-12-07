# Liste et main / alt

GROUPES ROSTER ET PERSONNES

Étendre une main pour voir les alts liés.  Sélectionner n'importe quel caractère à gauche montre l'ensemble du groupe visible à droite et conserve ce personnage sélectionné. La guilde, l'externe et l'ancienne sont des statuts distincts. Externe signifie un vrai joueur vérifié en dehors de cette guilde; ajouter un ne change jamais l'adhésion native guild.

Les filtres d'adhésion, de présence et d'activité personnelle sont indépendants. Le filtre d'activité peut afficher des groupes de personnes actives, inactives ou inconnues.  Une personne n'est inactive que lorsque chaque personnage de guilde lié à cette personne est hors ligne depuis au moins le seuil de configuration de la guilde (par défaut, 3 mois, calculés comme des mois de 30 jours). Si un caractère de guilde lié a été vu plus récemment, la personne est active; les données incomplètes de la dernière ligne sont inconnues plutôt que de deviner inactive. Party-only et Raid-only révèlent l'ensemble du groupe de personnes correspondantes, y compris ses alts, même quand ce groupe s'est effondré localement.  Cela préserve la liste des swaps.

La permission ManageMainAlt est requise pour lier les caractères /unlink, modifier un principal ou ajouter des enregistrements externes vérifiés /remove. Retirer/merging un enregistrement de personne exige également un accès protégé à la lecture et une autorisation de modification pour toute métadonnées qui doit se déplacer, de sorte qu'un éditeur ne peut pas supprimer silencieusement les notes invisibles. Les notes de raid sont conservées pendant la fusion des personnes. Un principal avec des alts liés ne peut pas être détaché occasionnellement par un murmure en libre-service; utiliser l'éditeur de liste pour réorganiser ce groupe.

Une relation main/alt n'est PAS une autorisation d'héritage. Le grade de guilde autochtone contrôle toujours les permissions. L'addon peut en option concilier le rang natif d'alt à partir de la matrice partagée Main-rank -> Alt-rank.

La détection automatique des liens par note est conservée. Les affectations principales manuelles honorent l'admissibilité au grade. L'éditeur de notes d'agent opt-in peut enregistrer une relation existante sans ambiguïté même sans cartographie Alt-rank. Publier cette relation ne change pas les rangs des autochtones. Les groupes existants ne sont pas démantelés silencieusement si un changement ultérieur de politique de rang rend leur principal actuel inéligible; corrigez ces groupes explicitement.

Un éditeur explicite link/unlink remplace la relation exacte de note actuellement détectée : la même preuve inchangée Officer/Guild Note ne peut pas la restaurer silencieusement. Si la note est modifiée, la nouvelle relation peut être évaluée à nouveau; Appliquer détectée accepte explicitement la suggestion actuelle. Le marqueur de rejet est synchronisé de sorte que d'autres clients de l'éditeur honorent la même correction.
