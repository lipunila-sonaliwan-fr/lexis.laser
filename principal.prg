&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& Laser Lexis+ : logiciel de pilotage du graveur laser Woxcker S1 (et de tout graveur GRBL 1.1)
&&
&&   principal.prg  fenêtre : planche de conception, calques, machine, aperçu, console,
&&                  réglages GRBL, bibliothèque de matériaux, matrice d'essai, profil, aide
&&   grbl.prg       dialogue GRBL (port série ou machine virtuelle), envoi, états, erreurs
&&   travail.prg    génération du G-code (ligne, remplissage, image), cadrage, matrice
&&   import.prg     importation SVG, DXF, images ; projets
&&   vectorisation.prg  image ou texte → tracés (contours, ou axe central des traits)
&&   GUIDE.md       guide d'utilisation (affiché dans l'onglet Aide)
&&
&& Le paquet « serie » (ports série) et les fonctions dessin.préparer, toile:contours et
&& toile:rendu font partie de wdlexis+ à partir de cette version.
&& La vectorisation (« Vectoriser… ») utilise aussi pub.vectoriser du paquet « publication »
&& (le même que Kaléido).

ui = paquet("interface")
APP_NOM = "Laser Lexis+ 1.1.0"
PALETTE = {"#000000", "#1d4ed8", "#dc2626", "#16a34a", "#ea580c", "#7c3aed", "#0891b2", "#be185d", "#854d0e", "#4b5563"}
MODES = {"Ligne", "Remplissage", "Image"}
TRAMAGES = {"jarvis", "floyd", "stucki", "atkinson", "sierra", "ordonne", "demiton", "seuil", "niveaux"}
TRAMAGES_NOMS = {"Jarvis (conseillé, photos)", "Floyd-Steinberg", "Stucki", "Atkinson (contrasté)", "Sierra", ;
                 "Ordonné (Bayer)", "Demi-ton (points)", "Seuil (noir et blanc)", "Niveaux de gris (puissance variable)"}
INTERVALLES = {0.05, 0.06, 0.08, 0.1, 0.12, 0.15, 0.2, 0.25, 0.3, 0.5}
GAMMAS = {0.5, 0.7, 0.85, 1, 1.2, 1.5, 2, 2.5}
PAS_JOG = {0.1, 0.5, 1, 5, 10, 50}
VIT_JOG = {300, 1000, 3000, 6000}
DEBITS = {115200, 57600, 38400, 19200, 9600, 230400}
PLACEMENTS = {"absolu", "courant_bg", "courant_centre", "courant_hg"}
PLACEMENTS_NOMS = {"Coordonnées absolues (origine machine)", "Position actuelle = coin bas-gauche", ;
                   "Position actuelle = centre", "Position actuelle = coin haut-gauche"}

GRBL_INIT()
PORT_EXTRA = ""
pour chaque arg_l dans systeme.args
  si commencepar(arg_l, "--port=")
    PORT_EXTRA = souschaine(arg_l, 8)
  finsi
suivant
DOSSIER_TEMP = fichier.joindre(fichier.dossiertemp(), "laser_lexis")
fichier.creerdossier(DOSSIER_TEMP)
NETTOYER_TEMP()
REG = LIRE_REGLAGES()
PROFIL = REG.profil
CALQUES = CALQUES_DEFAUT()
CALQUE_SEL = 1
JOB = nul                  && travail généré : {lignes, svg, temps, xmin…, alertes, nb, origine}
JOB_A_JOUR = faux          && la planche n'a pas changé depuis la génération
MAJ_UI = faux              && remplissage des champs par le programme : événements ignorés
TETE_ID = nul
PROJET = ""
MATERIAUX = LIRE_MATERIAUX()
TIC_N = 0
ACCORD_SECURITE = faux

&& ------------------------------------------------------------------------------ fenêtre
fen = ui.fenetre{titre = APP_NOM, largeur = 1560, hauteur = 960, disposition = "bordure", densite = "compacte"}
lbl_etat = fen:ajouter(ui.etiquette(""))
lbl_etat.ancrage = "bas"

&& barre d'outils
bo = fen:ajouter(ui.rangee())
bo.ancrage = "haut"
bo.espacement = 2
OUTIL_BOUTON(bo, "Nouveau", @NOUVEAU_PROJET, "Planche vide (les calques sont conservés)")
OUTIL_BOUTON(bo, "Ouvrir…", @OUVRIR_PROJET, "Ouvrir un projet Laser Lexis+ (.laser)")
OUTIL_BOUTON(bo, "Enregistrer…", @ENREGISTRER_PROJET, "Enregistrer le projet : dessin, images et réglages des calques")
OUTIL_BOUTON(bo, "│", nul, "")
OUTIL_BOUTON(bo, "Image…", @IMPORTER_IMAGE, "Importer une image (PNG, JPEG, BMP, GIF) dans le calque Image")
OUTIL_BOUTON(bo, "SVG…", @IMPORTER_SVG, "Importer un dessin vectoriel SVG (Inkscape, Illustrator…)")
OUTIL_BOUTON(bo, "DXF…", @IMPORTER_DXF, "Importer un plan DXF (lignes, polylignes, cercles, arcs)")
OUTIL_BOUTON(bo, "Vectoriser…", @VECTORISER, "Convertir la sélection (image, texte) en tracés pour la gravure en ligne : contours des lettres, ou traits d'un dessin")
OUTIL_BOUTON(bo, "G-code…", @OUVRIR_GCODE, "Ouvrir un fichier G-code existant pour l'envoyer tel quel")
OUTIL_BOUTON(bo, "Exemple", @EXEMPLE, "Dessous de verre d'exemple : découpe, marquage, texte et image")
OUTIL_BOUTON(bo, "│", nul, "")
OUTIL_BOUTON(bo, "Dupliquer", @ACT_DUPLIQUER, "Dupliquer la sélection")
OUTIL_BOUTON(bo, "Supprimer", @ACT_SUPPRIMER, "Supprimer la sélection")
OUTIL_BOUTON(bo, "Grouper", @ACT_GROUPER, "Grouper la sélection")
OUTIL_BOUTON(bo, "Dégrouper", @ACT_DEGROUPER, "Dégrouper")
OUTIL_BOUTON(bo, "Union", @ACT_UNION, "Fusionner les formes choisies en un seul contour")
OUTIL_BOUTON(bo, "Différence", @ACT_DIFFERENCE, "Retirer les formes du dessus de celle du dessous")
OUTIL_BOUTON(bo, "Centrer", @POSITION_CENTRER, "Centrer la sélection sur la zone de travail")
OUTIL_BOUTON(bo, "│", nul, "")
OUTIL_BOUTON(bo, "↶", @ACT_ANNULER, "Annuler (Ctrl+Z)")
OUTIL_BOUTON(bo, "↷", @ACT_RETABLIR, "Rétablir (Ctrl+Y)")
OUTIL_BOUTON(bo, "⤢ Ajuster", @ACT_AJUSTER, "Voir toute la zone de travail")
OUTIL_BOUTON(bo, "À propos", @ACT_APROPOS, "À propos de Laser Lexis+")

&& panneau machine (à droite)
pm = fen:ajouter(ui.panneau{disposition = "vertical", defilement = "vertical"})
pm.ancrage = "droite"
pm.largeurfixe = 372

cco = pm:ajouter(ui.cadre("Connexion"))
rco = cco:ajouter(ui.rangee())
rco.marge = 0
rco.espacement = 4
c_port = rco:ajouter(ui.combo("—"))
c_port.poids = 1
b_ports = rco:ajouter(ui.bouton("↻", {plat = vrai}))
b_ports.surclic = @PORTS_RAFRAICHIR
b_ports.infobulle = "Relire la liste des ports"
rco2 = cco:ajouter(ui.rangee())
rco2.marge = 0
rco2.espacement = 4
c_debit = rco2:ajouter(ui.combo("115200 bauds", "57600 bauds", "38400 bauds", "19200 bauds", "9600 bauds", "230400 bauds"))
c_debit.largeurfixe = 130
c_debit:selectionner(REG.debit_idx ou 1)
b_connecter = rco2:ajouter(ui.bouton("Connecter", {defaut = vrai}))
b_connecter.poids = 1
b_connecter.surclic = @CONNECTER

cet = pm:ajouter(ui.cadre("État de la machine"))
lbl_mach = cet:ajouter(ui.etiquette("Déconnecté"))
lbl_mach.couleur = "#6B7280"
lbl_pos = cet:ajouter(ui.etiquette("X —   Y —"))
lbl_pos2 = cet:ajouter(ui.etiquette(""))
lbl_pos2.couleur = "#6B7280"
lbl_alarme = cet:ajouter(ui.etiquette(""))
lbl_alarme.couleur = "#B91C1C"
ret = cet:ajouter(ui.rangee())
ret.marge = 0
ret.espacement = 4
b_deverr = ret:ajouter(ui.bouton("Déverrouiller"))
b_deverr.surclic = @DEVERROUILLER
b_deverr.infobulle = "$X : sort de l'alarme (vérifiez la position de la tête)"
b_home = ret:ajouter(ui.bouton("Origine $H"))
b_home.surclic = @ORIGINE_MACHINE
b_home.infobulle = "Cycle d'origine (nécessite des fins de course et $22=1)"
b_reset = ret:ajouter(ui.bouton("Réinit."))
b_reset.surclic = @REINITIALISER
b_reset.infobulle = "Réinitialisation logicielle (Ctrl-X)"

cjo = pm:ajouter(ui.cadre("Déplacements"))
gjo = cjo:ajouter(ui.conteneur("grille", 3))
gjo.marge = 0
gjo.espacement = 3
JOG_BOUTON(gjo, "↖", -1, 1)
JOG_BOUTON(gjo, "↑", 0, 1)
JOG_BOUTON(gjo, "↗", 1, 1)
JOG_BOUTON(gjo, "←", -1, 0)
b_jog_origine = gjo:ajouter(ui.bouton("⌂ 0,0"))
b_jog_origine.surclic = @ALLER_ORIGINE
b_jog_origine.infobulle = "Aller à l'origine de travail (X0 Y0)"
JOG_BOUTON(gjo, "→", 1, 0)
JOG_BOUTON(gjo, "↙", -1, -1)
JOG_BOUTON(gjo, "↓", 0, -1)
JOG_BOUTON(gjo, "↘", 1, -1)
rjo = cjo:ajouter(ui.rangee())
rjo.marge = 0
rjo.espacement = 4
ljo = rjo:ajouter(ui.etiquette("Pas"))
c_pas = rjo:ajouter(ui.combo("0,1 mm", "0,5 mm", "1 mm", "5 mm", "10 mm", "50 mm"))
c_pas:selectionner(REG.pas_jog ou 4)
c_pas.poids = 1
ljo2 = rjo:ajouter(ui.etiquette("Vitesse"))
c_vjog = rjo:ajouter(ui.combo("300", "1000", "3000", "6000"))
c_vjog:selectionner(REG.vit_jog ou 3)
c_vjog.largeurfixe = 80
rjo2 = cjo:ajouter(ui.rangee())
rjo2.marge = 0
rjo2.espacement = 4
b_origine_ici = rjo2:ajouter(ui.bouton("Origine ici"))
b_origine_ici.surclic = @ORIGINE_ICI
b_origine_ici.infobulle = "La position actuelle de la tête devient X0 Y0 (G10 L20 P1)"
b_stop_jog = rjo2:ajouter(ui.bouton("Stop"))
b_stop_jog.surclic = @JOG_STOP
b_stop_jog.infobulle = "Arrête un déplacement manuel en cours (0x85)"
rjo3 = cjo:ajouter(ui.rangee())
rjo3.marge = 0
rjo3.espacement = 4
b_tir = rjo3:ajouter(ui.bouton("Tir laser (1 s)"))
b_tir.surclic = @TIR_LASER
b_tir.infobulle = "Allume le laser à faible puissance une seconde : mise au point et repérage. Lunettes obligatoires."
c_tir = rjo3:ajouter(ui.compteur())
c_tir.min = 1
c_tir.max = 20
c_tir.num = 1
c_tir.largeurfixe = 70
ltir = rjo3:ajouter(ui.etiquette("% puissance"))

