[![laser](ressources/laser.png)](https://lipunila.sonaliwan.fr)
# Laser Lexis+ — guide d'utilisation

Laser Lexis+ pilote un graveur laser **GRBL 1.1**, et en particulier le **Woxcker S1** (zone de
travail 130 × 130 mm). Il réunit ce que l'on attend de LaserGRBL et de LightBurn pour un petit
laser à diode : dessin et importation, calques avec leurs réglages, gravure d'images tramées,
aperçu du trajet, cadrage, envoi au graveur avec suivi, pause et ajustements en direct,
console GRBL, réglages du contrôleur, bibliothèque de matériaux et matrice d'essai.

> [!DANGER] Sécurité laser
> Le faisceau d'un laser à diode brûle la rétine **instantanément**, même réfléchi.
> - Portez **toujours** les lunettes de protection adaptées (445–455 nm), vous et les personnes présentes.
> - Ne laissez **jamais** le graveur travailler sans surveillance : le bois, le carton et le papier s'enflamment.
> - Gardez un extincteur à portée et travaillez sur un support **ininflammable** (plaque métallique, carrelage).
> - Aérez ou aspirez : la fumée est irritante. Le **PVC, le vinyle, le simili-cuir et le polycarbonate** dégagent des gaz toxiques et corrosifs : ne les gravez pas.
> - Le bouton **■ Arrêt** du logiciel ne remplace pas l'interrupteur d'arrêt d'urgence de la machine.

---

## 1. Premier démarrage

1. Branchez le graveur au port USB et mettez-le sous tension.
2. Dans le cadre **Connexion** (à droite), choisissez le port puis **Connecter** :
   - Linux : `/dev/ttyUSB0` (ou `/dev/ttyACM0`). En cas de « permission refusée » :
     `sudo usermod -aG dialout $USER`, puis fermez et rouvrez votre session ;
   - Windows : `COM3`, `COM4`… (installez le pilote **CH340** si le port n'apparaît pas) ;
   - macOS : `/dev/cu.wchusbserial…` ou `/dev/cu.usbserial…`.
3. Débit : **115200 bauds** (valeur de GRBL 1.1). La bannière `Grbl 1.1…` s'affiche dans la
   *Console* ; les réglages `$$` sont lus automatiquement.
4. Sans graveur sous la main, choisissez **Machine virtuelle** : un GRBL simulé répond comme le
   vrai (tampon de 128 octets, mouvements en temps réel, alarmes, surcharges). Idéal pour
   apprendre et pour vérifier un travail.

Le bouton **↻** relit la liste des ports (après avoir branché le câble).

## 2. L'écran

| Zone | Rôle |
| --- | --- |
| Barre du haut | projets, importations (image, SVG, DXF, G-code), exemple, édition, annulation |
| Onglet **Conception** | planche à l'échelle (1 unité = 1 mm, grille de 10 mm), outils de dessin à gauche, calques et réglages à droite |
| Onglet **Aperçu du travail** | trajet réel du laser après « Générer », durée estimée, avertissements |
| Onglet **Console** | dialogue GRBL coloré, saisie de commandes, raccourcis `$$ $# $G $I $X ?` |
| Onglet **Réglages GRBL** | tous les réglages `$n` du contrôleur, avec leur description |
| Onglet **Matériaux** | bibliothèque de réglages (vitesse, puissance, passes, intervalle) |
| Onglet **Matrice d'essai** | grille de carrés pour trouver le bon couple vitesse / puissance |
| Onglet **Profil machine** | zone de travail, S maximal, origine, vitesses |
| Panneau de droite | connexion, état, déplacements, travail, ajustements pendant la gravure |

La position de la tête est montrée sur la planche par une **croix de repères** (lignes fines),
mise à jour pendant les déplacements et la gravure.

## 3. Concevoir

### Outils

| Outil | Usage |
| --- | --- |
| ↖ Sélection | choisir (clic, Maj+clic, rectangle), déplacer, redimensionner (Maj : proportions), tourner |
| ▭ Rectangle, ◯ Ellipse | tracer en glissant (Maj : carré, cercle) |
| ╱ Ligne | segment |
| ✎ Plume | chemin de Bézier : clic = point, glisser = courbe, double-clic = fin |
| T Texte | clic puis frappe ; Échap pour finir ; double-clic sur un texte pour le modifier |
| ◇ Nœuds | modifier les points d'un chemin |
| ▦ Grille, ⊹ Magnétisme | afficher la grille, aligner les tracés sur elle |

Barre du haut : **Dupliquer**, **Supprimer**, **Grouper / Dégrouper**, **Union** (fusionne des
formes en un contour), **Différence** (retire les formes du dessus de celle du dessous),
**Centrer** (sur la zone de travail), **↶ ↷** (annuler, rétablir), **Ajuster** (voir toute la zone).
Raccourcis : Suppr, flèches (Maj : ×10), Ctrl+C / V / D / Z / Y / G, Ctrl+molette pour zoomer.

### Position et taille

Le cadre **Position et taille** donne X, Y, largeur et hauteur de la sélection **en millimètres
machine** : X, Y désignent le coin bas-gauche, mesuré depuis l'origine (en bas à gauche pour le
Woxcker S1). Saisissez de nouvelles valeurs puis **Appliquer** (case *Proportions* : la hauteur
suit la largeur). C'est la façon précise de placer une pièce.

### Importer

| Format | Ce qui est importé |
| --- | --- |
| Image PNG, JPEG, BMP, GIF | placée dans le **calque Image** à 80 % de la zone, proportions gardées |
| SVG (Inkscape, Illustrator…) | rectangles, cercles, ellipses, lignes, polylignes, polygones, chemins, textes, images ; échelle d'après `width` et `viewBox` (mm, cm, in, pt ou px à 96 ppp) |
| DXF (ASCII) | LINE, LWPOLYLINE et POLYLINE (renflements compris), CIRCLE, ARC, ELLIPSE, SPLINE (approchée) ; unités `$INSUNITS` |
| G-code (.gcode, .nc, .gc…) | envoyé **tel quel** : aperçu, durée et zone sont calculés |

Un dessin plus grand que la zone de travail est réduit pour y tenir ; il est centré sur la planche.
Les dessins importés vont dans le calque choisi (ou dans le premier calque *Ligne* si le calque
choisi est un calque Image).

### Vectoriser une image ou un texte

**Vectoriser…** transforme la sélection (image, texte, formes) en **tracés** que le laser suit,
dans un calque en mode *Ligne* (le calque choisi s'il est en mode Ligne, sinon *Marquage*).
Sans sélection, le bouton propose d'abord d'importer une image. Deux modes :

| Mode | Résultat | Pour |
| --- | --- | --- |
| **Contours** | le bord des zones sombres (même vectorisation que Kaléido) | le **contour des lettres**, un logo, une silhouette, une découpe autour d'un dessin |
| **Traits** | l'**axe central** des traits, gravé en un seul passage | un dessin au trait, une signature, une écriture : un trait épais donne une seule ligne au lieu de deux contours ; un texte devient une écriture « au fil » |

La fenêtre montre l'analyse en noir et blanc et les tracés en rouge, avec leur nombre et la
longueur à graver. Réglages : **Résolution** (taille d'un pixel de l'analyse, 0,1 mm conseillé),
**Seuil** (gris au-dessous duquel un pixel fait partie d'un trait), **Lissage**, **Détail**
(bas : supprime les taches et les petites barbules ; haut : garde les petits détails),
**Inverser** (traits clairs sur fond sombre). **Original** : *Garder comme modèle* le range dans
le calque « Modèles », visible mais non gravé (décochez *Graver ce calque* pour l'inverse) ;
*Supprimer* ; ou *Garder* (gravé aussi, par exemple une image tramée et ses contours).
Les tracés créés sont groupés : déplacez-les, redimensionnez-les, réglez vitesse, puissance et
passes dans leur calque comme pour tout dessin.

### Projets

**Enregistrer…** écrit un fichier `.laser` (JSON) qui contient le dessin (en SVG, images
incorporées) et les réglages de tous les calques : il se rouvre tel quel sur un autre poste.
**Ouvrir…** accepte aussi directement images, SVG, DXF et G-code. **Exemple** charge un
dessous de verre de 80 mm qui utilise les quatre calques.

## 4. Les calques

Chaque forme appartient à un **calque** ; la couleur du contour montre lequel.
Les calques sont gravés **dans l'ordre de la liste** (▲ ▼ pour le changer) : gardez
les découpes en dernier, sinon la pièce découpée peut bouger avant la fin de la gravure.

- Cliquez une forme : son calque devient le calque choisi.
- Les formes dessinées vont dans le calque choisi.
- **Sélection → calque** déplace les formes choisies dans le calque choisi.
- **+** crée un calque, **−** le supprime (ses formes vont dans un autre calque).
- Décochez **Graver ce calque** pour le garder sur la planche sans le graver (repère, gabarit).
  Il apparaît alors entre parenthèses dans la liste.

### Modes

| Mode | Ce que fait le laser | Pour |
| --- | --- | --- |
| **Ligne** | suit les contours ; plusieurs passes possibles ; ordre optimisé | découpe, marquage de traits |
| **Remplissage** | balaie l'intérieur des formes, ligne après ligne | textes, logos, aplats |
| **Image** | balaie une image en niveaux de gris ou tramée | photos, dessins |

> [!NOTE]
> Les **textes** sont toujours gravés pleins. Placés dans un calque *Ligne*, ils sont gravés en
> remplissage à 0,1 mm avec la vitesse et la puissance du calque (un avertissement le signale).

### Réglages d'un calque

| Réglage | Rôle |
| --- | --- |
| Vitesse (mm/min) | vitesse de la tête pendant la gravure |
| Puissance (%) | puissance du laser ; 100 % = S maximal du profil ($30) |
| Puissance min. (%) | image en *niveaux de gris* : puissance donnée aux gris les plus clairs |
| Passes | nombre de répétitions (découpe d'un matériau épais) |
| Intervalle | écart entre deux lignes de balayage ; 0,1 mm (10 lignes/mm) convient à la plupart des gravures |
| Surcourse (mm) | élan laser éteint de part et d'autre de chaque ligne : bords nets malgré l'accélération |
| Saut des blancs (mm) | au-delà de cette longueur, une zone blanche est traversée en déplacement rapide |
| Laser | **M4 dynamique** (conseillé) : la puissance suit la vitesse réelle, les coins ne sont pas sur-brûlés ; **M3** : puissance constante |
| Bidirectionnel | grave à l'aller et au retour : deux fois plus rapide |
| Balayage croisé | ajoute un balayage à 90° : remplissage plus uniforme |
| Assistance d'air (M8) | allume la pompe d'air (si la machine en a une) pendant le calque |

### Images

| Tramage | Résultat |
| --- | --- |
| **Jarvis** (conseillé) | diffusion d'erreur douce, très bon rendu des photos |
| Floyd-Steinberg | diffusion d'erreur classique, grain fin |
| Stucki, Sierra | proches de Jarvis, légèrement plus nets |
| Atkinson | plus contrasté, clairs et sombres francs (ardoise, cuir) |
| Ordonné (Bayer) | motif régulier, sans « vers » de diffusion |
| Demi-ton | points en trame à 45°, aspect journal |
| Seuil | noir et blanc pur (dessins au trait, logos scannés) |
| Niveaux de gris | puissance variable point par point (bois clairs homogènes) |

Luminosité et contraste (−100 à 100), **gamma** (moins de 1 : éclaircit les tons moyens),
**netteté** et **inverser** (négatif, utile sur ardoise ou aluminium anodisé) se règlent par
calque. L'aperçu montre l'image exactement telle qu'elle sera gravée (un point = un pas
d'intervalle). Une image tournée sur la planche est gravée tournée.

## 5. Générer, vérifier, cadrer

1. **Générer / aperçu** calcule le G-code et ouvre l'onglet *Aperçu du travail* : contours dans
   la couleur de leur calque, images et remplissages tels qu'ils seront brûlés, nombre de
   lignes, **durée estimée**, zone occupée, longueurs de gravure et de déplacement.
   Les avertissements (texte en remplissage, image dans un calque non Image, dépassement de la
   zone…) s'affichent sous l'aperçu.
2. **Point de départ** (liste du cadre *Travail*) :
   - *Coordonnées absolues* : le travail est placé comme sur la planche, par rapport à l'origine machine ;
   - *Position actuelle = coin bas-gauche / centre / coin haut-gauche* : amenez la tête au-dessus
     de la pièce (flèches de déplacement), le travail part de là. Pratique pour graver sur un
     objet posé n'importe où.
3. **Cadrer** parcourt le rectangle du travail laser éteint ; **Cadrer 1 %** le parcourt avec un
   faisceau à peine visible pour voir où tombera la gravure. Recommencez en déplaçant la pièce
   jusqu'à ce que le cadre soit bien placé.
4. **Enregistrer le G-code…** écrit le travail dans un fichier (pour LaserGRBL, une carte SD…).

Le travail est recalculé automatiquement au démarrage si la planche a changé.

## 6. Graver

**▶ Démarrer** affiche un rappel de sécurité (une fois par session) puis un résumé (lignes,
durée, zone). Pendant la gravure :

- la jauge, le numéro de ligne, le temps écoulé et le **temps restant** se mettent à jour ;
- **❚❚ Pause** : maintien d'avance, la tête ralentit et s'arrête sans perdre sa position, le laser
  s'éteint ; **▶ Reprendre** repart exactement au même endroit ;
- **■ Arrêt** : maintien d'avance puis réinitialisation du contrôleur, laser éteint, la position
  reste juste (pas d'alarme) ;
- **Réinit.** (cadre *État*) : réinitialisation immédiate (Ctrl-X). Si la machine bougeait, GRBL
  passe en alarme 3 : faites **Déverrouiller** puis vérifiez la position ;
- **Ajustements pendant la gravure** : vitesse et puissance de −10 / −1 / +1 / +10 % (de 10 à
  200 %), retour à 100 %, rapides à 25, 50 ou 100 %. Ils agissent immédiatement, sans arrêter
  le travail, et ne modifient pas le fichier.

L'envoi suit le protocole de GRBL par **comptage de caractères** : jusqu'à 127 octets en attente
dans le tampon du contrôleur, ce qui permet de graver des images à pleine vitesse.

## 7. Déplacements, origine et mise au point

- Les flèches déplacent la tête du **pas** choisi (0,1 à 50 mm) à la vitesse choisie, par la
  commande `$J=` de GRBL : un déplacement hors de la zone est refusé, **Stop** l'interrompt.
- **⌂ 0,0** ramène la tête à l'origine de travail ; **Origine ici** fait de la position actuelle
  l'origine de travail (`G10 L20 P1 X0 Y0`).
- **Origine $H** lance le cycle d'origine des machines qui ont des fins de course (`$22=1`).
- **Tir laser (1 s)** allume le laser à faible puissance (1 à 20 %) pour la mise au point et le
  repérage. Faites la mise au point selon la notice du Woxcker S1 avant chaque travail.

## 8. Console et commandes GRBL utiles

Tapez une commande puis Entrée. Les réponses sont colorées : `ok` en vert (si « Afficher les ok »
est coché), erreurs et alarmes en rouge **avec leur explication en français**.

| Commande | Effet |
| --- | --- |
| `$$` | liste des réglages |
| `$#` | origines et décalages de travail |
| `$G` | état des modes G-code |
| `$I` | version et options du contrôleur |
| `$X` | sortir d'une alarme |
| `$H` | cycle d'origine |
| `?` | rapport d'état (position, vitesse, puissance) |
| `G0 X10 Y10` | aller en (10, 10) |
| `M5` | éteindre le laser |

« Arrêter le travail à la première erreur » interrompt la gravure dès qu'une ligne est refusée
(par défaut, l'erreur est comptée et le travail continue, comme LaserGRBL).

## 9. Réglages GRBL

L'onglet liste les réglages `$0` à `$132` avec leur unité et leur description. Double-clic (ou
**Modifier…**) pour changer une valeur ; **Sauvegarder dans un fichier…** garde une copie avant
toute modification.

| Réglage | Valeur conseillée pour un laser |
| --- | --- |
| `$32` mode laser | **1** : laser éteint pendant les G0, puissance proportionnelle à la vitesse en M4. Indispensable ; le bouton « Activer le mode laser » le règle |
| `$30` S maximal | valeur du contrôleur (souvent 1000). Le profil la reprend automatiquement à la lecture |
| `$31` S minimal | 0 |
| `$110`, `$111` vitesses maximales | celles du fabricant ; reportez-les dans la *vitesse des rapides* du profil pour des durées justes |
| `$130`, `$131` courses | 130 pour le Woxcker S1 |
| `$20` limites logicielles | seulement avec un cycle d'origine (`$22=1`) |

## 10. Matériaux et matrice d'essai

L'onglet **Matériaux** propose des points de départ (contreplaqué, bois massif, MDF, carton,
papier, cuir, liège, ardoise, aluminium anodisé, acrylique opaque…). Choisissez une ligne puis
**Appliquer au calque choisi** (ou double-clic). **Ajouter le calque choisi à la bibliothèque…**
enregistre vos propres réglages (fichier `.laser_lexis_materiaux.json` du dossier personnel).

> [!WARNING]
> Ces valeurs ne sont que des **points de départ** : la puissance réelle, la mise au point,
> l'essence du bois et son humidité changent tout. Faites une matrice d'essai sur une chute.

La **matrice d'essai** grave une grille de carrés : la vitesse varie de colonne en colonne, la
puissance de rangée en rangée (rangée 1 à l'avant). Réglez la grille, **Générer / aperçu**,
cadrez, **▶ Démarrer**. Repérez ensuite le carré le plus réussi, indiquez sa rangée et sa colonne
et **Appliquer au calque choisi** : sa vitesse et sa puissance vont dans le calque.

## 11. Profil machine

| Réglage | Woxcker S1 |
| --- | --- |
| Zone de travail | 130 × 130 mm |
| S maximal ($30) | 1000 par défaut, repris de `$30` à la connexion |
| Vitesse des rapides | 6000 mm/min (estimation des durées) |
| Vitesse de cadrage | 3000 mm/min |
| Origine | bas-gauche, Y vers le fond |
| Retour au départ | la tête revient au point de départ à la fin du travail |

Un autre graveur GRBL se pilote en changeant simplement ce profil.

## 12. Lancement et ligne de commande

Un double-clic sur l'exécutable lance l'application. Il est possible d'automatiser des
gravures en ligne de commande :

```
(laser.app/Contents/MacOS/)laser(.exe) [fichier] [--exemple] [--gcode=sortie.gcode] [--enregistrer=projet.laser] [--port=chemin]
```

- `fichier` : projet `.laser`, image, SVG, DXF ou G-code à ouvrir (chemin complet) ;
- `--exemple` : charge le dessous de verre d'exemple ;
- `--gcode=…` : génère le G-code puis quitte (conversion sans intervention) ;
- `--enregistrer=…` : enregistre le projet chargé ;
- `--port=…` : ajoute un port à la liste (adaptateur non reconnu, port virtuel).

Exemple : `laser /home/moi/logo.svg --gcode=/home/moi/logo.gcode`

## 13. Dépannage

| Symptôme | Cause probable et remède |
| --- | --- |
| Le port n'apparaît pas | câble de charge seulement, pilote CH340 absent (Windows), machine éteinte ; **↻** après branchement |
| « permission refusée » (Linux) | ajoutez-vous au groupe `dialout` puis rouvrez la session |
| « port utilisé par un autre programme » | fermez LaserGRBL, LightBurn, le moniteur série d'Arduino… |
| Aucune réponse du contrôleur | mauvais débit (115200), mauvais port, carte non alimentée |
| Le laser ne s'allume pas | `$32=1` et M4 : le laser ne brûle qu'en mouvement ; vérifiez `$30` et la puissance du calque ; capteur d'inclinaison |
| `error:9` | G-code verrouillé : la machine est en alarme → **Déverrouiller** |
| `error:15` | déplacement manuel hors de la zone de travail |
| `ALARM:2` | cible hors des limites logicielles : réduisez ou déplacez le dessin |
| `ALARM:3` | réinitialisation pendant un mouvement : **Déverrouiller**, refaites l'origine si besoin |
| Gravure trop claire / trop foncée | puissance, vitesse, mise au point ; matrice d'essai ; gamma et contraste pour les images |
| Bords de remplissage plus foncés | augmentez la **surcourse** (2 à 5 mm), gardez **M4 dynamique** |
| Lignes décalées en bidirectionnel | jeu mécanique : réduisez la vitesse ou décochez *Bidirectionnel* |
| Découpe incomplète | plus de passes, vitesse plus faible, assistance d'air, mise au point |
| Image « en escalier » | intervalle trop grand : 0,08 à 0,1 mm |

## 14. Ce que fait — et ne fait pas — Laser Lexis+

Connexion GRBL, console, réglages `$$`, déplacements, origine de
travail, cadrage (laser éteint ou faible), calques ligne / remplissage / image, passes,
intervalle, surcourse, bidirectionnel, balayage croisé, sauts des blancs, M3 / M4, assistance
d'air, tramages Jarvis / Floyd / Stucki / Atkinson / Sierra / ordonné / demi-ton / seuil /
niveaux de gris, réglages d'image, ordre de découpe optimisé (intérieurs d'abord), aperçu et
estimation, pause / reprise / arrêt propre, surcharges en direct, importation SVG / DXF / images /
G-code, vectorisation (contours ou axe des traits), export G-code, projets, bibliothèque de matériaux, matrice d'essai, machine virtuelle.

Vectorisation d'images et de textes : contours (lettres, logos) ou axe central des traits.

Pas encore : caméra, axe rotatif, décalage de trait (kerf) et ponts de découpe, imbrication
automatique, cycles de palpage.

## IMPORTANT
Le langage de programmation utilisé pour réaliser cette application est **Lexis+** (disponible pour Linux, macOS et Windows). Vous devez installer l'environnement de développement intégré (EDI / IDE) **[wdlexis+](https://github.com/lipunila-sonaliwan-fr/nim.wdlexis)** disponible sur GitHub pour pouvoir (re)compiler. Le dépôt de **wdlexis** comporte des versions prête à installer dans la section **[Releases](https://github.com/lipunila-sonaliwan-fr/nim.wdlexis/releases)**. La version minimale requise est **v2.2.4 wdlexis+ / atelier**.

## Licence

CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026

### Encore une chose !
Un p'tit geste qui peut - grandement - nous aider... \[La caféïne c'est important pour une équipe de neuro-atypiques : TSA, TDAH, TAG, HPI et/ou THPI (membres de **mensa.fr** et de **triplenine.org**).\]

[![Buy Me a Coffee](ressources/buymeacoffe-fre.png)](https://buymeacoffee.com/sonaliwan.fr)
