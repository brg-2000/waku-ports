# Celeste Pack 1.0.0 pour Waku

Personnalisations communautaires de Celeste pour Windows, maintenues par **brg-2000**.
Ce projet indépendant est basé sur [waku-ports](https://github.com/JanDeDobbeleer/waku-ports),
port de [Caelestia](https://github.com/caelestia-dots/shell), pour le moteur
[Waku](https://github.com/JanDeDobbeleer/waku). Il ne distribue pas le moteur Waku.

[English](README.md) · [Changements](CHANGELOG.md) · [Compilation](BUILD.md) ·
[Licences et crédits](THIRD-PARTY-NOTICES.md) · [Confidentialité MediaBridge](extension/PRIVACY.md)

## Fonctionnalités

- Traduction française et actions de sélection des couleurs, variantes et mode clair/sombre.
- Applications favorites dans la barre latérale : menus contextuels, regroupement et aperçus.
- Barre visible avec les fenêtres maximisées, masquage en véritable plein écran et révélation au survol.
- Agenda local et calendrier.
- Wi-Fi marche/arrêt et accès aux paramètres Windows depuis les commandes rapides.
- Recherche de paroles LRCLIB, synchronisation ou texte simple selon disponibilité.
- Extension MediaBridge facultative pour retrouver le nom des albums Deezer dans Zen.

## Compatibilité

- Windows 11 x64 (testé sur build 26300), Windows PowerShell 5.1 x64.
- Waku MSIX **0.13.4.0**, exigé par l'installateur.
- Port Celeste de waku-ports au commit exact
  `ab6a4970e87b80f33adb90730635ac0c210569e8`.
  Un port déjà personnalisé avec exactement les mêmes 36 fichiers est également accepté.
- L'exécutable Wi-Fi autonome inclut .NET 10.0.16 ; pas de SDK .NET à installer pour l'utiliser.
- Extension testée dans Zen ; sa version signée est compatible selon le manifeste Gecko (minimum 140).
  Les autres navigateurs ou versions de Waku n'ont pas tous été validés.

Les autres ports (Octalia, Nomarchy, etc.) ne sont pas pris en charge.
Une mise à jour de Waku ou du port peut rendre le pack incompatible. Ne pas forcer un conflit.

## Installation

1. Installer le moteur officiel Waku dans la version indiquée, depuis [ses releases](https://github.com/JanDeDobbeleer/waku/releases).
2. Obtenir la distribution de référence de waku-ports, par exemple dans un dossier **nouveau** :

   ```powershell
   git clone https://github.com/JanDeDobbeleer/waku-ports.git "$env:USERPROFILE\Documents\waku-ports"
   git -C "$env:USERPROFILE\Documents\waku-ports" checkout --detach ab6a4970e87b80f33adb90730635ac0c210569e8
   ```

   Suivre le README du port pour les prérequis, polices et démarrage initial. Si une installation
   existe, ne pas l'écraser : utiliser son chemin et commencer par le contrôle.
3. Extraire entièrement le pack dans un dossier séparé du port. Ne pas déplacer ses sous-dossiers.
   Dans une fenêtre Windows PowerShell ordinaire (sans droits administrateur), adapter les deux chemins :

   ```powershell
   $ports = "$env:USERPROFILE\Documents\waku-ports"
   $celeste = "$ports\celeste"
   $pack = "C:\chemin\Celeste-Pack-1.0.0"
   cd $pack
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\Celeste-Pack.ps1" -Action Check -CelesteRoot $celeste
   ```

   Le contrôle est en lecture seule. Attendre **CHECK OK**, 44 opérations, 12 documents vérifiés.
   En cas de conflit, arrêter et conserver les fichiers. Le pack ne modifie pas les stratégies
   d'exécution de Windows de façon permanente.
4. Sauvegarder le port, lire les licences dans `licenses/`, en particulier
   [les conditions Microsoft Windows SDK](licenses/windows-sdk/sdk_license.rtf).
   Le paramètre d'acceptation concerne uniquement ces composants Microsoft, pas la licence GPL de Celeste.
5. Fermer Waku et attendre l'arrêt de ses auxiliaires ; fermer complètement Zen et Firefox :

   ```powershell
   wakuc --config-home $celeste quit
   ```

   Après avoir lu les conditions Microsoft, **uniquement si vous les acceptez**, lancer :

   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$pack\Celeste-Pack.ps1" -Action Install -ApplyChanges -AcceptWindowsSdkLicense -CelesteRoot $celeste
   ```

   Si vous refusez, n'ajoutez pas ce paramètre : l'installation est bloquée. Les sources libres
   restent accessibles séparément. Aucun redémarrage ne doit être nécessaire après une erreur
   préalable au démarrage des écritures.
6. Redémarrer le port :

   ```powershell
   cd $ports
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\start.ps1" -Port celeste -Log
   ```

   La langue, les favoris, l'agenda et la palette existants sont conservés. Le pack fusionne
   uniquement `general.showOverFullscreen`, `bar.persistent` et `bar.showOnHover`.
   Son contenu traduit les libellés, mais n'impose pas une langue particulière.
7. Si vous souhaitez les albums Deezer, installez manuellement le XPI signé
   `extension/Celeste-Media-Bridge-1.0.0.xpi` (par le gestionnaire d'extensions de Zen).
   Ouvrez Deezer, puis vérifiez la passerelle dans le menu de l'extension. Ne modifiez
   pas le fichier XPI signé. Il n'est ni installé ni retiré automatiquement par le script.

## Utilisation

Le lanceur s'ouvre par Alt+Espace. Les commandes `>light` et `>dark` alternent les
modes clair et sombre (y compris Windows via l'action utilisée). Pour explorer les
palettes et variantes, utilisez `>scheme ` et `>variant ` (espace final). Le menu clic
droit de la barre permet d'épingler/désépingler les applications reconnues.
Le Wi-Fi nécessite une radio compatible et l'autorisation Windows correspondante.
Les paroles dépendent de la qualité des métadonnées et de la disponibilité de LRCLIB.
L'extension MediaBridge est facultative et ne couvre que Deezer dans le navigateur compatible.

## Désinstallation et restauration

Fermer Waku, Zen et Firefox comme ci-dessus. Dans PowerShell :

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$pack\Celeste-Pack.ps1" -Action Uninstall -ApplyChanges -CelesteRoot $celeste
```

Le script restaure les fichiers antérieurs, retire ses ajouts et restaure l'enregistrement
Native Messaging précédent. Il préserve les changements personnels de configuration effectués
après installation selon les règles de fusion des trois champs. Si un autre fichier géré ou le
registre a changé, il refuse plutôt que d'effacer vos modifications. Une installation
déjà personnalisée retrouve son état antérieur, et non une distribution neuve.
L'extension signée est à retirer manuellement si souhaité. Les agendas et métadonnées
locales ne sont pas supprimés. Aucune acceptation SDK n'est requise pour restaurer.

Un journal privé de restauration est conservé pendant l'installation dans
`%LOCALAPPDATA%\CelestePack\restore`. Ne le supprimez jamais manuellement.
En cas de journal incomplet, ne relancez pas aveuglément une installation : conservez les
sauvegardes et demandez de l'aide. Un pack actif par compte Windows ; le host natif est partagé.

## Confidentialité, licences et limites

Agenda et métadonnées MediaBridge sont stockés localement. Un flux calendrier distant
fourni par l'utilisateur peut être consulté ; la recherche de paroles envoie les informations
nécessaires du morceau à LRCLIB. Les journaux peuvent contenir des informations privées.
Ne publiez ni shell.json personnel, ni agendas, caches, métadonnées, sauvegardes ou journaux.
Le logiciel est fourni sans garantie ; voir les licences.

GPL-3.0 pour le port et l'installateur, MIT pour les outils indépendants CelesteWifi et
MediaBridge ; les bibliothèques Microsoft embarquées conservent leurs licences propres.
Voir [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) et les textes intégraux.

La version 1.0.0 a passé la dernière installation sous Windows et les 13 contrôles
fonctionnels sur la configuration testée. Voir VALIDATION.md pour le bilan et les limites.
Le manifeste interne du code conserve son identifiant RC1 et ses empreintes d'origine ;
cela ne change pas la version du pack.