ctr = pm:ajouter(ui.cadre("Travail"))
c_placement = ctr:ajouter(ui.combo(PLACEMENTS_NOMS))
c_placement:selectionner(REG.placement ou 1)
c_placement.infobulle = "Où le travail est placé : comme sur la planche (origine machine), ou à partir de la position actuelle de la tête"
c_placement.surselection = @INVALIDER_JOB
rtr = ctr:ajouter(ui.rangee())
rtr.marge = 0
rtr.espacement = 4
b_generer = rtr:ajouter(ui.bouton("Générer / aperçu"))
b_generer.poids = 1
b_generer.surclic = @GENERER
b_cadrer = rtr:ajouter(ui.bouton("Cadrer"))
b_cadrer.surclic = @CADRER
b_cadrer.infobulle = "Parcourt le rectangle du travail, laser éteint"
b_cadrer_l = rtr:ajouter(ui.bouton("Cadrer 1 %"))
b_cadrer_l.surclic = @CADRER_LASER
b_cadrer_l.infobulle = "Parcourt le rectangle du travail avec le laser à 1 % (trace visible, sans brûler)"
rtr2 = ctr:ajouter(ui.rangee())
rtr2.marge = 0
rtr2.espacement = 4
b_demarrer = rtr2:ajouter(ui.bouton("▶ Démarrer"))
b_demarrer.poids = 1
b_demarrer.surclic = @DEMARRER
b_pause = rtr2:ajouter(ui.bouton("❚❚ Pause"))
b_pause.surclic = @PAUSE_REPRISE
b_arret = rtr2:ajouter(ui.bouton("■ Arrêt"))
b_arret.surclic = @ARRET
j_prog = ctr:ajouter(ui.jauge())
j_prog.max = 1000
lbl_prog = ctr:ajouter(ui.etiquette("Aucun travail."))
lbl_temps = ctr:ajouter(ui.etiquette(""))
lbl_temps.couleur = "#6B7280"
b_exporter = ctr:ajouter(ui.bouton("Enregistrer le G-code…"))
b_exporter.surclic = @EXPORTER_GCODE

cov = pm:ajouter(ui.cadre("Ajustements pendant la gravure"))
lbl_ov = cov:ajouter(ui.etiquette("Vitesse 100 %   Puissance 100 %   Rapides 100 %"))
LIGNE_SURCHARGE(cov, "Vitesse", "f")
LIGNE_SURCHARGE(cov, "Puissance", "s")
ror = cov:ajouter(ui.rangee())
ror.marge = 0
ror.espacement = 4
lor = ror:ajouter(ui.etiquette("Rapides"))
lor.largeurfixe = 80
SURCH_BOUTON(ror, "25 %", "r", "25")
SURCH_BOUTON(ror, "50 %", "r", "50")
SURCH_BOUTON(ror, "100 %", "r", "100")

&& onglets centraux
onglets = fen:ajouter(ui.onglets())
onglets.ancrage = "centre"

&& ------------------------------------------------------------ page « Conception »
pc = onglets:ajouterpage("Conception", "horizontal")
bv = pc:ajouter(ui.colonne())
bv.largeurfixe = 124
bv.espacement = 2
OUTIL_BOUTON(bv, "↖ Sélection", @OUTIL_SELECTION, "Choisir, déplacer, redimensionner, tourner")
OUTIL_BOUTON(bv, "▭ Rectangle", @OUTIL_RECTANGLE, "Dessiner un rectangle")
OUTIL_BOUTON(bv, "◯ Ellipse", @OUTIL_ELLIPSE, "Dessiner une ellipse ou un cercle (Maj)")
OUTIL_BOUTON(bv, "╱ Ligne", @OUTIL_LIGNE, "Tracer un segment")
OUTIL_BOUTON(bv, "✎ Plume", @OUTIL_PLUME, "Courbes de Bézier (double-clic pour finir)")
OUTIL_BOUTON(bv, "T Texte", @OUTIL_TEXTE, "Écrire un texte (gravé en remplissage)")
OUTIL_BOUTON(bv, "◇ Nœuds", @OUTIL_NOEUDS, "Modifier les nœuds d'un chemin")
OUTIL_BOUTON(bv, "│", nul, "")
OUTIL_BOUTON(bv, "▦ Grille", @ACT_GRILLE, "Afficher ou masquer la grille de 10 mm")
OUTIL_BOUTON(bv, "⊹ Magnétisme", @ACT_MAGNETISME, "Aligner sur la grille en dessinant")
toile = pc:ajouter(ui.toile{mode = "edition", grille = vrai, magnetisme = vrai, taillegrille = 10})
toile.poids = 1
pcd = pc:ajouter(ui.panneau{disposition = "vertical", defilement = "vertical"})
pcd.largeurfixe = 340

ccl = pcd:ajouter(ui.cadre("Calques"))
t_calques = ccl:ajouter(ui.tableau())
t_calques:ajoutercolonne("Calque", 112)
t_calques:ajoutercolonne("Mode", 92)
t_calques:ajoutercolonne("Vit.", 64, "droite")
t_calques:ajoutercolonne("%", 56, "droite")
t_calques.hauteurfixe = 150
t_calques.sursélection = @CALQUE_CHOISI
rcl = ccl:ajouter(ui.rangee())
rcl.marge = 0
rcl.espacement = 3
b_cl_nouveau = rcl:ajouter(ui.bouton("+", {plat = vrai}))
b_cl_nouveau.surclic = @CALQUE_NOUVEAU
b_cl_nouveau.infobulle = "Nouveau calque"
b_cl_suppr = rcl:ajouter(ui.bouton("−", {plat = vrai}))
b_cl_suppr.surclic = @CALQUE_SUPPRIMER
b_cl_suppr.infobulle = "Supprimer le calque (ses formes vont dans le premier calque)"
b_cl_haut = rcl:ajouter(ui.bouton("▲", {plat = vrai}))
b_cl_haut.surclic = @CALQUE_MONTER
b_cl_haut.infobulle = "Graver ce calque plus tôt"
b_cl_bas = rcl:ajouter(ui.bouton("▼", {plat = vrai}))
b_cl_bas.surclic = @CALQUE_DESCENDRE
b_cl_bas.infobulle = "Graver ce calque plus tard"
b_cl_affecter = rcl:ajouter(ui.bouton("Sélection → calque"))
b_cl_affecter.poids = 1
b_cl_affecter.surclic = @CALQUE_AFFECTER
b_cl_affecter.infobulle = "Place les formes choisies dans ce calque"

cpa = pcd:ajouter(ui.cadre("Réglages du calque"))
s_cl_nom = LIGNE(cpa, "Nom", ui.saisie(""))
c_cl_mode = LIGNE(cpa, "Mode", ui.combo(MODES))
c_cl_vit = LIGNE(cpa, "Vitesse (mm/min)", ui.compteur())
c_cl_vit.min = 10
c_cl_vit.max = 10000
c_cl_pui = LIGNE(cpa, "Puissance (%)", ui.compteur())
c_cl_pui.min = 0
c_cl_pui.max = 100
c_cl_pmin = LIGNE(cpa, "Puissance min. (%)", ui.compteur())
c_cl_pmin.min = 0
c_cl_pmin.max = 100
c_cl_pmin.infobulle = "Image en niveaux de gris : puissance des gris les plus clairs"
c_cl_passes = LIGNE(cpa, "Passes", ui.compteur())
c_cl_passes.min = 1
c_cl_passes.max = 50
c_cl_int = LIGNE(cpa, "Intervalle", ui.combo("0,05 mm (20 l/mm)", "0,06 mm", "0,08 mm (12,5 l/mm)", "0,1 mm (10 l/mm)", ;
                                           "0,12 mm", "0,15 mm", "0,2 mm (5 l/mm)", "0,25 mm", "0,3 mm", "0,5 mm"))
c_cl_int.infobulle = "Écart entre deux lignes de balayage (remplissage, image) ; le point d'un laser à diode mesure environ 0,1 mm"
c_cl_sur = LIGNE(cpa, "Surcourse (mm)", ui.compteur())
c_cl_sur.min = 0
c_cl_sur.max = 20
c_cl_sur.infobulle = "Élan laser éteint de part et d'autre de chaque ligne : bords nets malgré l'accélération"
c_cl_saut = LIGNE(cpa, "Saut des blancs (mm)", ui.compteur())
c_cl_saut.min = 0
c_cl_saut.max = 100
c_cl_saut.infobulle = "Au-delà de cette longueur, un blanc est traversé en déplacement rapide (0 : jamais)"
c_cl_laser = LIGNE(cpa, "Laser", ui.combo("M4 dynamique (conseillé)", "M3 constant"))
c_cl_laser.infobulle = "M4 : puissance proportionnelle à la vitesse réelle (coins non brûlés) ; M3 : puissance fixe"
k_cl_opts = cpa:ajouter(ui.cases("Graver ce calque", "Bidirectionnel", "Balayage croisé (2ᵉ passe à 90°)", "Assistance d'air (M8)"))
lsep = cpa:ajouter(ui.etiquette("Image"))
lsep.couleur = "#6B7280"
c_cl_tram = LIGNE(cpa, "Tramage", ui.combo(TRAMAGES_NOMS))
c_cl_lum = LIGNE(cpa, "Luminosité", ui.curseur())
c_cl_lum.min = -100
c_cl_lum.max = 100
c_cl_con = LIGNE(cpa, "Contraste", ui.curseur())
c_cl_con.min = -100
c_cl_con.max = 100
c_cl_gam = LIGNE(cpa, "Gamma", ui.combo("0,5", "0,7", "0,85", "1 (neutre)", "1,2", "1,5", "2", "2,5"))
c_cl_net = LIGNE(cpa, "Netteté", ui.curseur())
c_cl_net.min = 0
c_cl_net.max = 200
k_cl_inv = cpa:ajouter(ui.cases("Inverser (négatif)"))
b_cl_mat = cpa:ajouter(ui.bouton("Choisir un matériau…"))
b_cl_mat.surclic = @ALLER_MATERIAUX

cpo = pcd:ajouter(ui.cadre("Position et taille (mm)"))
rpo = cpo:ajouter(ui.conteneur("grille", 4))
rpo.marge = 0
rpo.espacement = 3
lpx = rpo:ajouter(ui.etiquette("X"))
s_px = rpo:ajouter(ui.saisie(""))
lpy = rpo:ajouter(ui.etiquette("Y"))
s_py = rpo:ajouter(ui.saisie(""))
lpl = rpo:ajouter(ui.etiquette("Larg."))
s_pl = rpo:ajouter(ui.saisie(""))
lph = rpo:ajouter(ui.etiquette("Haut."))
s_ph = rpo:ajouter(ui.saisie(""))
rpo2 = cpo:ajouter(ui.rangee())
rpo2.marge = 0
rpo2.espacement = 3
k_prop = rpo2:ajouter(ui.cases("Proportions"))
k_prop:cocher(1, vrai)
b_po_app = rpo2:ajouter(ui.bouton("Appliquer"))
b_po_app.surclic = @POSITION_APPLIQUER
b_po_centrer = rpo2:ajouter(ui.bouton("Centrer"))
b_po_centrer.surclic = @POSITION_CENTRER
b_po_centrer.infobulle = "Centre la sélection sur la zone de travail"
lbl_sel = cpo:ajouter(ui.etiquette("Aucune sélection."))
lbl_sel.couleur = "#6B7280"
lpo = cpo:ajouter(ui.etiquette("X, Y : coin bas-gauche, depuis l'origine machine."))
lpo.couleur = "#6B7280"

&& ---------------------------------------------------------------- page « Aperçu »
pa = onglets:ajouterpage("Aperçu du travail")
lbl_apercu = pa:ajouter(ui.etiquette("Générez le travail (bouton « Générer / aperçu ») pour voir le trajet du laser."))
apercu = pa:ajouter(ui.toile{mode = "lecture"})
apercu.poids = 1
t_alertes = pa:ajouter(ui.liste())
t_alertes.hauteurfixe = 90

&& --------------------------------------------------------------- page « Console »
pco = onglets:ajouterpage("Console")
journal_ui = pco:ajouter(ui.journal())
journal_ui.poids = 1
rcs = pco:ajouter(ui.rangee())
rcs.espacement = 4
s_cmd = rcs:ajouter(ui.saisie{indication = "Commande G-code ou $ (Entrée pour envoyer)"})
s_cmd.poids = 1
s_cmd.survalidation = @CONSOLE_ENVOYER
b_cmd = rcs:ajouter(ui.bouton("Envoyer"))
b_cmd.surclic = @CONSOLE_ENVOYER
pour chaque cm dans {"$$", "$#", "$G", "$I", "$X", "?"}
  locale bq = rcs:ajouter(ui.bouton(cm, {plat = vrai}))
  bq.surclic = @CONSOLE_RAPIDE
