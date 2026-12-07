# Mise à jour et dépannage

MISE À JOUR DE L'ELVUI_GRM

Sortir du jeu et sauvegarder SauvegarderVariables avant de remplacer le dossier complet addon. Préserver GRM335DB et GRM335CharDB; schéma 1, protocole 2, configuration de la guilde V6 et modification version-2 JSON restent inchangés. Règle locale/date/exception les tableaux sont ajoutés sans réinitialiser les données existantes. DKP protection; les clients plus âgés ne mettent pas en œuvre les nouveaux gardiens.

Ne pas exécuter deux copies de l'addon sous différents dossiers.  Remplacer le dossier complet ElvUI_GRM.  Chaque pair de données protégées devrait exécuter une version de protocole-2 compatible; le protocole 2 ne se replie pas intentionnellement sur le protocole 1.

Tout éditeur natif de Guild/Officer Note peut gérer Guild Setup. L'autorisation reste simple : les éditeurs ont toujours un accès protégé et un seuil inclusif étend l'accès protégé en lecture aux lecteurs. La matrice partagée Main-rank -> Alt-rank reste dans la même politique d'éditeur. Les anciennes politiques sont migrées vers V6 par un éditeur. V6 ajoute le seuil d'inactivité partagé tout en conservant la carte de classement principal -> Alt. Les cartes V5 existantes et le seuil de lecture protégée sont conservés là où les noms de rang peuvent être identifiés en toute sécurité; les entrées supprimées ou ambiguës deviennent non admissibles au lieu d'être devinées.

PROBLÈMES
Pas de pairs : vérifier la même guilde, la même version compatible sur les deux clients, compléter la liste et activer la synchronisation. La livraison publique de guild-chat est également soumise au comportement du serveur/native guild-chat.

Pas de données privées: vérifier le rang de caractère réel connecté, politique/rank-lister le statut et la règle de lecture pertinente./alt liens ne comptent pas comme permission.

Manquant principal ou score : vérifiez les signes de note lisibles ou la synchronisation GRM entrante. Pour un score, vérifiez l'instantané InspectData et GearLensScore, puis inspectez un caractère accessible pour le rafraîchir.

Demande non approuvée : vérifier le propriétaire, la vérification, le niveau de référence, le profil valide par classe, la capacité d'édition addon et les droits de note native.  Lire le résultat de la requête; les écrits natifs échoués ne sont pas répétés aveuglément.

Recharger pendant la demande : la demande devient nécessaire. Inspectez la relation addon et la note Blizzard avant de soumettre à nouveau.

Version-1 snapshot cru L'importation de JSON est intentionnellement désactivée parce qu'elle a contourné la validation scoped. Version-2 et le chemin de mise à niveau de SavedVariables restent supportés. Les téléspectateurs n'exportent que des champs lisibles; les champs protégés sont omis, non exportés comme des patchs vides destructeurs.

Ce paquet a des tests simulés automatisés, pas une certification Warmane en jeu. Tester avec un GM/officer, un spectateur Raider et un membre ordinaire avant le déploiement de la guilde.
