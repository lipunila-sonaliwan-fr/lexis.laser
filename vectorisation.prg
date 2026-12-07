&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& Laser Lexis+ : vectorisation d'images, de textes et de dessins pour la gravure en ligne.
&&
&& La sélection (image, texte, formes) est rendue en noir et blanc puis convertie en tracés
&& dans un calque en mode Ligne :
&&   Contours  bord des zones sombres (pub.vectoriser, comme dans Kaléido) : contour des
&&             lettres, logos, silhouettes, découpe autour d'un dessin ;
&&   Traits    axe central des traits (squelettisation de Zhang-Suen, puis suivi des
&&             pixels) : un dessin au trait, une signature, une écriture manuscrite sont
&&             gravés d'un seul passage au milieu du trait, au lieu de deux contours.
&& Les tracés obtenus sont des chemins ordinaires : déplaçables, redimensionnables, et
&& gravés par le laser en suivant le trait (vitesse, puissance et passes du calque).

&& ------------------------------------------------------------------------------ fenêtre

procedure VECTORISER(ev)
  globale VEC, fenvec, vec_mode, vec_seuil, vec_lissage, vec_detail, vec_res, vec_opts, vec_orig, vec_toile, vec_info
  si GR.travail
    retourner
  finsi
  locale sel = VECT_SELECTION()
  si taille(sel) = 0
    && rien de choisi : on part d'une image à importer
    locale p = ui.ouvrirfichier{titre = "Image à vectoriser", dossier = REG.dossier, filtre = "*.png;*.jpg;*.jpeg;*.bmp;*.gif"}
    si p = nul
      retourner
    finsi
    REG.dossier = fichier.dossier(p)
    IMPORTER_IMAGE_CHEMIN(p)
    sel = VECT_SELECTION()
    si taille(sel) = 0
      retourner
    finsi
  finsi
  locale avec_image = faux
  locale avec_texte = faux
  pour chaque id dans sel
    locale fo = toile:forme(id)
    si fo.genre = "image"
      avec_image = vrai
    sinonsi fo.genre = "texte"
      avec_texte = vrai
    finsi
  suivant
  VEC = {ids = sel, image = avec_image, resultat = nul}
  si fenvec <> nul
    essayer
      fenvec:fermer()
    capturer e
    finessayer
  finsi
  fenvec = ui.fenetre{titre = "Vectoriser — " + taille(sel) + " forme(s)", largeur = 1100, hauteur = 720, disposition = "bordure", densite = "compacte"}
  fenvec.surfermeture = @VECT_FERMEE
  locale r = fenvec:ajouter(ui.rangee())
  r.ancrage = "haut"
  r.marge = 6
  r.espacement = 8
  VECT_LIBELLE(r, "Mode", 56)
  vec_mode = r:ajouter(ui.combo("Contours (lettres, logos, silhouettes)", "Traits (axe central des dessins au trait)"))
  vec_mode:selectionner(sisinon(avec_texte et non avec_image, 1, 2))
  vec_mode.largeurfixe = 320
  vec_mode.surselection = @VECT_LANCER
  VECT_LIBELLE(r, "Résolution", 84)
  vec_res = r:ajouter(ui.combo("0,05 mm", "0,08 mm", "0,1 mm", "0,15 mm", "0,2 mm", "0,3 mm"))
  vec_res:selectionner(3)
  vec_res.largeurfixe = 110
  vec_res.infobulle = "Taille d'un pixel de l'analyse : plus fin = plus précis, mais plus lent"
  vec_res.surselection = @VECT_LANCER
  VECT_LIBELLE(r, "Original", 70)
  vec_orig = r:ajouter(ui.combo("Garder comme modèle (non gravé)", "Supprimer", "Garder (gravé aussi)"))
  vec_orig:selectionner(1)
  vec_orig.largeurfixe = 280
  vec_orig.infobulle = "Modèle : l'original passe dans le calque « Modèles », visible mais non gravé"
  locale r2 = fenvec:ajouter(ui.rangee())
  r2.ancrage = "haut"
  r2.marge = 6
  r2.espacement = 8
  VECT_LIBELLE(r2, "Seuil", 48)
  vec_seuil = r2:ajouter(ui.curseur())
  vec_seuil.min = 1
  vec_seuil.max = 254
  vec_seuil.num = 128
  vec_seuil.largeurfixe = 120
  vec_seuil.infobulle = "Niveau de gris au-dessous duquel un pixel fait partie d'un trait (128 : moitié)"
  VECT_LIBELLE(r2, "Lissage", 64)
  vec_lissage = r2:ajouter(ui.curseur())
  vec_lissage.min = 0
  vec_lissage.max = 100
  vec_lissage.num = 60
  vec_lissage.largeurfixe = 110
  VECT_LIBELLE(r2, "Détail", 54)
  vec_detail = r2:ajouter(ui.curseur())
  vec_detail.min = 0
  vec_detail.max = 100
  vec_detail.num = 60
  vec_detail.largeurfixe = 110
  vec_detail.infobulle = "Bas : élimine les taches et les petits traits ; haut : garde les petits détails"
  vec_opts = r2:ajouter(ui.cases("Inverser"))
  vec_opts.infobulle = "Traits clairs sur fond sombre"
  locale esp = r2:ajouter(ui.etiquette(""))
  esp.poids = 1
  OUTIL_BOUTON(r2, "▶ Aperçu", @VECT_LANCER, "Recalculer avec ces réglages (seuil, lissage, détail, inversion)")
  OUTIL_BOUTON(r2, "✓ Créer les tracés", @VECT_CREER, "Ajouter les tracés à la planche, dans un calque en mode Ligne")
  vec_info = fenvec:ajouter(ui.etiquette(""))
  vec_info.ancrage = "bas"
  vec_toile = fenvec:ajouter(ui.toile{mode = "lecture"})
  vec_toile.ancrage = "centre"
  VECT_LANCER(nul)