suivant
rcs2 = pco:ajouter(ui.rangee())
rcs2.espacement = 8
k_console = rcs2:ajouter(ui.cases("Afficher les « ok »", "Arrêter le travail à la première erreur"))
k_console.surchangement = @CONSOLE_OPTIONS
b_vider_j = rcs2:ajouter(ui.bouton("Vider"))
b_vider_j.surclic = @CONSOLE_VIDER
HISTORIQUE = {}

&& --------------------------------------------------------- page « Réglages GRBL »
pg = onglets:ajouterpage("Réglages GRBL")
lg = pg:ajouter(ui.etiquette(COUPER("Réglages enregistrés dans le contrôleur (EEPROM). Modifiez-les avec prudence : notez les valeurs d'origine. " + ;
                                   "Pour un graveur laser : $32=1 (mode laser), $30 = S maximal utilisé par les calques (souvent 1000).", 140)))
lg.couleur = "#374151"
t_reglages = pg:ajouter(ui.tableau())
t_reglages:ajoutercolonne("Réglage", 70)
t_reglages:ajoutercolonne("Valeur", 100, "droite")
t_reglages:ajoutercolonne("Unité", 80)
t_reglages:ajoutercolonne("Description", 600)
t_reglages.poids = 1
t_reglages.surdoubleclic = @REGLAGE_MODIFIER
rrg = pg:ajouter(ui.rangee())
rrg.espacement = 4
b_rg_lire = rrg:ajouter(ui.bouton("Relire ($$)"))
b_rg_lire.surclic = @REGLAGES_RELIRE
b_rg_mod = rrg:ajouter(ui.bouton("Modifier…"))
b_rg_mod.surclic = @REGLAGE_MODIFIER
b_rg_exp = rrg:ajouter(ui.bouton("Sauvegarder dans un fichier…"))
b_rg_exp.surclic = @REGLAGES_EXPORTER
b_rg_laser = rrg:ajouter(ui.bouton("Activer le mode laser ($32=1)"))
b_rg_laser.surclic = @REGLAGE_MODE_LASER
lbl_rg = rrg:ajouter(ui.etiquette(""))
lbl_rg.poids = 1

&& ------------------------------------------------------------- page « Matériaux »
pmt = onglets:ajouterpage("Matériaux")
lmt = pmt:ajouter(ui.etiquette(COUPER("Points de départ pour un laser à diode de quelques watts (Woxcker S1). Chaque machine, chaque bois et chaque " + ;
                                     "mise au point diffèrent : faites une matrice d'essai sur une chute avant un travail important.", 140)))
lmt.couleur = "#374151"
t_mat = pmt:ajouter(ui.tableau())
t_mat:ajoutercolonne("Matériau", 220)
t_mat:ajoutercolonne("Épaisseur", 80, "droite")
t_mat:ajoutercolonne("Opération", 150)
t_mat:ajoutercolonne("Mode", 100)
t_mat:ajoutercolonne("mm/min", 70, "droite")
t_mat:ajoutercolonne("Puissance", 80, "droite")
t_mat:ajoutercolonne("Passes", 60, "droite")
t_mat:ajoutercolonne("Intervalle", 80, "droite")
t_mat:ajoutercolonne("Remarque", 300)
t_mat.poids = 1
t_mat.surdoubleclic = @MATERIAU_APPLIQUER
rmt = pmt:ajouter(ui.rangee())
rmt.espacement = 4
b_mt_app = rmt:ajouter(ui.bouton("Appliquer au calque choisi", {defaut = vrai}))
b_mt_app.surclic = @MATERIAU_APPLIQUER
b_mt_aj = rmt:ajouter(ui.bouton("Ajouter le calque choisi à la bibliothèque…"))
b_mt_aj.surclic = @MATERIAU_AJOUTER
b_mt_sup = rmt:ajouter(ui.bouton("Supprimer"))
b_mt_sup.surclic = @MATERIAU_SUPPRIMER
lbl_mt = rmt:ajouter(ui.etiquette(""))
lbl_mt.poids = 1

&& ------------------------------------------------------- page « Matrice d'essai »
pme = onglets:ajouterpage("Matrice d'essai")
lme = pme:ajouter(ui.etiquette(COUPER("Grave une grille de petits carrés : la vitesse varie de colonne en colonne, la puissance de rangée en rangée. " + ;
                                     "Choisissez ensuite le carré le plus réussi : ses réglages vont dans un calque.", 140)))
lme.couleur = "#374151"
rme = pme:ajouter(ui.rangee())
rme.espacement = 8
cme1 = rme:ajouter(ui.cadre("Grille"))
cme1.poids = 1
c_me_col = LIGNE(cme1, "Colonnes (vitesses)", ui.compteur())
c_me_col.min = 1
c_me_col.max = 12
c_me_col.num = 5
c_me_rang = LIGNE(cme1, "Rangées (puissances)", ui.compteur())
c_me_rang.min = 1
c_me_rang.max = 12
c_me_rang.num = 5
c_me_vmin = LIGNE(cme1, "Vitesse min. (mm/min)", ui.compteur())
c_me_vmin.min = 10
c_me_vmin.max = 10000
c_me_vmin.num = 500
c_me_vmax = LIGNE(cme1, "Vitesse max. (mm/min)", ui.compteur())
c_me_vmax.min = 10
c_me_vmax.max = 10000
c_me_vmax.num = 3000
c_me_pmin = LIGNE(cme1, "Puissance min. (%)", ui.compteur())
c_me_pmin.min = 1
c_me_pmin.max = 100
c_me_pmin.num = 20
c_me_pmax = LIGNE(cme1, "Puissance max. (%)", ui.compteur())
c_me_pmax.min = 1
c_me_pmax.max = 100
c_me_pmax.num = 100
cme2 = rme:ajouter(ui.cadre("Carrés"))
cme2.poids = 1
c_me_mode = LIGNE(cme2, "Mode", ui.combo("Remplissage", "Ligne"))
c_me_cote = LIGNE(cme2, "Côté (mm)", ui.compteur())
c_me_cote.min = 2
c_me_cote.max = 30
c_me_cote.num = 6
c_me_ecart = LIGNE(cme2, "Écart (mm)", ui.compteur())
c_me_ecart.min = 0
c_me_ecart.max = 20
c_me_ecart.num = 2
c_me_int = LIGNE(cme2, "Intervalle", ui.combo("0,05 mm", "0,06 mm", "0,08 mm", "0,1 mm", "0,12 mm", "0,15 mm", "0,2 mm", "0,25 mm", "0,3 mm", "0,5 mm"))
c_me_int:selectionner(4)
c_me_x = LIGNE(cme2, "Origine X (mm)", ui.compteur())
c_me_x.min = 0
c_me_x.max = 500
c_me_x.num = 10
c_me_y = LIGNE(cme2, "Origine Y (mm)", ui.compteur())
c_me_y.min = 0
c_me_y.max = 500
c_me_y.num = 10
rme2 = pme:ajouter(ui.rangee())
rme2.espacement = 4
b_me_ap = rme2:ajouter(ui.bouton("Générer / aperçu"))
b_me_ap.surclic = @MATRICE_GENERER
lbl_me = rme2:ajouter(ui.etiquette(""))
lbl_me.poids = 1
rme3 = pme:ajouter(ui.rangee())
rme3.espacement = 4
lme3 = rme3:ajouter(ui.etiquette("Carré réussi : rangée"))
c_me_r = rme3:ajouter(ui.compteur())
c_me_r.min = 1
c_me_r.max = 12
c_me_r.num = 1
c_me_r.largeurfixe = 70
lme4 = rme3:ajouter(ui.etiquette("colonne"))
c_me_c = rme3:ajouter(ui.compteur())
c_me_c.min = 1
c_me_c.max = 12
c_me_c.num = 1
c_me_c.largeurfixe = 70
b_me_app = rme3:ajouter(ui.bouton("Appliquer au calque choisi"))
b_me_app.surclic = @MATRICE_APPLIQUER
lbl_me2 = rme3:ajouter(ui.etiquette(""))
lbl_me2.poids = 1
t_me = pme:ajouter(ui.tableau())
t_me.poids = 1

&& ------------------------------------------------------------- page « Machine »
pmc = onglets:ajouterpage("Profil machine")
cpm = pmc:ajouter(ui.cadre("Graveur"))
s_pf_nom = LIGNE(cpm, "Nom", ui.saisie(PROFIL.nom))
c_pf_l = LIGNE(cpm, "Zone de travail X (mm)", ui.compteur())
c_pf_l.min = 10
c_pf_l.max = 2000
c_pf_h = LIGNE(cpm, "Zone de travail Y (mm)", ui.compteur())
c_pf_h.min = 10
c_pf_h.max = 2000
c_pf_smax = LIGNE(cpm, "S maximal ($30)", ui.compteur())
c_pf_smax.min = 1
c_pf_smax.max = 100000
c_pf_rap = LIGNE(cpm, "Vitesse des rapides (mm/min)", ui.compteur())
c_pf_rap.min = 100
c_pf_rap.max = 50000
c_pf_cad = LIGNE(cpm, "Vitesse de cadrage (mm/min)", ui.compteur())
c_pf_cad.min = 100
c_pf_cad.max = 20000
c_pf_orig = LIGNE(cpm, "Origine de la machine", ui.combo("Bas-gauche (Y vers le fond)", "Haut-gauche (Y vers l'avant)"))
k_pf = cpm:ajouter(ui.cases("Revenir au point de départ à la fin du travail"))
rpm = cpm:ajouter(ui.rangee())
rpm.marge = 0
rpm.espacement = 4
b_pf_app = rpm:ajouter(ui.bouton("Appliquer et enregistrer", {defaut = vrai}))
b_pf_app.surclic = @PROFIL_APPLIQUER
b_pf_def = rpm:ajouter(ui.bouton("Profil Woxcker S1 par défaut"))
b_pf_def.surclic = @PROFIL_DEFAUT
lbl_pf = rpm:ajouter(ui.etiquette(""))
lbl_pf.poids = 1
cpm2 = pmc:ajouter(ui.cadre("Woxcker S1 en bref"))
lpm2 = cpm2:ajouter(ui.markdown{texte = WOXCKER_TEXTE(), ajuster = vrai})

&& ----------------------------------------------------------------- page « Aide »
ph = onglets:ajouterpage("Aide")
&& guide : à la racine du projet (dépôt), ou dans doc/ (anciennes versions)
aide = ph:ajouter(ui.markdown{fichier = sisinon(fichier.existe(fichier.joindre(systeme.dossierprogramme(), "GUIDE.md")), ;
                                               "GUIDE.md", "doc/GUIDE.md")})
aide.poids = 1

&& ------------------------------------------------------------------- démarrage
toile.surchangement = @TOILE_CHANGE
toile.sursélection = @TOILE_SELECTION
c_cl_mode.surselection = @CALQUE_LIRE_UI
c_cl_int.surselection = @CALQUE_LIRE_UI
c_cl_laser.surselection = @CALQUE_LIRE_UI
c_cl_tram.surselection = @CALQUE_LIRE_UI
c_cl_gam.surselection = @CALQUE_LIRE_UI
pour chaque ctl dans {c_cl_vit, c_cl_pui, c_cl_pmin, c_cl_passes, c_cl_sur, c_cl_saut, c_cl_lum, c_cl_con, c_cl_net, k_cl_opts, k_cl_inv}
  ctl.surchangement = @CALQUE_LIRE_UI
suivant
s_cl_nom.survalidation = @CALQUE_RENOMMER
s_cl_nom.surfinfocus = @CALQUE_RENOMMER
fen.surfermeture = @FERMETURE

PLANCHE_INIT()
PROFIL_VERS_UI()
CALQUES_AFFICHER()
CALQUE_VERS_UI()
MATERIAUX_AFFICHER()
REGLAGES_AFFICHER()
PORTS_RAFRAICHIR(nul)
MACHINE_AFFICHER()
JOURNAL("Laser Lexis+ prêt. Connectez le graveur (ou la machine virtuelle), dessinez ou importez, puis générez le travail.", "etape")
ETAT("Prêt. Zone de travail " + PROFIL.largeur + " × " + PROFIL.hauteur + " mm.")
SORTIE_GCODE = ""
pour chaque arg_l dans systeme.args
  si arg_l = "--exemple"
    EXEMPLE(nul)
  sinonsi commencepar(arg_l, "--gcode=")
    SORTIE_GCODE = souschaine(arg_l, 9)
  sinonsi commencepar(arg_l, "--enregistrer=")
    PROJET_ECRIRE(souschaine(arg_l, 15))
  sinonsi fichier.estfichier(arg_l) et minuscule(fichier.extension(arg_l)) <> "prg" et minuscule(fichier.extension(arg_l)) <> ".prg"
    OUVRIR_CHEMIN(fichier.absolu(arg_l))
  finsi
