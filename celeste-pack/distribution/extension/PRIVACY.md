# Celeste Media Bridge — Privacy notice / Notice de confidentialité

Version 1.0.0 — 17 December 2026 / 17 décembre 2026

## Français

### Finalité et données

Cette extension indépendante destinée à Celeste sous Windows complète les métadonnées musicales disponibles dans le tableau de bord. Son seul accès aux sites web concerne https://www.deezer.com/ et https://deezer.com/. Elle lit le titre, le nom de l'artiste et le nom de l'album exposés par l'API Media Session des onglets Deezer. Le transfert révèle donc le contenu musical présent dans ces onglets. Elle ne transmet ni adresse d'une page visitée, ni identifiant de compte, ni cookie, ni mot de passe, ni historique de navigation, ni événement de clic ou de frappe.

### Transmission et stockage

Les métadonnées sont transmises à une application Windows locale (CelesteMediaBridge.exe) grâce au mécanisme Native Messaging. La synchronisation est automatique : à chaque changement détecté et, lorsque des morceaux sont présents, environ toutes les 30 secondes. La fermeture du dernier onglet Deezer déclenche normalement une mise à jour contenant une liste vide.

La passerelle remplace un fichier local situé dans %LOCALAPPDATA%\CelesteMediaBridge\metadata.json. Ce fichier contient la source des données, les métadonnées actuelles, la version du format et un horodatage. L'extension et sa passerelle ne transmettent pas les métadonnées à un serveur distant, ne contiennent pas de télémétrie et ne conservent pas d'historique des morceaux.

Celeste peut lire ce fichier pour compléter le nom de l'album. Celeste ignore les métadonnées expirées ou incompatibles (durée de validité d'environ 90 secondes). Le fichier lui-même peut subsister jusqu'à son remplacement ou sa suppression manuelle.

Le service de paroles de Celeste est une fonctionnalité distincte de l'extension et de sa passerelle : il peut interroger LRCLIB à partir des informations du morceau. Cette recherche peut donc impliquer une transmission de métadonnées musicales hors de l'appareil.

### Contrôle de l'utilisateur

L'extension nécessite l'autorisation d'accéder aux pages Deezer et de communiquer avec une application native. Les catégories déclarées dans son manifeste sont websiteContent et browsingActivity. L'utilisateur qui ne souhaite pas cette transmission peut refuser l'installation, désactiver l'extension ou la retirer. La désactivation ou la désinstallation arrête les futures synchronisations mais ne supprime pas automatiquement le fichier local ; après désactivation, il peut être effacé manuellement à l'emplacement indiqué.

Celeste Media Bridge n'est pas une extension officielle de Deezer ni de Mozilla.

## English

### Purpose and data

This independent extension for Celeste on Windows supplements music metadata shown in its dashboard. Its website access is limited to https://www.deezer.com/ and https://deezer.com/. It reads the track title, artist and album exposed by the Media Session API in Deezer tabs. The transfer therefore reveals the music content present in those tabs. It does not transmit visited page URLs, account identifiers, cookies, passwords, browsing history, clicks or keystrokes.

### Transfer and storage

Metadata is sent to a local Windows application (CelesteMediaBridge.exe) through Native Messaging. Synchronization is automatic: when a change is detected and, while tracks are present, approximately every 30 seconds. Closing the last Deezer tab normally results in an empty track list.

The native host replaces a local file at %LOCALAPPDATA%\CelesteMediaBridge\metadata.json. It contains the source, current metadata, schema version and timestamp. Neither the extension nor its native host sends metadata to a remote server, includes telemetry or maintains a listening history.

Celeste can read this file to supplement album information. It ignores expired or incompatible metadata (valid for approximately 90 seconds). The file itself may remain until replaced or manually deleted.

Celeste's lyrics lookup is separate from the extension and the native host: it can query LRCLIB using track information, which can involve transmitting music metadata outside the device.

### User control

The extension requires permission to access Deezer pages and communicate with a native application. It declares websiteContent and browsingActivity in its manifest. Users who do not want this transfer may decline installation, disable or remove the extension. Disabling or removing it stops future synchronization but does not automatically delete the local file; after disabling it, users can manually delete that file.

Celeste Media Bridge is not an official Deezer or Mozilla extension.