retourner

procedure VECT_LIBELLE(parent, t, l)
  locale e = parent:ajouter(ui.etiquette(t))
  e.largeurfixe = l
retourner

procedure VECT_FERMEE(ev)
  globale fenvec
  fenvec = nul
retourner

fonction VECT_SELECTION()
  locale res = {}
  pour chaque id dans toile:selection()
    si id <> TETE_ID
      inserer id dans res
    finsi
  suivant
retourner res

fonction VECT_REGLAGES()
retourner {traits = vec_mode:selection() = 2, ;
           pas = {0.05, 0.08, 0.1, 0.15, 0.2, 0.3}[max(1, vec_res:selection())], ;
           seuil = nombre(vec_seuil.num), lissage = nombre(vec_lissage.num) / 100, ;
           detail = nombre(vec_detail.num) / 100, inverser = vec_opts:coche(1)}

procedure VECT_LANCER(ev)
  si VEC = nul ou fenvec = nul
    retourner
  finsi
  vec_info.libelle = "Vectorisation…"
  locale t0 = horodatage()
  locale res = nul
  essayer
    res = VECT_CALCULER(VEC.ids, VECT_REGLAGES())
  capturer e
    vec_info.libelle = "Échec : " + e
    retourner
  finessayer
  VEC.resultat = res
  && aperçu : l'image analysée (noir et blanc) et les tracés en rouge par-dessus
  locale z = res.zone
  locale morceaux = {}
  pour chaque p dans res.polys
    inserer VECT_CHEMIN(p.points, p.ferme) dans morceaux
  suivant
  locale svg = "<svg xmlns='http://www.w3.org/2000/svg' width='" + FN(z.largeur) + "mm' height='" + FN(z.hauteur) + ;
               "mm' viewBox='" + FN(z.x) + " " + FN(z.y) + " " + FN(z.largeur) + " " + FN(z.hauteur) + "'>" + ;
               "<image x='" + FN(z.x) + "' y='" + FN(z.y) + "' width='" + FN(z.largeur) + "' height='" + FN(z.hauteur) + ;
               "' href='" + res.apercu + "' preserveAspectRatio='none' opacity='0.35'/>" + ;
               "<path d='" + joindre(morceaux, " ") + "' fill='none' stroke='#dc2626' stroke-width='" + ;
               FN(max(0.05, min(z.largeur, z.hauteur) / 400)) + "'/></svg>"
  vec_toile:chargersvg(svg)
  vec_toile:ajuster()
  vec_info.libelle = taille(res.polys) + " tracé(s) · " + FN2(res.longueur) + " mm de trait · analyse " + ;
                     res.largeur_px + " × " + res.hauteur_px + " px (" + FN(res.pas) + " mm) · " + ;
                     arrondi((horodatage() - t0) * 1000) + " ms" + res.note