suivant
&& conversion en ligne de commande : principal.prg projet.laser --gcode=sortie.gcode
si SORTIE_GCODE <> ""
  ui.minuterie(300, @CONVERTIR_ET_QUITTER, faux)
finsi
ui.minuterie(50, @TIC)
ui.executer()

&& ======================================================================= construction

procedure OUTIL_BOUTON(parent, texte, proc_ref, info)
  si proc_ref = nul
    locale e1 = parent:ajouter(ui.etiquette(" "))
    retourner
  finsi
  locale b = parent:ajouter(ui.bouton(texte, {plat = vrai}))
  b.surclic = proc_ref
  b.infobulle = info
retourner

fonction LIGNE(parent, libelle, ctl)
  locale r1 = parent:ajouter(ui.rangee())
  r1.marge = 0
  r1.espacement = 6
  locale e1 = r1:ajouter(ui.etiquette(libelle))
  e1.largeurfixe = 150
  locale c = r1:ajouter(ctl)
  c.poids = 1
retourner c

procedure JOG_BOUTON(parent, texte, dx, dy)
  locale b = parent:ajouter(ui.bouton(texte))
  b.nom = "jog" + dx + "," + dy
  b.surclic = @JOG
  b.hauteurfixe = 34
retourner

procedure LIGNE_SURCHARGE(parent, libelle, genre)
  locale r1 = parent:ajouter(ui.rangee())
  r1.marge = 0
  r1.espacement = 4
  locale e1 = r1:ajouter(ui.etiquette(libelle))
  e1.largeurfixe = 80
  SURCH_BOUTON(r1, "−10", genre, "-")
  SURCH_BOUTON(r1, "−1", genre, "-1")
  SURCH_BOUTON(r1, "100 %", genre, "0")
  SURCH_BOUTON(r1, "+1", genre, "+1")
  SURCH_BOUTON(r1, "+10", genre, "+")
retourner

procedure SURCH_BOUTON(parent, texte, genre, action)
  locale b = parent:ajouter(ui.bouton(texte, {plat = vrai}))
  b.nom = "ov:" + genre + ":" + action
  b.surclic = @SURCHARGE
retourner

fonction WOXCKER_TEXTE()
retourner "- Graveur laser à diode compact, zone de travail **130 × 130 mm**, laser de quelques watts (selon la version)." + car(10) + ;
          "- Contrôleur compatible **GRBL 1.1**, relié par câble USB (adaptateur USB-série, souvent une puce CH340) : **115200 bauds**." + car(10) + ;
          "- Puissance pilotée par la commande **S** : S maximal = réglage **$30** (souvent 1000), mode laser **$32=1**. L'onglet *Réglages GRBL* les lit et le profil suit $30." + car(10) + ;
          "- Sécurité : arrêt du laser si la machine bascule de plus de 15° ; interrupteur d'arrêt d'urgence. Les **lunettes de protection** restent obligatoires." + car(10) + ;
          "- Le fabricant conseille de faire la mise au point avant chaque travail et de ne pas travailler longtemps à 100 % de puissance." + car(10) + ;
          "- Port : /dev/ttyUSB0 sous Linux (groupe *dialout*), COM3, COM4… sous Windows (pilote CH340), /dev/cu.wchusbserial… sous macOS." + car(10) + ;
          "- Si votre modèle diffère (zone, $30, origine), corrigez le profil ci-dessus."

&& =========================================================================== réglages

fonction CHEMIN_REGLAGES()
retourner fichier.joindre(fichier.dossierperso(), ".laser_lexis.json")

fonction PROFIL_WOXCKER()
retourner {nom = "Woxcker S1", largeur = 130, hauteur = 130, smax = 1000, vitesse_rapide = 6000, ;
           vitesse_cadrage = 3000, origine = "bas-gauche", retour_origine = vrai}

fonction LIRE_REGLAGES()
  locale r1 = {profil = PROFIL_WOXCKER(), debit_idx = 1, port = "", pas_jog = 4, vit_jog = 3, placement = 1, ;
               dossier = fichier.dossierperso(), version = 1}
  essayer
    si fichier.existe(CHEMIN_REGLAGES())
      locale lu = json.lire(CHEMIN_REGLAGES())
      pour chaque k, v dans lu
        r1[k] = v
      suivant
      locale pf = PROFIL_WOXCKER()
      pour chaque k, v dans pf
        si r1.profil[k] = nul
          r1.profil[k] = v
        finsi
      suivant
    finsi
  capturer e
  finessayer
retourner r1

procedure ECRIRE_REGLAGES
  REG.profil = PROFIL
  REG.debit_idx = c_debit:selection()
  REG.pas_jog = c_pas:selection()
  REG.vit_jog = c_vjog:selection()
  REG.placement = c_placement:selection()
  essayer
    json.ecrire(CHEMIN_REGLAGES(), REG)
  capturer e
  finessayer
retourner

procedure NETTOYER_TEMP
  essayer
    pour chaque n dans fichier.liste(DOSSIER_TEMP)
      si commencepar(n, "raster_") ou commencepar(n, "apercu_")
        systeme.supprimer(fichier.joindre(DOSSIER_TEMP, n))
      finsi
    suivant
  capturer e
  finessayer
retourner

&& ============================================================================ calques

fonction CALQUE_NEUF(nom, couleur, mode)
retourner {nom = nom, couleur = couleur, mode = mode, vitesse = 1000, puissance = 50, puissance_min = 0, ;
           passes = 1, intervalle = 0.1, surcourse = 2, saut_blanc = 5, bidir = vrai, croise = faux, air = faux, ;
           sortie = vrai, laser = "M4", tramage = "jarvis", luminosite = 0, contraste = 0, gamma = 1, ;
           inverser = faux, nettete = 0, seuil = 128}

fonction CALQUES_DEFAUT()
  locale l = {}
  locale c = CALQUE_NEUF("Image", "#000000", "Image")
  c.vitesse = 3000
  c.puissance = 70
  inserer c dans l
  c = CALQUE_NEUF("Remplissage", "#16a34a", "Remplissage")
  c.vitesse = 2000
  c.puissance = 60
  inserer c dans l
  c = CALQUE_NEUF("Marquage", "#1d4ed8", "Ligne")
  c.vitesse = 1000
  c.puissance = 50
  inserer c dans l
  c = CALQUE_NEUF("Découpe", "#dc2626", "Ligne")
  c.vitesse = 200
  c.puissance = 100
  c.passes = 4
  inserer c dans l
retourner l

procedure CALQUES_AFFICHER
  t_calques:vider()
  pour chaque c dans CALQUES
    t_calques:ajouterligne(NOM_CALQUE_TABLE(c), c.mode, c.vitesse, c.puissance + " %")
  suivant
  CALQUE_SEL = max(1, min(taille(CALQUES), CALQUE_SEL))
  t_calques:selectionner(CALQUE_SEL)
  && couleurs et calques de la planche
  pour chaque c dans CALQUES
    toile:calque(c.nom)
  suivant
retourner

fonction NOM_CALQUE_TABLE(c)
  locale n = c.nom
  si c.passes > 1
    n = n + " ×" + c.passes
  finsi
  si non c.sortie
    n = "(" + n + ")"
  finsi
retourner n

procedure ACT_GRILLE(ev)
  locale g = toile:grille()
  toile:grille{visible = non g.visible}
retourner

procedure ACT_MAGNETISME(ev)
  locale g = toile:grille()
  toile:grille{magnetisme = non g.magnetisme}
  ETAT(sisinon(non g.magnetisme, "Magnétisme de la grille activé.", "Magnétisme de la grille désactivé."))
retourner

procedure CALQUE_CHOISI(ev)
  locale i = t_calques:selection()
  si i >= 1 et i <= taille(CALQUES)
    CALQUE_SEL = i
    CALQUE_VERS_UI()
  finsi
retourner

fonction IDX_DE(liste, v)
  pour i = 1 a taille(liste)
    si liste[i] = v
      retourner i
    finsi
  suivant
retourner 1

fonction IDX_PROCHE(liste, v)
  locale best = 1
  pour i = 1 a taille(liste)
    si abs(liste[i] - v) < abs(liste[best] - v)
      best = i
    finsi
  suivant
retourner best

procedure CALQUE_VERS_UI
  locale c = CALQUES[CALQUE_SEL]
  MAJ_UI = vrai
  s_cl_nom.valeur = c.nom
  c_cl_mode:selectionner(IDX_DE(MODES, c.mode))
  c_cl_vit.num = c.vitesse
  c_cl_pui.num = c.puissance
  c_cl_pmin.num = c.puissance_min
  c_cl_passes.num = c.passes
  c_cl_int:selectionner(IDX_PROCHE(INTERVALLES, c.intervalle))
  c_cl_sur.num = c.surcourse
  c_cl_saut.num = c.saut_blanc
  c_cl_laser:selectionner(sisinon(c.laser = "M3", 2, 1))
  k_cl_opts:cocher(1, c.sortie)
  k_cl_opts:cocher(2, c.bidir)
  k_cl_opts:cocher(3, c.croise)
  k_cl_opts:cocher(4, c.air)
  c_cl_tram:selectionner(IDX_DE(TRAMAGES, c.tramage))
  c_cl_lum.num = c.luminosite
  c_cl_con.num = c.contraste
  c_cl_gam:selectionner(IDX_PROCHE(GAMMAS, c.gamma))
  c_cl_net.num = c.nettete
  k_cl_inv:cocher(1, c.inverser)
  locale img = c.mode = "Image"
  pour chaque ctl dans {c_cl_tram, c_cl_lum, c_cl_con, c_cl_gam, c_cl_net, k_cl_inv, c_cl_pmin}
    ctl.actif = img
  suivant
  locale ras = c.mode <> "Ligne"
  pour chaque ctl dans {c_cl_int, c_cl_sur, c_cl_saut}
    ctl.actif = ras
  suivant
  MAJ_UI = faux
retourner

procedure CALQUE_LIRE_UI(ev)
  si MAJ_UI
    retourner
  finsi
  locale c = CALQUES[CALQUE_SEL]
  locale ancien_mode = c.mode
  c.mode = MODES[max(1, c_cl_mode:selection())]
  c.vitesse = c_cl_vit.num
  c.puissance = c_cl_pui.num
  c.puissance_min = min(c_cl_pmin.num, c.puissance)
  c.passes = c_cl_passes.num
  c.intervalle = INTERVALLES[max(1, c_cl_int:selection())]
  c.surcourse = c_cl_sur.num
  c.saut_blanc = c_cl_saut.num
  c.laser = sisinon(c_cl_laser:selection() = 2, "M3", "M4")
  c.sortie = k_cl_opts:coche(1)
  c.bidir = k_cl_opts:coche(2)
  c.croise = k_cl_opts:coche(3)
  c.air = k_cl_opts:coche(4)
  c.tramage = TRAMAGES[max(1, c_cl_tram:selection())]
  c.luminosite = c_cl_lum.num
  c.contraste = c_cl_con.num
  c.gamma = GAMMAS[max(1, c_cl_gam:selection())]
  c.nettete = c_cl_net.num
  c.inverser = k_cl_inv:coche(1)
  t_calques:fixercellule(CALQUE_SEL, 1, NOM_CALQUE_TABLE(c))
  t_calques:fixercellule(CALQUE_SEL, 2, c.mode)
  t_calques:fixercellule(CALQUE_SEL, 3, chaine(c.vitesse))
  t_calques:fixercellule(CALQUE_SEL, 4, c.puissance + " %")
  si ancien_mode <> c.mode
    CALQUE_VERS_UI()
    RECOLORER_CALQUE(c)
  finsi
  INVALIDER_JOB(nul)
retourner

procedure CALQUE_RENOMMER(ev)
  si MAJ_UI
    retourner
  finsi
  locale c = CALQUES[CALQUE_SEL]
  locale n = rogner(s_cl_nom.valeur)
  si n = "" ou n = c.nom
    retourner
  finsi
  si TR_CALQUE(CALQUES, n) <> nul
    ETAT("Un calque porte déjà ce nom.")
    s_cl_nom.valeur = c.nom
    retourner
  finsi
  toile:calque(c.nom, {renommer = n})
  c.nom = n
  CALQUES_AFFICHER()
