# Les deux ordres murmurent

DEUX FAMILLES DE DEMANDE
 Aide partagée: ?help grm. L'ancien ?main clarifie seulement; les requêtes DKP-bank utilisent le nom principal ?dkp link.

Caractéristique principale de ?grm main
 Demander un lien du caractère d'envoi vers le groupe principal /person.

?grm main aucun
 Demander un dossier de personne indépendante pour le caractère d'envoi.  Une centrale actuelle qui possède d'autres alts nécessite d'abord une réorganisation manuelle de la liste.

?profile Ret/Holy, 6,2k/4,3k (en anglais, JC)
 Demander une mise à jour de profil canonique pour le caractère d'envoi. Les profils de construction simple et partiel sont acceptés. Les spécialisations sont vérifiées par rapport à la classe du personnage au moment de l'approbation.

?profile clair
 Effacer les replis manuels du profil. Les valeurs détectées sont préservées et la note de guilde générée peut donc rester non vide.

Envoyez ces chuchotements ordinaires à un agent autorisé en ligne en utilisant ce addon. L'expéditeur n'a pas besoin de l'addon. L'agent réceptif doit avoir des demandes d'approbation. Un murmure crée une requête en attente; il ne relie pas directement les caractères, ne crée pas d'enregistrement externe ou n'écrit pas de note.

Seul le caractère propre de l'expéditeur est le sujet. Il n'y a pas d'argument de caractère cible arbitraire, aucune commande d'édition directe cachée et aucune commande privée d'avertissement/Private Note.

Les demandes émanant de l'extérieur de la guilde ne sont acceptées que lorsque la politique de guilde les autorise.  Ils nécessitent toujours une vérification de la cible, de la souris ou du /who exact avant d'être approuvés explicitement.

# GRM commands and selectable values

Help is read-only: `?help grm`, `?help grm main`, `?help grm profile`, `?help grm spec [Class]`, `?help grm prof`, `?help grm gs`, `?help grm examples`, `?help grm requests`. The sender needs no addon. Add a page number and language code, for example `?help grm spec druid 2 enUS`. Copy the complete More command to continue. `?help grm spec all` lists all ten Classes; `deathknight` and `dk` are accepted Class arguments.

| Class | Canonical spec values |
| --- | --- |
| Death Knight | BDK (Blood), FDK (Frost), UDK (Unholy) |
| Druid | Boomy (Balance), Feral (Feral Combat), Resto (Restoration), Cat (Feral Cat), Bear (Feral Bear) |
| Hunter | BM (Beast Mastery), MM (Marksmanship), SV (Survival) |
| Mage | Arc (Arcane), Fire, Frost |
| Paladin | Holy, Prot (Protection), Ret (Retribution) |
| Priest | Disc (Discipline), Holy, SH (Shadow) |
| Rogue | Assa (Assassination), Combat, Sub (Subtlety) |
| Shaman | Ele (Elemental), Enha (Enhancement), Resto (Restoration) |
| Warlock | Affli (Affliction), Demo (Demonology), Destro (Destruction) |
| Warrior | Arms, Fury, Prot (Protection) |

Aliases shown by the live help use the same GRM catalog as the request parser. Unknown External Class is verified before approval; no Class, role or talent build is invented. Feral is the general tree; Cat and Bear are explicit role choices.

Professions: Alch = Alchemy; BS = Blacksmithing; Ench = Enchanting; Eng = Engineering; Herb = Herbalism; Insc = Inscription; JC = Jewelcrafting; LW = Leatherworking; Mine = Mining; Skin = Skinning; Tail = Tailoring. Use one or two different professions: `(Eng, JC)`. Full English names and established aliases such as Engi are accepted.

Examples (use the specs for your own Class):

- `?grm main MainName` requests a main/alt link; `?grm main none` requests unlinking. DKP-bank is separate.
- `?grm profile Ret/Holy, 6.2k/4.3k (Eng, JC)` supplies two builds for a Paladin.
- `?grm profile MM, 5800` supplies a Hunter spec and GS.
- `?grm profile (Eng, JC)` supplies only the profession pair.
- `?profile clear` requests clearing manual fields; detected observations remain available.

Build 1 and Build 2 are neutral talent-group positions, not MS/OS. GS is reported manual GearScore; GLS is GearLensScore, and iLvl is average item level. A whisper accepts GS only: 1000-9999, for example 6200, 6.2k or 6200 GS. Use a decimal point; a comma separates components. Exact integer values remain exact in the request. Omitted components remain unchanged. A supplied single profession clears the second manual profession. Input is at most 100 bytes and the canonical Guild Note at most 31 bytes. Zero is not a clearing command.

Received means pending officer approval. Applying waits for operation completion/native note readback. Approved/rejected are final decisions; failed/review need officer attention. Officers use `/grm requests`; wait five seconds between requests. Help never performs approval or native note writes.


New field shortcuts: ?grm spec Fury, ?grm gs 6400, ?grm prof Eng JC. They submit a profile request for the named field only and cannot clear the whole profile. Combined fields: ?grm profile Fury 6400 (Eng, JC); specs and GS may be separated by a space or comma. Use values valid for your own Class. Bare ?grm spec and ?grm spec warrior/all show help; ?grm spec Fury submits a value. Structured GRM help has a title, choice rows, submission examples and result explanation. The full requested spec/profession list is sent automatically in multiple messages; explicit old page numbers still work.