retourner

procedure VECT_CREER(ev)
  si VEC = nul ou VEC.resultat = nul ou taille(VEC.resultat.polys) = 0
    ETAT("Rien à créer : aucun tracé trouvé (essayez un autre seuil ou l'inversion).")
    retourner
  finsi
  locale res = VEC.resultat
  locale c = CALQUE_LIGNE_VECT()
  locale morceaux = {}
  pour chaque p dans res.polys
    inserer VECT_CHEMIN(p.points, p.ferme) dans morceaux
  suivant
  locale ids = {}
  && une forme par tracé tant qu'ils sont peu nombreux, sinon une seule forme
  si taille(morceaux) <= 300
    pour chaque m dans morceaux
      inserer toile:ajouter{genre = "chemin", chemin = m, calque = c.nom, selectionner = faux} dans ids
    suivant
  sinon
    inserer toile:ajouter{genre = "chemin", chemin = joindre(morceaux, " "), calque = c.nom, selectionner = faux} dans ids
  finsi
  pour chaque id dans ids
    COLORER_FORME(id, c)
  suivant
  && l'original
  locale o = vec_orig:selection()
  si o = 1
    locale cm = CALQUE_MODELES()
    pour chaque id dans VEC.ids
      COLORER_FORME(id, cm)
    suivant
  sinonsi o = 2
    toile:supprimer(VEC.ids)
  finsi
  si taille(ids) > 1
    toile:selectionner(ids)
    toile:grouper()
  sinon
    toile:selectionner(ids)
  finsi
  SELECTION_AFFICHER()
  INVALIDER_JOB(nul)
  locale msg = "Vectorisation : " + taille(res.polys) + " tracé(s), " + FN2(res.longueur) + " mm, dans le calque « " + c.nom + " » (mode Ligne)" + ;
               sisinon(o = 1, ", original dans le calque « Modèles » (non gravé)", sisinon(o = 2, ", original supprimé", "")) + "."
  ETAT(msg)
  JOURNAL(msg, "etape")
  fenvec:fermer()
retourner

&& premier calque en mode Ligne (créé au besoin) : les tracés y sont suivis par le laser
fonction CALQUE_LIGNE_VECT()
  si CALQUES[CALQUE_SEL].mode = "Ligne"
    retourner CALQUES[CALQUE_SEL]
  finsi
  pour chaque c dans CALQUES
    si c.mode = "Ligne"
      retourner c
    finsi
  suivant
  locale c = CALQUE_NEUF("Tracés", PALETTE[min(taille(PALETTE), taille(CALQUES) + 1)], "Ligne")
  inserer c dans CALQUES
  CALQUES_AFFICHER()
retourner c

&& calque des originaux vectorisés : visible, jamais gravé
fonction CALQUE_MODELES()
  pour chaque c dans CALQUES
    si c.nom = "Modèles"
      retourner c
    finsi
  suivant
  locale c = CALQUE_NEUF("Modèles", "#9ca3af", "Image")
  c.sortie = faux
  inserer c dans CALQUES
  CALQUES_AFFICHER()
retourner c

&& chemin SVG d'une polyligne {x1, y1, x2, y2, …}
fonction VECT_CHEMIN(pts, ferme)
  locale s = {"M" + FN(pts[1]) + " " + FN(pts[2])}
  locale i = 3
  tantque i < taille(pts)
    inserer "L" + FN(pts[i]) + " " + FN(pts[i + 1]) dans s
    i += 2
  fintantque
  si ferme
    inserer "Z" dans s
  finsi
retourner joindre(s, " ")

&& ------------------------------------------------------------------------------ calcul