retourner

procedure CALQUE_NOUVEAU(ev)
  locale n = taille(CALQUES) + 1
  locale nom = "Calque " + n
  tantque TR_CALQUE(CALQUES, nom) <> nul
    n += 1
    nom = "Calque " + n
  fintantque
  locale c = CALQUE_NEUF(nom, PALETTE[((n - 1) % taille(PALETTE)) + 1], "Ligne")
  inserer c dans CALQUES
  CALQUE_SEL = taille(CALQUES)
  CALQUES_AFFICHER()
  CALQUE_VERS_UI()
retourner

procedure CALQUE_SUPPRIMER(ev)
  si taille(CALQUES) <= 1
    retourner
  finsi
  locale c = CALQUES[CALQUE_SEL]
  locale dest = CALQUES[sisinon(CALQUE_SEL = 1, 2, 1)]
  locale ids = {}
  pour chaque fo dans toile:formes()
    si fo.calque = c.nom
      inserer fo.id dans ids
    finsi
  suivant
  si taille(ids) > 0
    si non ui.confirmer("Les " + taille(ids) + " forme(s) du calque « " + c.nom + " » iront dans « " + dest.nom + " ». Continuer ?", "question")
      retourner
    finsi
    toile:modifier(ids, {calque = dest.nom})
    RECOLORER_CALQUE(dest)
  finsi
  toile:calque(c.nom, {supprimer = vrai})
  retirer(CALQUES, CALQUE_SEL)
  CALQUE_SEL = max(1, CALQUE_SEL - 1)
  CALQUES_AFFICHER()
  CALQUE_VERS_UI()
  INVALIDER_JOB(nul)
retourner

procedure CALQUE_MONTER(ev)
  si CALQUE_SEL > 1
    locale c = CALQUES[CALQUE_SEL]
    CALQUES[CALQUE_SEL] = CALQUES[CALQUE_SEL - 1]
    CALQUES[CALQUE_SEL - 1] = c
    CALQUE_SEL -= 1
    CALQUES_AFFICHER()
    INVALIDER_JOB(nul)
  finsi
retourner

procedure CALQUE_DESCENDRE(ev)
  si CALQUE_SEL < taille(CALQUES)
    locale c = CALQUES[CALQUE_SEL]
    CALQUES[CALQUE_SEL] = CALQUES[CALQUE_SEL + 1]
    CALQUES[CALQUE_SEL + 1] = c
    CALQUE_SEL += 1
    CALQUES_AFFICHER()
    INVALIDER_JOB(nul)
  finsi
retourner

procedure CALQUE_AFFECTER(ev)
  locale sel = toile:selection()
  si taille(sel) = 0
    ETAT("Choisissez d'abord des formes sur la planche.")
    retourner
  finsi
  locale c = CALQUES[CALQUE_SEL]
  pour chaque id dans sel
    COLORER_FORME(id, c)
  suivant
  ETAT(taille(sel) + " forme(s) placée(s) dans le calque « " + c.nom + " ».")
  INVALIDER_JOB(nul)
retourner

&& la couleur du contour montre le calque (comme LightBurn)
procedure COLORER_FORME(id, c)
  locale fo = toile:forme(id)
  si fo = nul ou id = TETE_ID
    retourner
  finsi
  faire cas
  cas fo.genre = "image"
    toile:modifier(id, {calque = c.nom})
  cas fo.genre = "texte"
    toile:modifier(id, {calque = c.nom, remplissage = c.couleur})
  cas c.mode = "Remplissage"
    toile:modifier(id, {calque = c.nom, contour = c.couleur, remplissage = c.couleur + "40", epaisseur = 0.3})
  autrement
    toile:modifier(id, {calque = c.nom, contour = c.couleur, remplissage = "none", epaisseur = 0.3})
  fincas
retourner

procedure RECOLORER_CALQUE(c)
  pour chaque fo dans toile:formes()
    si fo.calque = c.nom
      COLORER_FORME(fo.id, c)
    finsi
  suivant
retourner

&& ============================================================================ planche

procedure PLANCHE_INIT
  toile:dimensions(PROFIL.largeur, PROFIL.hauteur)
  toile:fond("#ffffff")
  toile:grille{taille = 10, visible = vrai, magnetisme = faux, objets = vrai}
  toile:style{remplissage = "none", contour = CALQUES[CALQUE_SEL].couleur, epaisseur = 0.3, police = "Poppins", taille = 10}
  pour chaque c dans CALQUES
    toile:calque(c.nom)
  suivant
  TETE_CREER()
  toile:ajuster()
retourner

&& position de la tête laser : deux repères (guides) en croix sur la planche ; ils ne font pas
&& partie du dessin (ni gravés, ni enregistrés, ni dans l'historique d'annulation)
procedure TETE_CREER
  TETE_X = -1000
  TETE_Y = -1000
  toile:guide()
retourner

procedure TETE_PLACER(wx, wy)
  locale sx = wx
  locale sy = sisinon(PROFIL.origine = "haut-gauche", wy, PROFIL.hauteur - wy)
  si abs(sx - TETE_X) < 0.05 et abs(sy - TETE_Y) < 0.05
    retourner
  finsi
  TETE_X = sx
  TETE_Y = sy
  toile:guide()
  toile:guide("v", sx)
  toile:guide("h", sy)
retourner

procedure TOILE_CHANGE(ev)
  locale act = toile:action()
  si act.action = "creation"
    locale c = CALQUES[CALQUE_SEL]
    pour chaque id dans act.ids
      si id <> TETE_ID
        locale fo = toile:forme(id)
        si fo <> nul et fo.genre <> "image" et TR_CALQUE(CALQUES, fo.calque) = nul
          COLORER_FORME(id, c)
        sinonsi fo <> nul et TR_CALQUE(CALQUES, fo.calque) = nul
          toile:modifier(id, {calque = c.nom})
        finsi
      finsi
    suivant
  finsi
  INVALIDER_JOB(nul)
  SELECTION_AFFICHER()
retourner

procedure TOILE_SELECTION(ev)
  SELECTION_AFFICHER()
  && le calque de la forme choisie devient le calque courant
  locale sel = toile:selection()
  si taille(sel) = 1
    locale fo = toile:forme(sel[1])
    si fo <> nul
      pour i = 1 a taille(CALQUES)
        si CALQUES[i].nom = fo.calque et i <> CALQUE_SEL
          CALQUE_SEL = i
          t_calques:selectionner(i)
          CALQUE_VERS_UI()
        finsi
      suivant
    finsi
  finsi
retourner

procedure SELECTION_AFFICHER
  locale sel = toile:selection()
  si taille(sel) = 0
    lbl_sel.libelle = "Aucune sélection."
    retourner
  finsi
  locale b = toile:boite()
  si b = nul
    retourner
  finsi
  MAJ_UI = vrai
  s_px.valeur = chaine(arrondi(b.x, 2))
  s_py.valeur = chaine(arrondi(Y_MACHINE(b.y + b.hauteur), 2))
  s_pl.valeur = chaine(arrondi(b.largeur, 2))
  s_ph.valeur = chaine(arrondi(b.hauteur, 2))
  MAJ_UI = faux
  lbl_sel.libelle = taille(sel) + " forme(s) choisie(s)."
retourner

fonction Y_MACHINE(ys)
  si PROFIL.origine = "haut-gauche"
    retourner ys
  finsi
retourner PROFIL.hauteur - ys

procedure POSITION_APPLIQUER(ev)
  locale sel = toile:selection()
  si taille(sel) = 0
    retourner
  finsi
  locale b = toile:boite()
  locale nx = nombre(remplacertexte(s_px.valeur, ",", "."))
  locale ny = nombre(remplacertexte(s_py.valeur, ",", "."))
  locale nl = nombre(remplacertexte(s_pl.valeur, ",", "."))
  locale nh = nombre(remplacertexte(s_ph.valeur, ",", "."))
  si nx = nul ou ny = nul ou nl = nul ou nh = nul ou nl <= 0 ou nh <= 0
    ETAT("Valeurs invalides.")
    retourner
  finsi
  si k_prop:coche(1)
    si abs(nl - b.largeur) > 0.001
      nh = b.hauteur * nl / b.largeur
    sinonsi abs(nh - b.hauteur) > 0.001
      nl = b.largeur * nh / b.hauteur
    finsi
  finsi
  && échelle autour du coin, puis placement ; chaque forme garde sa place dans le groupe
  locale kx = nl / max(0.001, b.largeur)
  locale ky = nh / max(0.001, b.hauteur)
  locale sy_bas = sisinon(PROFIL.origine = "haut-gauche", ny, PROFIL.hauteur - ny)
  locale nouv_y = sisinon(PROFIL.origine = "haut-gauche", ny, sy_bas - nh)
  pour chaque id dans sel
    locale fo = toile:forme(id)
    si fo <> nul
      locale fx = nx + (fo.x - b.x) * kx
      locale fy = nouv_y + (fo.y - b.y) * ky
      locale props = {largeur = max(0.05, fo.largeur * kx), hauteur = max(0.05, fo.hauteur * ky)}
      si fo.genre = "texte"
        props.taille = max(1, (fo.taille ou 10) * ky)
        props.hauteur = nul
      finsi
      toile:modifier(id, props)
      toile:modifier(id, {x = fx, y = fy})
    finsi
  suivant
  SELECTION_AFFICHER()
  INVALIDER_JOB(nul)
retourner

procedure POSITION_CENTRER(ev)
  locale sel = toile:selection()
  si taille(sel) = 0
    retourner
  finsi
  locale b = toile:boite()
  locale dx = (PROFIL.largeur - b.largeur) / 2 - b.x
  locale dy = (PROFIL.hauteur - b.hauteur) / 2 - b.y
  pour chaque id dans sel
    locale fo = toile:forme(id)
    si fo <> nul
      toile:modifier(id, {x = fo.x + dx, y = fo.y + dy})
    finsi
  suivant
  SELECTION_AFFICHER()
  INVALIDER_JOB(nul)
retourner

&& outils
procedure OUTIL_SELECTION(ev)
  toile:outil("selection")
retourner
procedure OUTIL_RECTANGLE(ev)
  STYLE_OUTIL()
  toile:outil("rectangle")
retourner
procedure OUTIL_ELLIPSE(ev)
  STYLE_OUTIL()
  toile:outil("ellipse")
retourner
procedure OUTIL_LIGNE(ev)
  STYLE_OUTIL()
  toile:outil("ligne")
retourner
procedure OUTIL_PLUME(ev)
  STYLE_OUTIL()
  toile:outil("plume")
retourner
procedure OUTIL_TEXTE(ev)
  STYLE_OUTIL()
  toile:outil("texte")
retourner
procedure OUTIL_NOEUDS(ev)
  toile:outil("noeuds")
retourner
procedure STYLE_OUTIL
  locale c = CALQUES[CALQUE_SEL]
  toile:style{remplissage = "none", contour = c.couleur, epaisseur = 0.3, taille = 10}
retourner
procedure ACT_DUPLIQUER(ev)
  toile:dupliquer()
  INVALIDER_JOB(nul)
retourner
procedure ACT_SUPPRIMER(ev)
  locale sel = toile:selection()
  locale garder = {}
  pour chaque id dans sel
    si id <> TETE_ID
      inserer id dans garder
    finsi
  suivant
  si taille(garder) > 0
    toile:supprimer(garder)
  finsi
  INVALIDER_JOB(nul)
retourner
procedure ACT_GROUPER(ev)
  toile:grouper()
retourner
procedure ACT_DEGROUPER(ev)
  toile:degrouper()
retourner
procedure ACT_UNION(ev)
  BOOLEEN("union")
retourner
procedure ACT_DIFFERENCE(ev)
  BOOLEEN("difference")
retourner
procedure BOOLEEN(op)
  locale sel = toile:selection()
  si taille(sel) < 2
    ETAT("Choisissez au moins deux formes.")
    retourner
  finsi
  locale fo = toile:forme(sel[1])
  locale id = toile:booleen(op)
  si id <> nul et fo <> nul
    locale c = TR_CALQUE(CALQUES, fo.calque)
    si c <> nul
      COLORER_FORME(id, c)
    finsi
  finsi
  INVALIDER_JOB(nul)
retourner
procedure ACT_ANNULER(ev)
  toile:annuler()
  INVALIDER_JOB(nul)
retourner
procedure ACT_RETABLIR(ev)
  toile:retablir()
  INVALIDER_JOB(nul)
