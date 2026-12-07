# Règles et dates vérifiées

RÈGLES DE GUILDE RÉEXAMEN

Règles ouvertes ou /grm rules.  Créer une règle nommée Promote, Démote ou Supprimer, modifier ses conditions, l'activer délibérément et Enregistrer. De nouvelles règles et les trois exemples optionnels commencent à être désactivés. Par exemple, les deux grades les plus bas de la guilde sont les suivants : promotion des recrues après 14 jours au grade, rétrogradation de l'inactivité après 30 jours et renvoi après 90 jours.  Examiner les noms de grade réels d'abord.

Les conditions se combinent avec ET: source/target rang, gamme de niveau, Main/Alt scope, minimum jours au rang/in guild/offline, filtres littéraux visibles insensibles à la casse ou aux notes vides, et exceptions explicites de caractère. L'inactivité à l'échelle de la personne est sélectionnée par défaut; chaque caractère lié doit être inactif. Dates inconnuesLes valeurs /last-online ne peuvent pas satisfaire les filtres temporels.

Preview ne réalise aucune action native. Il affiche les actions appariées et les noms de règles, les skips manquants /permission et les règles contradictoires. Les correspondances contradictoires excluent ce caractère ; les actions identiques fusionnent les raisons.  Passez en revue les définitions sauvegardées et l'aperçu courant, puis Exécutez. La suppression nécessite une confirmation séparée affichant les noms.  Chaque action native valide le contexte, les permissions et les conditions. Un aperçu modifié doit être reconstruit.  Arrêtez d'annuler les actions en cours. Les règles ne s'exécutent jamais sans surveillance sur la connexion, les événements de liste ou un minuteur.

Les membres existants ont des dates historiques inconnues de join/current au premier scan. firstSeenAt n'est pas une date de join. La session en cours observée rejoint les changements /rank reçoivent des dates d'observation; les changements de rang en temps d'arrêt invalident l'ancienne date de classement. Le renommage des grades ne signifie pas seulement une promotion.  Saisissez des dates vérifiées indépendamment comme AAAA-MM-JJ dans les champs de date; blanc signifie inconnu. Les dates ne peuvent pas être à l'avenir ou placer le rang actuel avant de rejoindre.

Définitions, filtres, exceptions et dates d'adhésion sont enregistrés localement pour cette guilde/client, non synchronisé ou publié dans des instantanés de guild. Utilisez un exécuteur d'officier. Ceci est une adaptation WotLK native de l'original GRM flux de travail macro-règles; il n'importe pas les macros arbitraires de Lua ou le moteur macro moderne.