&& ids : formes à vectoriser ; o : {traits, pas, seuil, lissage, detail, inverser}
&& résultat : {polys = {{points, ferme}}, longueur, zone, pas, largeur_px, hauteur_px, apercu, note}
fonction VECT_CALCULER(ids, o)
  toile:selectionner(ids)
  locale b = toile:boite()
  si b = nul ou b.largeur <= 0 ou b.hauteur <= 0
    erreur "sélection vide"
  finsi
  && marge d'un millimètre : les contours ne touchent pas le bord de l'image analysée
  locale zone = {x = b.x - 1, y = b.y - 1, largeur = b.largeur + 2, hauteur = b.hauteur + 2}
  locale pas = o.pas
  locale cote_max = sisinon(o.traits, 1200, 3000)
  locale note = ""
  si max(zone.largeur, zone.hauteur) / pas > cote_max
    pas = max(zone.largeur, zone.hauteur) / cote_max
    note = " · résolution ramenée à " + FN(pas) + " mm (sélection grande)"
  finsi
  locale w = max(8, plafond(zone.largeur / pas))
  locale h = max(8, plafond(zone.hauteur / pas))
  zone.largeur = w * pas
  zone.hauteur = h * pas
  locale avec_image = faux
  pour chaque id dans ids
    si toile:forme(id).genre = "image"
      avec_image = vrai
    finsi
  suivant
  locale stamp = entier(horodatage() * 1000) % 100000000
  locale png = fichier.joindre(DOSSIER_TEMP, "vect_" + stamp + ".png")
  toile:rendu(png, w, h, {x = zone.x, y = zone.y, largeur = zone.largeur, hauteur = zone.hauteur, ;
                          ids = ids, noir = non avec_image, images = vrai})
  && noir et blanc : 255 = trait, 0 = fond
  locale prep = dessin.preparer(dessin.lire(png), {largeur = w, hauteur = h, methode = "seuil", ;
                                                   seuil = o.seuil, inverser = o.inverser})
  locale bmp = fichier.joindre(DOSSIER_TEMP, "vect_" + stamp + ".bmp")
  prep.image:enregistrer(bmp)
  locale polys = {}
  si o.traits
    polys = VECT_TRAITS(prep.valeurs, w, h, o)
  sinon
    polys = VECT_CONTOURS(bmp, w, o)
  finsi
  && pixels → millimètres de la planche
  locale longueur = 0
  pour chaque p dans polys
    locale pts = p.points
    locale i = 1
    tantque i < taille(pts)
      pts[i] = arrondi(zone.x + pts[i] * pas, 3)
      pts[i + 1] = arrondi(zone.y + pts[i + 1] * pas, 3)
      si i > 1
        longueur += racine((pts[i] - pts[i - 2]) ^ 2 + (pts[i + 1] - pts[i - 1]) ^ 2)
      finsi
      i += 2
    fintantque
  suivant
  toile:selectionner(ids)
retourner {polys = polys, longueur = longueur, zone = zone, pas = pas, largeur_px = w, hauteur_px = h, apercu = bmp, note = note}

&& Contours : vectorisation de Kaléido (pub.vectoriser), puis aplatissement des courbes
&& par la toile d'aperçu. Coordonnées rendues en pixels de l'image analysée.
fonction VECT_CONTOURS(bmp, w, o)
  globale pub
  si pub = nul
    pub = paquet("publication")
  finsi
  locale svg = pub.vectoriser(bmp, {mode = sisinon(o.lissage < 0.15, "technique", "mono"), couleurs = 2, ;
                                    lissage = o.lissage, detail = o.detail})
  locale t = dessin.taillesvg(svg)
  locale k = 1
  si t <> nul et t.largeur > 0
    k = w / t.largeur
  finsi
  vec_toile:chargersvg(svg)
  locale cts = vec_toile:contours(nul, max(0.05, 0.2 / k))
  vec_toile:vider()
  locale res = {}
  pour chaque ct dans cts
    si taille(ct.points) >= 6
      locale pts = {}
      pour chaque v dans ct.points
        inserer v * k dans pts
      suivant
      inserer {points = pts, ferme = vrai} dans res
    finsi
  suivant
