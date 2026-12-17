# Celeste Pack 1.0.0 — branche des sources communautaires

Mainteneur : **brg-2000**. Branche issue de [JanDeDobbeleer/waku-ports](https://github.com/JanDeDobbeleer/waku-ports), au commit `ab6a4970e87b80f33adb90730635ac0c210569e8`. Cible : Waku MSIX 0.13.4.0, Windows 11 x64. Il s’agit d’une personnalisation communautaire indépendante, pas d’un nouveau moteur Waku.

[English](README.md)

## Installation

Utiliser l’archive complète **Celeste-Pack-1.0.0.zip** sur la [page des releases](https://github.com/brg-2000/waku-ports/releases), dès sa publication. Empreinte SHA256 de l’archive validée :
`57C01EDD5B6553E05B5BBD99D6958AE915673C466A41E45CF093367F397CB835`.

Suivre le [guide d’installation](distribution/README.fr.md) dans l’archive extraite. Cette branche contient les sources correspondantes, pas une distribution prête à fonctionner : les exécutables et le XPI signé ne sont volontairement pas versionnés ici. Ne pas exécuter l’installateur depuis cette arborescence partielle. L’archive contient les exécutables testés, l’extension signée, les sources, les licences et la restauration.

## Organisation des sources

- [Port Celeste](../celeste) : les 36 fichiers ajoutés ou modifiés, dans leurs emplacements upstream.
- [Détecteur de plein écran](../celeste/tools/fullscreen/CelesteFullscreen.cs) (GPL-3.0).
- [Outil Wi-Fi](../celeste/tools/wifi) (code original MIT).
- [Passerelle MediaBridge](distribution/native/native-host) et [extension](distribution/extension/source) (MIT).
- [Installateur](distribution/Celeste-Pack.ps1), documentation et manifestes de la version, dans [distribution](distribution).

La documentation et les empreintes conservées dans `distribution/` décrivent le ZIP complet ; les chemins vers les binaires et vers `code/payload` s’entendent par rapport à ce ZIP. Les sources du port ne sont pas dupliquées. Les attributs Git préservent les octets des sources validées malgré les conversions habituelles de fins de ligne sous Windows.

[Historique](distribution/CHANGELOG.md) · [Validation](distribution/VALIDATION.md) · [Compilation](distribution/BUILD.md) · [Licences et crédits](distribution/THIRD-PARTY-NOTICES.md) · [Confidentialité](distribution/extension/PRIVACY.md)

Les licences et crédits d’origine sont conservés. Les composants Microsoft de l’exécutable Wi-Fi autonome conservent leurs conditions propres. Le moteur Waku n’est pas inclus.