retourner
procedure ACT_AJUSTER(ev)
  toile:ajuster()
retourner
procedure ACT_APROPOS(ev)
    ui.alerte(APP_NOM + car(10) +
            "Pilotage du graveur laser Woxcker S1 (GRBL 1.1)" + car(10) +
            "- Écrit en Lexis+" + car(10) +
            "Tous droits réservés 2026 - Jean-Marc QUÉRÉ" + car(10) +
            "⛶ https://sonaliwan.fr  ✉ metalab(at)sonaliwan.fr" + car(10) +
            "SIRET 13033319800013"
            , "information", "À propos")
retourner
&& ========================================================================== machine

procedure PORTS_RAFRAICHIR(ev)
  PORTS = GRBL_PORTS()
  && port donné par --port= (adaptateur non reconnu, pseudo-terminal d'essai…)
  si PORT_EXTRA <> ""
    inserer {chemin = PORT_EXTRA, description = "port indiqué au lancement"} dans PORTS position 1
    REG.port = PORT_EXTRA
  finsi
  c_port:vider()
  locale choix = taille(PORTS)
  pour i = 1 a taille(PORTS)
    locale p = PORTS[i]
    si p.chemin = "virtuel"
      c_port:ajouter(p.description)
    sinon
      c_port:ajouter(p.chemin + " — " + p.description)
      si choix = taille(PORTS)
        choix = i
      finsi
    finsi
    si p.chemin = REG.port
      choix = i
    finsi
  suivant
  c_port:selectionner(choix)
retourner

procedure CONNECTER(ev)
  si GR.connecte
    si GR.travail et non ui.confirmer("Un travail est en cours. Le laser va s'arrêter. Déconnecter ?", "attention")
      retourner
    finsi
    si GR.travail
      GRBL_ARRET_URGENCE()
    finsi
    GRBL_DECONNECTER()
    TETE_CREER()
    JOURNAL("Déconnecté.", "etape")
    MACHINE_AFFICHER()
    retourner
  finsi
  locale i = c_port:selection()
  si i < 1 ou i > taille(PORTS)
    retourner
  finsi
  locale p = PORTS[i]
  locale debit = DEBITS[max(1, c_debit:selection())]
  essayer
    GRBL_CONNECTER(p.chemin, debit)
    JOURNAL("Connexion à " + p.chemin + sisinon(p.chemin = "virtuel", "", " (" + debit + " bauds)") + "…", "etape")
    REG.port = p.chemin
    ECRIRE_REGLAGES()
  capturer e
    JOURNAL("Connexion impossible : " + e, "erreur")
    ui.alerte("Connexion impossible :" + car(10) + e, "stop")
  finessayer
  MACHINE_AFFICHER()
retourner

procedure MACHINE_AFFICHER
  locale co = GR.connecte
  b_connecter.libelle = sisinon(co, "Déconnecter", "Connecter")
  c_port.actif = non co
  c_debit.actif = non co
  b_ports.actif = non co
  pour chaque b dans {b_deverr, b_home, b_reset, b_origine_ici, b_stop_jog, b_tir, b_jog_origine, b_cadrer, b_cadrer_l, b_demarrer, b_pause, b_arret}
    b.actif = co
  suivant
  si non co
    lbl_mach.libelle = "Déconnecté"
    lbl_mach.couleur = "#6B7280"
    lbl_pos.libelle = "X —   Y —"
    lbl_pos2.libelle = ""
    lbl_alarme.libelle = ""
    retourner
  finsi
  locale e = GR.etat
  locale coul = "#374151"
  locale nom = e
  faire cas
  cas e = "Idle"
    nom = "Au repos"
    coul = "#15803D"
  cas e = "Run"
    nom = "Gravure en cours"
    coul = "#1D4ED8"
  cas e = "Hold"
    nom = "En pause" + sisinon(GR.souseta = "1", " (arrêt en cours)", "")
    coul = "#B45309"
  cas e = "Jog"
    nom = "Déplacement manuel"
    coul = "#1D4ED8"
  cas e = "Alarm"
    nom = "ALARME"
    coul = "#B91C1C"
  cas e = "Door"
    nom = "Porte ouverte"
    coul = "#B91C1C"
  cas e = "Home"
    nom = "Recherche d'origine"
  cas e = "Check"
    nom = "Vérification du G-code"
  cas e = "Sleep"
    nom = "En veille"
  fincas
  lbl_mach.libelle = nom + "   " + GR.version
  lbl_mach.couleur = coul
  lbl_pos.libelle = "X " + chaine(GR.wx, 1, 2) + "   Y " + chaine(GR.wy, 1, 2) + " mm"
  lbl_pos2.libelle = "Machine X " + chaine(GR.mx, 1, 2) + " Y " + chaine(GR.my, 1, 2) + "   F " + GR.vitesse + "   S " + GR.puissance
  si GR.alarme > 0
    lbl_alarme.libelle = COUPER("Alarme " + GR.alarme + " : " + GRBL_TEXTE_ALARME(GR.alarme) + ". « Déverrouiller » pour continuer.", 48)
  sinon
    lbl_alarme.libelle = ""
  finsi
  lbl_ov.libelle = "Vitesse " + GR.ovf + " %   Puissance " + GR.ovs + " %   Rapides " + GR.ovr + " %"
  b_pause.libelle = sisinon(GR.pause ou e = "Hold", "▶ Reprendre", "❚❚ Pause")
  locale libre = non GR.travail
  pour chaque b dans {b_deverr, b_home, b_origine_ici, b_tir, b_jog_origine, b_cadrer, b_cadrer_l, b_demarrer, b_connecter}
    b.actif = libre ou b = b_connecter
  suivant
retourner

procedure SUR_GRBL_LIGNE(t, genre)
  JOURNAL(t, genre)
retourner

procedure SUR_GRBL_STATUT
  && affiché par la minuterie (au plus 5 fois par seconde)
  MACHINE_SALE = vrai
retourner

procedure SUR_GRBL_REGLAGES
  REGLAGES_SALES = vrai
retourner

procedure SUR_GRBL_FIN_TRAVAIL(raison)
  locale d = DUREE_TEXTE(GR.duree ou 0)
  si raison = "terminé"
    JOURNAL("Travail terminé en " + d + sisinon(GR.erreurs > 0, " avec " + GR.erreurs + " erreur(s)", "") + ".", sisinon(GR.erreurs > 0, "avertissement", "ok"))
    ETAT("Travail terminé en " + d + ".")
    lbl_prog.libelle = "Terminé : " + GR.acquittees + " / " + GR.total + " lignes, " + d
    j_prog.num = 1000
  sinon
    JOURNAL("Travail interrompu (" + raison + ") après " + d + " : " + GR.acquittees + " / " + GR.total + " lignes.", "avertissement")
    ETAT("Travail interrompu : " + raison + ".")
    lbl_prog.libelle = "Interrompu (" + raison + ") à la ligne " + GR.acquittees + " / " + GR.total
  finsi
  MACHINE_SALE = vrai
retourner

procedure TIC(ev)
  TIC_N += 1
  GRBL_TIC()
  si TIC_N % 4 = 0
    si MACHINE_SALE
      MACHINE_SALE = faux
      MACHINE_AFFICHER()
      si GR.connecte
        TETE_PLACER(GR.wx, GR.wy)
      sinonsi TETE_X > -1000
        TETE_CREER()
      finsi
    finsi
    si GR.travail
      PROGRESSION_AFFICHER()
    finsi
    si REGLAGES_SALES
      REGLAGES_SALES = faux
      REGLAGES_AFFICHER()
    finsi
  finsi
retourner

procedure PROGRESSION_AFFICHER
  locale p = GRBL_PROGRESSION()
  j_prog.num = arrondi(p * 1000)
  locale ecoule = GRBL_TEMPS_ECOULE()
  locale txt = "Ligne " + GR.acquittees + " / " + GR.total + "  (" + arrondi(p * 100, 1) + " %)"
  si GR.erreurs > 0
    txt = txt + "  — " + GR.erreurs + " erreur(s)"
  finsi
  lbl_prog.libelle = txt
  locale reste = ""
  si p > 0.02 et ecoule > 3
    reste = "   reste ≈ " + DUREE_TEXTE(ecoule * (1 - p) / p)
  sinonsi JOB <> nul
    reste = "   estimé " + DUREE_TEXTE(JOB.temps)
  finsi
  lbl_temps.libelle = "Écoulé " + DUREE_TEXTE(ecoule) + reste + sisinon(GR.pause, "   (en pause)", "")
retourner

&& déplacements manuels : $J= (annulable, refusé hors limites)
procedure JOG(ev)
  si non GR.connecte
    retourner
  finsi
  locale n = ev.courant.nom
  locale v = decouper(souschaine(n, 4), ",")
  locale dx = valeur(v[1])
  locale dy = valeur(v[2])
  locale pas_mm = PAS_JOG[max(1, c_pas:selection())]
  locale f = VIT_JOG[max(1, c_vjog:selection())]
  si PROFIL.origine = "haut-gauche"
    dy = -dy
  finsi
  locale cmd = "$J=G91G21"
  si dx <> 0
    cmd = cmd + "X" + FN(dx * pas_mm)
  finsi
  si dy <> 0
    cmd = cmd + "Y" + FN(dy * pas_mm)
  finsi
  GRBL_COMMANDE(cmd + "F" + f)
retourner

procedure JOG_STOP(ev)
  GRBL_OCTET(0x85)
retourner

procedure ALLER_ORIGINE(ev)
  GRBL_COMMANDE("G90G0X0Y0")
retourner

procedure ORIGINE_ICI(ev)
  GRBL_COMMANDE("G10L20P1X0Y0")
  JOURNAL("Origine de travail placée à la position actuelle.", "etape")
  INVALIDER_JOB(nul)
retourner

procedure DEVERROUILLER(ev)
  GRBL_COMMANDE("$X")
retourner

procedure ORIGINE_MACHINE(ev)
  GRBL_COMMANDE("$H")
retourner

procedure REINITIALISER(ev)
  GRBL_ARRET_URGENCE()
  JOURNAL("Réinitialisation logicielle (Ctrl-X).", "avertissement")
retourner

procedure SURCHARGE(ev)
  locale v = decouper(ev.courant.nom, ":")
  GRBL_SURCHARGE(v[2], v[3])
retourner

fonction SECURITE_OK()
  si ACCORD_SECURITE
    retourner vrai
  finsi
  si ui.confirmer("Sécurité laser :" + car(10) + car(10) + ;
                  "• Portez des lunettes de protection adaptées à la longueur d'onde (445–455 nm)." + car(10) + ;
                  "• Ne laissez jamais le graveur sans surveillance pendant un travail." + car(10) + ;
                  "• Aérez : la fumée de gravure est irritante, certains plastiques (PVC, vinyle) sont toxiques et interdits." + car(10) + ;
                  "• Gardez un extincteur à portée et un support ininflammable sous la pièce." + car(10) + car(10) + ;
                  "Continuer ?", "attention")
    ACCORD_SECURITE = vrai
  finsi
retourner ACCORD_SECURITE

procedure TIR_LASER(ev)
  si non SECURITE_OK()
    retourner
  finsi
  locale s = arrondi(PROFIL.smax * c_tir.num / 100)
  GRBL_COMMANDE("G1F1000")
  GRBL_COMMANDE("M3S" + s)
  GRBL_COMMANDE("G4P1")
  GRBL_COMMANDE("M5")
  JOURNAL("Tir laser : " + c_tir.num + " % pendant 1 s.", "etape")
retourner

&& ============================================================================ travail

procedure INVALIDER_JOB(ev)
  si JOB <> nul et JOB.origine = "planche"
    JOB_A_JOUR = faux
  finsi
retourner

fonction PLACEMENT()
retourner PLACEMENTS[max(1, c_placement:selection())]

fonction GENERER_JOB()
  locale pl = PLACEMENT()
  si pl <> "absolu" et non GR.connecte
    ETAT("Départ « position actuelle » : connectez la machine pour connaître la position de la tête.")
  finsi
  ETAT("Génération du travail…")
  locale t0 = horodatage()
  locale j = nul
  essayer
    j = TR_GENERER(toile, CALQUES, PROFIL, pl, GR.wx, GR.wy, DOSSIER_TEMP)
  capturer e
    JOURNAL("Génération impossible : " + e, "erreur")
    ETAT("Génération impossible : " + e)
    retourner nul
  finessayer
  j.origine = "planche"
  j.placement = pl
  j.duree_generation = horodatage() - t0
  JOB = j
  JOB_A_JOUR = vrai
  APERCU_AFFICHER(j)
retourner j

procedure GENERER(ev)
  locale j = GENERER_JOB()
  si j <> nul
    onglets.valeur = "2"
  finsi
retourner

procedure APERCU_AFFICHER(j)
  si j.svg <> nul et j.svg <> ""
    apercu:chargersvg(j.svg, DOSSIER_TEMP)
    apercu:ajuster()
  sinon
    apercu:vider()
  finsi
  t_alertes:vider()
  pour chaque al dans j.alertes
    t_alertes:ajouter("⚠ " + al)
  suivant
  si j.nb = 0
    lbl_apercu.libelle = "Rien à graver."
    ETAT("Rien à graver : placez des formes dans un calque actif.")
    retourner
  finsi
  locale txt = j.nb + " lignes de G-code — durée estimée " + DUREE_TEXTE(j.temps) + ;
               " — zone X " + FN2(j.xmin) + " à " + FN2(j.xmax) + ", Y " + FN2(j.ymin) + " à " + FN2(j.ymax) + " mm"
  si j.d_g1 <> nul
    txt = txt + " — gravure " + arrondi(j.d_g1 / 1000, 2) + " m, déplacements " + arrondi(j.d_g0 / 1000, 2) + " m"
  finsi
  lbl_apercu.libelle = txt
  ETAT("Travail prêt : " + j.nb + " lignes, environ " + DUREE_TEXTE(j.temps) + sisinon(taille(j.alertes) > 0, " (" + taille(j.alertes) + " avertissement(s))", "") + ".")
  lbl_prog.libelle = "Prêt : " + j.nb + " lignes."
  lbl_temps.libelle = "Durée estimée " + DUREE_TEXTE(j.temps)
  j_prog.num = 0
retourner

fonction JOB_PRET()
  && un travail de la planche est refait s'il a changé, ou s'il part de la position actuelle
  && de la tête (qui a pu bouger depuis)
  si JOB = nul ou (JOB.origine = "planche" et (non JOB_A_JOUR ou JOB.placement <> PLACEMENT() ou PLACEMENT() <> "absolu"))
    si GENERER_JOB() = nul
      retourner faux
    finsi
  finsi
retourner JOB.nb > 0

procedure DEMARRER(ev)
  si non GR.connecte
    ETAT("Connectez d'abord la machine.")
    retourner
  finsi
  si GR.travail
    retourner
  finsi
  si non JOB_PRET()
    retourner
  finsi
  si non SECURITE_OK()
    retourner
  finsi
  locale msg = "Lancer la gravure ?" + car(10) + car(10) + JOB.nb + " lignes, durée estimée " + DUREE_TEXTE(JOB.temps) + "." + car(10) + ;
               "Zone X " + FN2(JOB.xmin) + " à " + FN2(JOB.xmax) + ", Y " + FN2(JOB.ymin) + " à " + FN2(JOB.ymax) + " mm."
  si taille(JOB.alertes) > 0
    msg = msg + car(10) + car(10) + "Avertissements :" + car(10) + joindre(JOB.alertes, car(10))
  finsi
  si non ui.confirmer(msg, "question")
    retourner
  finsi
  si GRBL_TRAVAIL(JOB.lignes)
    JOURNAL("Travail lancé : " + GR.total + " lignes.", "etape")
    ETAT("Gravure en cours…")
    j_prog.num = 0
  finsi
  MACHINE_AFFICHER()
retourner

procedure PAUSE_REPRISE(ev)
  si GR.pause ou GR.etat = "Hold"
    GRBL_REPRENDRE()
    JOURNAL("Reprise.", "etape")
  sinon
    GRBL_PAUSE()
    JOURNAL("Pause (maintien d'avance).", "etape")
  finsi
  MACHINE_SALE = vrai
retourner

procedure ARRET(ev)
  si GR.connecte
    GRBL_ARRET_PROPRE()
    JOURNAL("Arrêt : maintien d'avance puis réinitialisation (laser éteint, position conservée).", "avertissement")
  finsi
  MACHINE_SALE = vrai
retourner

procedure CADRER(ev)
  CADRAGE(0)
retourner

procedure CADRER_LASER(ev)
  si SECURITE_OK()
    CADRAGE(1)
  finsi
retourner

procedure CADRAGE(puissance)
  si non GR.connecte ou GR.travail
    retourner
  finsi
  si JOB = nul ou (JOB.origine = "planche" et non JOB_A_JOUR) ou (JOB.placement <> nul et JOB.placement <> "absolu")
    si GENERER_JOB() = nul
      retourner
    finsi
  finsi
  si JOB.nb = 0
    retourner
  finsi
  pour chaque l dans TR_CADRAGE(JOB, PROFIL.vitesse_cadrage, puissance, PROFIL)
    GRBL_COMMANDE(l)
  suivant
  JOURNAL("Cadrage " + FN2(JOB.xmax - JOB.xmin) + " × " + FN2(JOB.ymax - JOB.ymin) + " mm" + sisinon(puissance > 0, " (laser 1 %)", "") + ".", "etape")
retourner

procedure EXPORTER_GCODE(ev)
  si non JOB_PRET()
    retourner
  finsi
  locale p = ui.enregistrerfichier{titre = "Enregistrer le G-code", dossier = REG.dossier, nom = "travail.gcode", filtre = "*.gcode;*.nc;*.gc"}
  si p = nul
    retourner
  finsi
  fichier.ecrire(p, joindre(JOB.lignes, car(10)) + car(10))
  REG.dossier = fichier.dossier(p)
  ECRIRE_REGLAGES()
  ETAT("G-code enregistré : " + p)
retourner

&& =========================================================================== console

procedure CONSOLE_ENVOYER(ev)
  locale t = rogner(s_cmd.valeur)
  si t = ""
    retourner
  finsi
  s_cmd.valeur = ""
  inserer t dans HISTORIQUE
  faire cas
  cas t = "?"
    GRBL_STATUT_DEMANDER()
  cas t = "!"
    GRBL_PAUSE()
  cas t = "~"
    GRBL_REPRENDRE()
  autrement
    GRBL_COMMANDE(t)
  fincas
retourner

procedure CONSOLE_RAPIDE(ev)
  locale t = ev.courant.libelle
  si t = "?"
    GR.journal_statut = vrai
    GRBL_STATUT_DEMANDER()
  sinon
    GRBL_COMMANDE(t)
  finsi
retourner

procedure CONSOLE_OPTIONS(ev)
  GR.journal_ok = k_console:coche(1)
  GR.arret_sur_erreur = k_console:coche(2)
retourner

procedure CONSOLE_VIDER(ev)
  journal_ui:vider()
retourner

procedure JOURNAL(t, genre)
  journal_ui:ajouter(systeme.date("%H:%M:%S") + "  " + t, genre ou "texte")
retourner

procedure ETAT(t)
  lbl_etat.libelle = t
retourner

&& ===================================================================== réglages GRBL

procedure REGLAGES_AFFICHER
  t_reglages:vider()
  locale infos = GRBL_REGLAGES_INFO()
  locale vus = {}
  pour chaque inf dans infos
    locale v = GR.reglages[inf[1]]
    t_reglages:ajouterligne("$" + inf[1], sisinon(v = nul, "—", v), inf[3], inf[2])
  suivant
  locale n = taille(clefs(GR.reglages))
  si n = 0
    lbl_rg.libelle = "Connectez la machine puis « Relire »."
  sinon
    lbl_rg.libelle = n + " réglages lus." + sisinon(GR.reglages[32] <> nul et valeur(GR.reglages[32]) <> 1, "  ⚠ Mode laser inactif ($32=0) !", "")
    && le S maximal du contrôleur sert au calcul des puissances
    si GR.reglages[30] <> nul et valeur(GR.reglages[30]) > 0 et valeur(GR.reglages[30]) <> PROFIL.smax
      JOURNAL("S maximal du contrôleur : $30=" + GR.reglages[30] + " (profil : " + PROFIL.smax + ") — profil mis à jour.", "avertissement")
      PROFIL.smax = valeur(GR.reglages[30])
      PROFIL_VERS_UI()
      ECRIRE_REGLAGES()
      INVALIDER_JOB(nul)
    finsi
  finsi
retourner

procedure REGLAGES_RELIRE(ev)
  GR.reglages = {}
  GRBL_COMMANDE("$$")
retourner

procedure REGLAGE_MODIFIER(ev)
  locale i = t_reglages:selection()
  locale infos = GRBL_REGLAGES_INFO()
  si i < 1 ou i > taille(infos)
    ETAT("Choisissez un réglage dans la liste.")
    retourner
  finsi
  locale inf = infos[i]
  locale actuel = GR.reglages[inf[1]] ou ""
  locale v = ui.demander("$" + inf[1] + " — " + inf[2] + " (" + inf[3] + ")" + car(10) + "Nouvelle valeur :", actuel)
  si v = nul ou rogner(v) = "" ou rogner(v) = actuel
    retourner
  finsi
  v = remplacertexte(rogner(v), ",", ".")
  si nombre(v) = nul
    ETAT("Valeur numérique attendue.")
    retourner
  finsi
  si GRBL_COMMANDE("$" + inf[1] + "=" + v)
    GR.reglages[inf[1]] = v
    REGLAGES_AFFICHER()
    JOURNAL("$" + inf[1] + " passe de " + actuel + " à " + v + ".", "etape")
  finsi
retourner

procedure REGLAGE_MODE_LASER(ev)
  si GRBL_COMMANDE("$32=1")
    GR.reglages[32] = "1"
    REGLAGES_AFFICHER()
  finsi
retourner

procedure REGLAGES_EXPORTER(ev)
  si taille(clefs(GR.reglages)) = 0
    ETAT("Aucun réglage lu.")
    retourner
  finsi
  locale p = ui.enregistrerfichier{titre = "Sauvegarder les réglages GRBL", dossier = REG.dossier, nom = "reglages_grbl.txt"}
  si p = nul
    retourner
  finsi
  locale l = {"; réglages GRBL — " + GR.version + " — " + date()}
  pour chaque inf dans GRBL_REGLAGES_INFO()
    si GR.reglages[inf[1]] <> nul
      inserer "$" + inf[1] + "=" + GR.reglages[inf[1]] + "   ; " + inf[2] dans l
    finsi
  suivant
  fichier.ecrire(p, joindre(l, car(10)) + car(10))
  ETAT("Réglages sauvegardés : " + p)
retourner

&& ========================================================================= matériaux

fonction CHEMIN_MATERIAUX()
retourner fichier.joindre(fichier.dossierperso(), ".laser_lexis_materiaux.json")

fonction LIRE_MATERIAUX()
  essayer
    si fichier.existe(CHEMIN_MATERIAUX())
      retourner json.lire(CHEMIN_MATERIAUX())
    finsi
  capturer e
  finessayer
  locale p = fichier.joindre(systeme.dossierprogramme(), "materiaux.json")
  essayer
    si fichier.existe(p)
      retourner json.lire(p)
    finsi
  capturer e
  finessayer
retourner {}

procedure ECRIRE_MATERIAUX
  essayer
    json.ecrire(CHEMIN_MATERIAUX(), MATERIAUX)
  capturer e
    ETAT("Bibliothèque non enregistrée : " + e)
  finessayer
retourner

procedure MATERIAUX_AFFICHER
  t_mat:vider()
  pour chaque m dans MATERIAUX
    t_mat:ajouterligne(m.materiau, m.epaisseur ou "", m.operation, m.mode, m.vitesse, m.puissance + " %", m.passes, ;
                       sisinon(m.mode = "Ligne", "", chaine(m.intervalle ou 0.1) + " mm"), m.remarque ou "")
  suivant
retourner

procedure ALLER_MATERIAUX(ev)
  onglets.valeur = "5"
retourner

procedure MATERIAU_APPLIQUER(ev)
  locale i = t_mat:selection()
  si i < 1 ou i > taille(MATERIAUX)
    lbl_mt.libelle = "Choisissez une ligne."
    retourner
  finsi
  locale m = MATERIAUX[i]
  locale c = CALQUES[CALQUE_SEL]
  c.mode = m.mode
  c.vitesse = m.vitesse
  c.puissance = m.puissance
  c.passes = m.passes
  si m.intervalle <> nul
    c.intervalle = m.intervalle
  finsi
  si m.tramage <> nul
    c.tramage = m.tramage
  finsi
  si m.air <> nul
    c.air = m.air
  finsi
  CALQUES_AFFICHER()
  CALQUE_VERS_UI()
  RECOLORER_CALQUE(c)
  INVALIDER_JOB(nul)
  lbl_mt.libelle = "« " + m.materiau + " — " + m.operation + " » appliqué au calque « " + c.nom + " »."
  ETAT(lbl_mt.libelle)
retourner

procedure MATERIAU_AJOUTER(ev)
  locale c = CALQUES[CALQUE_SEL]
  locale nom = ui.demander("Nom du matériau (ex. : Contreplaqué peuplier 3 mm) :", "")
  si nom = nul ou rogner(nom) = ""
    retourner
  finsi
  locale op = ui.demander("Opération (ex. : découpe, gravure photo, marquage) :", minuscule(c.mode))
  inserer {materiau = rogner(nom), epaisseur = "", operation = op ou "", mode = c.mode, vitesse = c.vitesse, ;
           puissance = c.puissance, passes = c.passes, intervalle = c.intervalle, tramage = c.tramage, ;
           air = c.air, remarque = "ajouté le " + date()} dans MATERIAUX
  ECRIRE_MATERIAUX()
  MATERIAUX_AFFICHER()
retourner

procedure MATERIAU_SUPPRIMER(ev)
  locale i = t_mat:selection()
  si i < 1 ou i > taille(MATERIAUX)
    retourner
  finsi
  si ui.confirmer("Supprimer « " + MATERIAUX[i].materiau + " — " + MATERIAUX[i].operation + " » ?", "question")
    retirer(MATERIAUX, i)
    ECRIRE_MATERIAUX()
    MATERIAUX_AFFICHER()
  finsi
retourner

&& ================================================================== matrice d'essai

procedure MATRICE_GENERER(ev)
  locale m = {colonnes = c_me_col.num, rangees = c_me_rang.num, v_min = c_me_vmin.num, v_max = c_me_vmax.num, ;
              p_min = c_me_pmin.num, p_max = c_me_pmax.num, cote = c_me_cote.num, ecart = c_me_ecart.num, ;
              intervalle = INTERVALLES[max(1, c_me_int:selection())], x0 = c_me_x.num, y0 = c_me_y.num, ;
              mode = sisinon(c_me_mode:selection() = 2, "Ligne", "Remplissage")}
  locale j = TR_MATRICE(m, PROFIL)
  j.origine = "matrice"
  j.placement = "absolu"
  j.mode_matrice = m.mode
  j.intervalle_matrice = m.intervalle
  && aperçu : les carrés
  locale l = {}
  pour chaque e dans j.legende
    locale x = m.x0 + (e.colonne - 1) * (m.cote + m.ecart)
    locale y = m.y0 + (e.rangee - 1) * (m.cote + m.ecart)
    locale sy = sisinon(PROFIL.origine = "haut-gauche", y, PROFIL.hauteur - y - m.cote)
    locale gris = 255 - arrondi(200 * e.puissance / 100 * (1 - 0.6 * (e.vitesse - m.v_min) / max(1, m.v_max - m.v_min)))
    locale hx = binaire.hex(binaire.depuisoctets({gris, gris, gris}))
    inserer "<rect x='" + FN(x) + "' y='" + FN(sy) + "' width='" + m.cote + "' height='" + m.cote + "' fill='#" + hx + "' stroke='#dc2626' stroke-width='0.2'/>" dans l
  suivant
  j.svg = "<svg xmlns='http://www.w3.org/2000/svg' width='" + PROFIL.largeur + "' height='" + PROFIL.hauteur + "' viewBox='0 0 " + PROFIL.largeur + " " + PROFIL.hauteur + "'>" + joindre(l, "") + "</svg>"
  JOB = j
  JOB_A_JOUR = vrai
  APERCU_AFFICHER(j)
  && légende
  t_me:detruire()
  t_me = pme:ajouter(ui.tableau())
  t_me.poids = 1
  t_me:ajoutercolonne("Puissance \ vitesse", 140)
  pour co = 1 a m.colonnes
    t_me:ajoutercolonne("", 90, "droite")
  suivant
  locale entete = {"mm/min →"}
  pour co = 1 a m.colonnes
    inserer chaine(j.legende[co].vitesse) dans entete
  suivant
  t_me:ajouterligne(entete)
  pour r = m.rangees a 1 pas -1
    locale ligne_t = {"rangée " + r + " : " + j.legende[(r - 1) * m.colonnes + 1].puissance + " %"}
    pour co = 1 a m.colonnes
      inserer "■" dans ligne_t
    suivant
    t_me:ajouterligne(ligne_t)
  suivant
  lbl_me.libelle = "Matrice prête : " + j.nb + " lignes, environ " + DUREE_TEXTE(j.temps) + ". Rangée 1 en bas (à l'avant). Lancez-la avec « ▶ Démarrer »."
  ETAT(lbl_me.libelle)
retourner

procedure MATRICE_APPLIQUER(ev)
  si JOB = nul ou JOB.origine <> "matrice"
    lbl_me2.libelle = "Générez d'abord la matrice."
    retourner
  finsi
  pour chaque e dans JOB.legende
    si e.rangee = c_me_r.num et e.colonne = c_me_c.num
      locale c = CALQUES[CALQUE_SEL]
      c.vitesse = e.vitesse
      c.puissance = e.puissance
      c.passes = 1
      si JOB.mode_matrice = "Remplissage" et c.mode <> "Ligne"
        c.intervalle = JOB.intervalle_matrice
      finsi
      CALQUES_AFFICHER()
      CALQUE_VERS_UI()
      INVALIDER_JOB(nul)
      lbl_me2.libelle = "Calque « " + c.nom + " » : " + e.vitesse + " mm/min, " + e.puissance + " %."
      ETAT(lbl_me2.libelle)
      retourner
    finsi
  suivant
  lbl_me2.libelle = "Cette case n'existe pas dans la matrice générée."
retourner

&& =========================================================================== profil

procedure PROFIL_VERS_UI
  s_pf_nom.valeur = PROFIL.nom
  c_pf_l.num = PROFIL.largeur
  c_pf_h.num = PROFIL.hauteur
  c_pf_smax.num = PROFIL.smax
  c_pf_rap.num = PROFIL.vitesse_rapide
  c_pf_cad.num = PROFIL.vitesse_cadrage
  c_pf_orig:selectionner(sisinon(PROFIL.origine = "haut-gauche", 2, 1))
  k_pf:cocher(1, PROFIL.retour_origine)
  lpo.libelle = "X, Y : coin " + sisinon(PROFIL.origine = "haut-gauche", "haut", "bas") + "-gauche, depuis l'origine machine."
retourner

procedure PROFIL_APPLIQUER(ev)
  locale dim_change = PROFIL.largeur <> c_pf_l.num ou PROFIL.hauteur <> c_pf_h.num
  PROFIL.nom = rogner(s_pf_nom.valeur)
  PROFIL.largeur = c_pf_l.num
  PROFIL.hauteur = c_pf_h.num
  PROFIL.smax = c_pf_smax.num
  PROFIL.vitesse_rapide = c_pf_rap.num
  PROFIL.vitesse_cadrage = c_pf_cad.num
  PROFIL.origine = sisinon(c_pf_orig:selection() = 2, "haut-gauche", "bas-gauche")
  PROFIL.retour_origine = k_pf:coche(1)
  si dim_change
    toile:dimensions(PROFIL.largeur, PROFIL.hauteur)
    toile:ajuster()
  finsi
  ECRIRE_REGLAGES()
  PROFIL_VERS_UI()
  INVALIDER_JOB(nul)
  lbl_pf.libelle = "Profil enregistré."
retourner

procedure PROFIL_DEFAUT(ev)
  PROFIL = PROFIL_WOXCKER()
  PROFIL_VERS_UI()
  PROFIL_APPLIQUER(nul)
retourner

procedure CONVERTIR_ET_QUITTER(ev)
  locale j = GENERER_JOB()
  si j <> nul et j.nb > 0
    fichier.ecrire(SORTIE_GCODE, joindre(j.lignes, car(10)) + car(10))
    ? "G-code écrit : " + SORTIE_GCODE + " (" + j.nb + " lignes, " + DUREE_TEXTE(j.temps) + ", génération " + arrondi(j.duree_generation, 2) + " s)"
    pour chaque al dans j.alertes
      ? "avertissement : " + al
    suivant
  sinon
    ? "Rien à graver."
  finsi
  ui.quitter()
retourner

&& =========================================================================== exemple

&& dessous de verre de 80 mm : découpe, cercle marqué, texte et étoile pleins, image tramée
procedure EXEMPLE(ev)
  si taille(toile:formes()) > 1 et ev <> nul et non ui.confirmer("Remplacer la planche par l'exemple ?", "question")
    retourner
  finsi
  toile:vider()
  TETE_CREER()
  CALQUES = CALQUES_DEFAUT()
  CALQUE_SEL = 1
  CALQUES_AFFICHER()
  locale cx = PROFIL.largeur / 2
  locale cy = PROFIL.hauteur / 2
  locale c_img = TR_CALQUE(CALQUES, "Image")
  locale c_rem = TR_CALQUE(CALQUES, "Remplissage")
  locale c_mar = TR_CALQUE(CALQUES, "Marquage")
  locale c_dec = TR_CALQUE(CALQUES, "Découpe")
  locale img = fichier.joindre(systeme.dossierprogramme(), "exemples", "motif.png")
  si fichier.existe(img)
    locale id_i = toile:ajouter{genre = "image", image = img, x = cx - 22, y = cy - 30, largeur = 44, hauteur = 33, calque = c_img.nom, selectionner = faux}
  finsi
  locale id_t = toile:ajouter{genre = "texte", texte = "Laser Lexis+", x = cx - 30, y = cy + 8, largeur = 60, taille = 7, ;
                              alignement = "centre", gras = vrai, calque = c_rem.nom, selectionner = faux}
  COLORER_FORME(id_t, c_rem)
  && étoile à cinq branches
  locale pts = {}
  pour k = 0 a 9
    locale r = sisinon(k % 2 = 0, 5, 2.2)
    locale an = -pi() / 2 + k * pi() / 5
    inserer sisinon(k = 0, "M", "L") + FN(cx + r * cos(an)) + " " + FN(cy + 24 + r * sin(an)) dans pts
  suivant
  locale id_e = toile:ajouter{genre = "chemin", chemin = joindre(pts, " ") + " Z", calque = c_rem.nom, selectionner = faux}
  COLORER_FORME(id_e, c_rem)
  locale id_m = toile:ajouter{genre = "ellipse", x = cx - 36, y = cy - 36, largeur = 72, hauteur = 72, calque = c_mar.nom, selectionner = faux}
  COLORER_FORME(id_m, c_mar)
  locale id_d = toile:ajouter{genre = "ellipse", x = cx - 40, y = cy - 40, largeur = 80, hauteur = 80, calque = c_dec.nom, selectionner = faux}
  COLORER_FORME(id_d, c_dec)
  toile:selectionner()
  toile:ajuster()
  JOB = nul
  CALQUE_VERS_UI()
  ETAT("Exemple chargé : dessous de verre de 80 mm (4 calques). « Générer / aperçu » montre le trajet du laser.")
retourner

&& =========================================================================== divers

procedure FERMETURE(ev)
  si GR.travail
    si ui.confirmer("Un travail est en cours : le fermer arrête le laser. Quitter ?", "attention")
      GRBL_ARRET_URGENCE()
    sinon
      ev:arreter()
      retourner
    finsi
  finsi
  ECRIRE_REGLAGES()
  GRBL_DECONNECTER()
retourner

fonction COUPER(t, n)
  locale lignes = {}
  pour chaque para dans decouper(t, car(10))
    locale l = ""
    pour chaque mot dans decouper(para, " ")
      si l = ""
        l = mot
      sinonsi #l + 1 + #mot > n
        inserer l dans lignes
        l = mot
      sinon
        l = l + " " + mot
      finsi
    suivant
    inserer l dans lignes
  suivant
retourner joindre(lignes, car(10))

fonction DEUX(n)
  si n < 10
    retourner "0" + n
  finsi
retourner chaine(n)

fonction DUREE_TEXTE(s)
  s = arrondi(s)
  locale h = entier(s / 3600)
  locale mn = entier((s - h * 3600) / 60)
  locale sec = s - h * 3600 - mn * 60
  si h > 0
    retourner h + " h " + DEUX(mn) + " min"
  finsi
  si mn > 0
    retourner mn + " min " + DEUX(sec) + " s"
  finsi
retourner sec + " s"