retourner res

&& Traits : squelette d'un pixel d'épaisseur (Zhang-Suen), suivi des pixels en polylignes,
&& élagage des barbules, simplification (Douglas-Peucker) et lissage.
fonction VECT_TRAITS(vals, w, h, o)
  locale W2 = w + 2
  locale H2 = h + 2
  locale B = {}
  pour i = 1 a W2 * H2
    B[i] = 0
  suivant
  locale encre = {}
  pour y = 0 a h - 1
    locale base_src = y * w
    locale base_dst = (y + 1) * W2 + 1
    pour x = 0 a w - 1
      si vals[base_src + x + 1] > 127
        B[base_dst + x + 1] = 1
        inserer base_dst + x + 1 dans encre
      finsi
    suivant
  suivant
  si taille(encre) = 0
    retourner {}
  finsi
  VECT_AMINCIR(B, W2, encre)
  locale lignes = VECT_SUIVRE(B, W2, H2)
  && élagage et simplification (en pixels)
  locale lmin = 2 + (1 - o.detail) * 10
  locale tol = 0.35 + o.lissage * 0.9
  locale res = {}
  pour chaque l dans lignes
    locale pts = l.points
    && les petits morceaux entre deux embranchements sont gardés (sinon le trait serait coupé)
    si non l.libre ou VECT_LONGUEUR(pts) >= lmin
      si o.lissage > 0.05
        pts = VECT_LISSER(pts, l.ferme, entier(1 + o.lissage * 3))
      finsi
      pts = VECT_SIMPLIFIER(pts, tol)
      si taille(pts) >= 4
        inserer {points = pts, ferme = l.ferme} dans res
      finsi
    finsi
  suivant
retourner res

&& Zhang-Suen sur une grille bordée de zéros (largeur W2) ; « encre » : indices des pixels à 1.
&& Seuls les pixels de bord, puis les voisins des pixels effacés, sont réexaminés.
procedure VECT_AMINCIR(B, W2, encre)
  locale V = {-W2, -W2 + 1, 1, W2 + 1, W2, W2 - 1, -1, -W2 - 1}   && P2…P9, sens horaire depuis le nord
  locale cand = {}
  pour chaque p dans encre
    si B[p - W2] = 0 ou B[p + 1] = 0 ou B[p + W2] = 0 ou B[p - 1] = 0
      inserer p dans cand
    finsi
  suivant
  locale change = vrai
  tantque change
    change = faux
    pour etape = 1 a 2
      locale effacer = {}
      pour chaque p dans cand
        si B[p] = 1
          locale p2 = B[p + V[1]]
          locale p3 = B[p + V[2]]
          locale p4 = B[p + V[3]]
          locale p5 = B[p + V[4]]
          locale p6 = B[p + V[5]]
          locale p7 = B[p + V[6]]
          locale p8 = B[p + V[7]]
          locale p9 = B[p + V[8]]
          locale nb = p2 + p3 + p4 + p5 + p6 + p7 + p8 + p9
          si nb >= 2 et nb <= 6
            locale a = 0
            si p2 = 0 et p3 = 1
              a += 1
            finsi
            si p3 = 0 et p4 = 1
              a += 1
            finsi
            si p4 = 0 et p5 = 1
              a += 1
            finsi
            si p5 = 0 et p6 = 1
              a += 1
            finsi
            si p6 = 0 et p7 = 1
              a += 1
            finsi
            si p7 = 0 et p8 = 1
              a += 1
            finsi
            si p8 = 0 et p9 = 1
              a += 1
            finsi
            si p9 = 0 et p2 = 1
              a += 1
            finsi
            si a = 1
              si etape = 1
                si p2 * p4 * p6 = 0 et p4 * p6 * p8 = 0
                  inserer p dans effacer
                finsi
              sinon
                si p2 * p4 * p8 = 0 et p2 * p6 * p8 = 0
                  inserer p dans effacer
                finsi
              finsi
            finsi
          finsi
        finsi
      suivant
      si taille(effacer) > 0
        change = vrai
        pour chaque p dans effacer
          B[p] = 0
        suivant
        && prochains candidats : les pixels d'encre voisins des pixels effacés
        locale vu = {}
        locale nouv = {}
        pour chaque p dans effacer
          pour chaque d dans V
            locale q = p + d
            si B[q] = 1 et vu[q] = nul
              vu[q] = vrai
              inserer q dans nouv
            finsi
          suivant
        suivant
        && les candidats non effacés de cette étape restent à examiner à l'étape suivante
        pour chaque p dans cand
          si B[p] = 1 et vu[p] = nul
            vu[p] = vrai
            inserer p dans nouv
          finsi
        suivant
        cand = nouv
      finsi
    suivant
  fintantque
