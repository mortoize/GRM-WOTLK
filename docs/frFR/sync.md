# Synchronisation

PROTOCOLE 2 SYNCHRONISATION

Le préfixe est GRM335V2. Les paquets Protocole-1 et les instantanés d'enregistrement entier mélangés ne sont pas acceptés.  Tout client qui détenait des données protégées auparavant doit être mis à niveau; le nouveau client ne peut empêcher un ancien client de faire fonctionner son propre code.

Le canal GUILD est utilisé uniquement pour les avis de découverte et de changement public. Les transferts d'État réels sont ciblés en complément des documents WHISPER. Les avis, manifestes et données protégés ne visent que les destinataires autorisés à lire cette portée.

Il existe deux niveaux de divulgation, mis en place comme vues distinctes sur le terrain, si lue et les subventions d'écriture restent indépendants: fichier, tags, notes de guilde, notes de raid, profils, notes privées, avertissements et boîte de requête. Des digests séparés empêchent une mise en garde de modifier le digest public.

Un manifeste identifie les enregistrements modifiés.  Seuls les enregistrements /different manquants sont demandés. Les pierres tombales explicites préservent les suppressions contre les pairs plus âgés. Il s'agit d'un rattrapage delta au niveau record, et non d'une base de données complète répétée.  Chaque avertissement a son propre dossier, donc une longue histoire d'avertissement est transférée dans des pages délimitées.

Un téléspectateur choisit un éditeur autorisé accessible pour chaque champ d'application, préférant un GM autorisé puis un ordre de nom stable. Les pairs de l'éditeur se réconcilient.  Cela réduit les réponses dupliquées; il ne s'agit pas d'un bail de direction distribué ou d'un consensus à l'épreuve de la partition.

Les paquets sont broyés, limités et entassés. Les ACK manquants déclenchent au plus deux relevés, comptés à partir du fragment transmis final. La duplication de session complète rend une réessayer sûre. Les contrôles détectent la corruption accidentelle; ils ne sont ni chiffrement ni signature cryptographique.

La synchronisation s'exécute pendant que la fenêtre est fermée. Des vérifications périodiques de découverte sont effectuées toutes les 45 secondes; les pairs en ligne reçoivent des modifications combinées. Les caractères hors ligne se rattrapent à leur retour. /grm sync et /grm fullsync restent disponibles pour le rapprochement manuel. Pour partager un lien d'une note d'agent cachée, un client autorisé peut activer l'édition automatique du lien d'agent Note ou enregistrer le lien manuellement.

Après une rétrogradation, les transferts en attente sont vérifiés à nouveau et les données cachées inaccessibles sont purgées par des clients conformes. Les données précédemment copiées à l'extérieur de l'addon ne peuvent pas être rappelées.
