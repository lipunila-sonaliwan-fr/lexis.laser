```
   _._   
 o|- -|o This project is licensed under CC BY-NC-SA 4.0 international license.
  ( l )  http://sonaliwan.fr - SIRET 13033319800013
    =    Author: jean-marc "jihem" quere 2026          
```
> L'usage commercial n'est pas couvert par cette licence, contactez **metalab (at) sonaliwan.fr**.

[![laser](ressources/laser.png)](https://lipunila.sonaliwan.fr)
# Laser Lexis+ 1.1.0 — pilotage du graveur laser Woxcker S1 (GRBL 1.1)

Application Lexis+ qui dessine, prépare et pilote un graveur laser GRBL, à la manière de
[LaserGRBL](https://lasergrbl.com/usage/user-interface/). Elle est réglée pour le **Woxcker S1** (130 × 130 mm, USB, 115200
bauds, S0–S1000) et convient à tout graveur GRBL 1.1 en changeant le profil machine.

Le mode d'emploi complet est dans [`GUIDE.md`](GUIDE.md), affiché aussi dans l'onglet
**Aide** de l'application.

## Installer

Sous Linux, le compte doit appartenir au groupe `dialout` pour ouvrir `/dev/ttyUSB0` :
`sudo usermod -aG dialout $USER` puis rouvrir la session.

## Fichiers

| Fichier | Rôle |
| --- | --- |
| `principal.prg` | fenêtre : planche, outils, calques, panneau machine, aperçu, console, réglages GRBL, matériaux, matrice d'essai, profil, aide ; ligne de commande |
| `grbl.prg` | dialogue GRBL : connexion, envoi par comptage de caractères (tampon de 128 octets), commandes temps réel (pause, reprise, arrêt propre, surcharges, annulation de déplacement), lecture des états, erreurs et alarmes expliquées, réglages `$$` ; **machine virtuelle** GRBL (planificateur de 15 blocs, déplacements en temps réel, limites, alarmes) |
| `travail.prg` | génération du G-code : contours (ordre intérieurs d'abord, plus proche voisin, départ au sommet le plus proche, passes), balayages de remplissage et d'image (intervalle, surcourse, bidirectionnel, croisé, sauts des blancs, puissance variable), placement (absolu ou depuis la tête), cadrage, matrice d'essai, analyse d'un G-code existant (aperçu, durée, zone) |
| `import.prg` | projets `.laser`, importation d'images, de SVG (unités et `viewBox`), de DXF (LINE, LWPOLYLINE, POLYLINE avec renflements, CIRCLE, ARC, ELLIPSE, SPLINE) et de G-code |
| `vectorisation.prg` | **Vectoriser…** : la sélection (image, texte, formes) devient des tracés en mode Ligne — *Contours* (bord des zones sombres, vectorisation de Kaléido : contour des lettres, logos) ou *Traits* (axe central : squelettisation de Zhang-Suen, suivi des pixels, élagage des barbules, Douglas-Peucker) |
| `materiaux.json` | bibliothèque de départ (16 matériaux et opérations) |
| `exemples/motif.png` | image du dessous de verre d'exemple (bouton **Exemple**) |
| `GUIDE.md` | guide d'utilisation (onglet Aide) |

Réglages de l'utilisateur : `~/.laser_lexis.json` (profil, port, préférences) et
`~/.laser_lexis_materiaux.json` (bibliothèque modifiée).

## Essais réalisés

- Testé de bout en bout en virtuel et en réel (graveur Woxcker S1) : connexion, déplacements,
  repères de tête, génération, aperçu, démarrage, pause, reprise, arrêt propre sans alarme,
  réinitialisation (alarme 3 expliquée), cadrage, départ depuis la position de la tête,
  matériaux, matrice d'essai, réglages GRBL, profil, aide.
- Importations : SVG en mm et en px (réduit à la zone), DXF (carré, cercle, arc, polyligne à
  renflement), image PNG, G-code ; projet enregistré puis rouvert (même G-code).

Les valeurs de la bibliothèque de matériaux sont à confirmer par une matrice d'essai.

## Limites connues

Pas de caméra, d'axe rotatif, de décalage de trait (kerf) ni de ponts de découpe ; les textes
sont gravés pleins (pas de contours vectoriels des lettres) ; pas de vectorisation d'images.

## Licence

CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026

### Encore une chose !
Un p'tit geste qui peut - grandement - nous aider... \[La caféïne c'est important pour une équipe de neuro-atypiques : TSA, TDAH, TAG, HPI et/ou THPI (membres de **mensa.fr** et de **triplenine.org**).\]

[![Buy Me a Coffee](ressources/buymeacoffe-fre.png)](https://buymeacoffee.com/sonaliwan.fr)