retourner

&& Suivi du squelette : polylignes {points (pixels), ferme, libre}.
&& Nombre de branches d'un pixel : composantes 8-connexes de ses voisins (un escalier N + E
&& compte pour une seule branche). Nœuds : extrémités (1), points isolés (0), embranchements (≥ 3).
fonction VECT_BRANCHES(B, p, R)
  locale ring = {}
  pour k = 1 a 8
    ring[k] = B[p + R[k]]
  suivant
  && une diagonale vide entre deux voisins orthogonaux pleins les relie
  pour chaque k dans {2, 4, 6, 8}
    si ring[k] = 0 et ring[k - 1] = 1 et ring[(k % 8) + 1] = 1
      ring[k] = 1
    finsi
  suivant
  locale n = 0
  locale total = 0
  pour k = 1 a 8
    total += ring[k]
    si ring[k] = 0 et ring[(k % 8) + 1] = 1
      n += 1
    finsi
  suivant
  si total = 8
    retourner 1
  finsi
retourner n

fonction VECT_SUIVRE(B, W2, H2)
  locale ANNEAU = {-W2, -W2 + 1, 1, W2 + 1, W2, W2 - 1, -1, -W2 - 1}  && anneau N, NE, E, SE, S, SO, O, NO
  locale V = {-W2, 1, W2, -1, -W2 + 1, W2 + 1, W2 - 1, -W2 - 1}  && 4-voisins d'abord
  && marches d'escalier : un pixel dont tous les voisins se touchent entre eux (une seule
  && branche) n'est pas une extrémité s'il en a au moins trois, ou deux orthogonaux (N + E,
  && E + S, S + O, O + N) : il est redondant et ferait une fausse barbule d'un pixel.
  pour i = W2 + 2 a W2 * (H2 - 1) - 1
    si B[i] = 1
      locale n8 = 0
      pour chaque d dans V
        n8 += B[i + d]
      suivant
      si n8 >= 2 et VECT_BRANCHES(B, i, ANNEAU) = 1
        si n8 >= 3 ou ((B[i - W2] + B[i + W2] = 1) et (B[i + 1] + B[i - 1] = 1))
          B[i] = 0
        finsi
      finsi
    finsi
  suivant
  locale br = {}
  locale pixels = {}
  pour i = W2 + 2 a W2 * (H2 - 1) - 1
    si B[i] = 1
      br[i] = VECT_BRANCHES(B, i, ANNEAU)
      inserer i dans pixels
    finsi
  suivant
  locale vu = {}
  locale res = {}
  && depuis chaque nœud (branches ≠ 2), une marche par voisin non encore parcouru
  pour chaque p dans pixels
    si br[p] <> 2
      vu[p] = vrai
      pour chaque d dans V
        locale q = p + d
        si B[q] = 1 et vu[q] = nul
          locale chemin = {p, q}
          locale cour = q
          tantque br[cour] = 2 et vu[cour] = nul
            vu[cour] = vrai
            locale suiv = 0
            pour chaque d2 dans V
              locale r = cour + d2
              si suiv = 0 et B[r] = 1 et (vu[r] = nul ou (br[r] <> 2 et r <> chemin[taille(chemin) - 1] et r <> p))
                suiv = r
              finsi
            suivant
            si suiv = 0
              sortir
            finsi
            inserer suiv dans chemin
            cour = suiv
          fintantque
          si br[cour] <> 2
            vu[cour] = vrai
          finsi
          inserer {points = VECT_COORD(chemin, W2), ferme = faux, libre = br[p] <= 1 ou br[cour] <= 1} dans res
        finsi
      suivant
    finsi
  suivant
  && boucles fermées restantes (cercles, contours sans extrémité)
  pour chaque p dans pixels
    si vu[p] = nul
      locale chemin = {p}
      vu[p] = vrai
      locale cour = p
      locale avance = vrai
      tantque avance
        avance = faux
        pour chaque d dans V
          locale r = cour + d
          si non avance et B[r] = 1 et vu[r] = nul
            vu[r] = vrai
            inserer r dans chemin
            cour = r
            avance = vrai
          finsi
        suivant
      fintantque
      locale ferme = faux
      pour chaque d dans V
        si cour + d = p
          ferme = vrai
        finsi
      suivant
      si taille(chemin) >= 2
        inserer {points = VECT_COORD(chemin, W2), ferme = ferme, libre = vrai} dans res
      finsi
    finsi
  suivant
retourner res

&& indices de la grille bordée → {x1, y1, …} au centre des pixels de l'image
fonction VECT_COORD(chemin, W2)
  locale pts = {}
  pour chaque i dans chemin
    locale y = entier((i - 1) / W2)
    locale x = (i - 1) - y * W2
    inserer x - 0.5 dans pts
    inserer y - 0.5 dans pts
  suivant
retourner pts

fonction VECT_LONGUEUR(pts)
  locale l = 0
  locale i = 3
  tantque i < taille(pts)
    l += racine((pts[i] - pts[i - 2]) ^ 2 + (pts[i + 1] - pts[i - 1]) ^ 2)
    i += 2
  fintantque
retourner l

&& moyenne glissante (extrémités d'un tracé ouvert conservées)
fonction VECT_LISSER(pts, ferme, iterations)
  locale n = taille(pts) / 2
  si n < 3
    retourner pts
  finsi
  pour it = 1 a iterations
    locale nv = {}
    pour i = 1 a n
      si non ferme et (i = 1 ou i = n)
        inserer pts[2 * i - 1] dans nv
        inserer pts[2 * i] dans nv
      sinon
        locale a = sisinon(i = 1, n, i - 1)
        locale c = sisinon(i = n, 1, i + 1)
        locale mx = (pts[2 * a - 1] + 2 * pts[2 * i - 1] + pts[2 * c - 1]) / 4
        locale my = (pts[2 * a] + 2 * pts[2 * i] + pts[2 * c]) / 4
        inserer mx dans nv
        inserer my dans nv
      finsi
    suivant
    pts = nv
  suivant
retourner pts

&& Douglas-Peucker (itératif) ; tol en pixels
fonction VECT_SIMPLIFIER(pts, tol)
  locale n = taille(pts) / 2
  si n <= 2
    retourner pts
  finsi
  locale garder = {}
  garder[1] = vrai
  garder[n] = vrai
  locale pile = {{1, n}}
  tantque taille(pile) > 0
    locale seg = pile[taille(pile)]
    retirer de pile
    locale i0 = seg[1]
    locale i1 = seg[2]
    locale ax = pts[2 * i0 - 1]
    locale ay = pts[2 * i0]
    locale dx = pts[2 * i1 - 1] - ax
    locale dy = pts[2 * i1] - ay
    locale l2 = dx * dx + dy * dy
    locale dmax = 0
    locale imax = 0
    pour i = i0 + 1 a i1 - 1
      locale px = pts[2 * i - 1] - ax
      locale py = pts[2 * i] - ay
      locale dd = 0
      si l2 = 0
        dd = racine(px * px + py * py)
      sinon
        dd = abs(px * dy - py * dx) / racine(l2)
      finsi
      si dd > dmax
        dmax = dd
        imax = i
      finsi
    suivant
    si dmax > tol
      garder[imax] = vrai
      inserer {i0, imax} dans pile
      inserer {imax, i1} dans pile
    finsi
  fintantque
  locale res = {}
  pour i = 1 a n
    si garder[i]
      inserer pts[2 * i - 1] dans res
      inserer pts[2 * i] dans res
    finsi
  suivant
retourner res
