&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& Laser Lexis+ : projets, importation d'images, de SVG, de DXF et de G-code.

&& ============================================================================ projets

procedure NOUVEAU_PROJET(ev)
  si GR.travail
    retourner
  finsi
  si taille(toile:formes()) > 1 et non ui.confirmer("Effacer la planche ?", "question")
    retourner
  finsi
  toile:vider()
  TETE_CREER()
  PROJET = ""
  JOB = nul
  fen.titre = APP_NOM
  ETAT("Nouvelle planche.")
retourner

procedure ENREGISTRER_PROJET(ev)
  locale p = ui.enregistrerfichier{titre = "Enregistrer le projet", dossier = REG.dossier, ;
                                   nom = sisinon(PROJET = "", "projet.laser", fichier.nom(PROJET)), filtre = "*.laser"}
  si p = nul
    retourner
  finsi
  si minuscule(fichier.extension(p)) <> "laser" et minuscule(fichier.extension(p)) <> ".laser"
    p = p + ".laser"
  finsi
  essayer
    PROJET_ECRIRE(p)
    REG.dossier = fichier.dossier(p)
    ECRIRE_REGLAGES()
  capturer e
    ui.alerte("Enregistrement impossible : " + e, "stop")
  finessayer
retourner

&& projet : JSON avec le dessin en SVG (images incorporées) et les réglages des calques
procedure PROJET_ECRIRE(p)
  locale svg = toile:svg{images = vrai, compact = vrai}
  locale d = {format = "laser-lexis", version = 1, calques = CALQUES, profil = PROFIL.nom, svg = svg, ;
              placement = PLACEMENT(), date = date() + " " + heure()}
  json.ecrire(p, d)
  PROJET = p
  fen.titre = APP_NOM + " — " + fichier.nom(p)
  ETAT("Projet enregistré : " + p)
retourner

procedure OUVRIR_PROJET(ev)
  locale p = ui.ouvrirfichier{titre = "Ouvrir un projet, une image, un SVG, un DXF ou un G-code", dossier = REG.dossier, ;
                              filtre = "*.laser;*.svg;*.dxf;*.png;*.jpg;*.jpeg;*.bmp;*.gif;*.gcode;*.nc;*.gc;*.ngc"}
  si p = nul
    retourner
  finsi
  OUVRIR_CHEMIN(p)
retourner

procedure OUVRIR_CHEMIN(p)
  REG.dossier = fichier.dossier(p)
  locale ext = minuscule(fichier.extension(p))
  si gauche(ext, 1) = "."
    ext = souschaine(ext, 2)
  finsi
  faire cas
  cas ext = "laser"
    CHARGER_PROJET(p)
  cas ext = "svg"
    IMPORTER_SVG_CHEMIN(p)
  cas ext = "dxf"
    IMPORTER_DXF_CHEMIN(p)
  cas contient({"png", "jpg", "jpeg", "bmp", "gif"}, ext)
    IMPORTER_IMAGE_CHEMIN(p)
  cas contient({"gcode", "nc", "gc", "ngc", "tap", "txt"}, ext)
    OUVRIR_GCODE_CHEMIN(p)
  autrement
    ETAT("Format non reconnu : " + p)
  fincas
  ECRIRE_REGLAGES()
retourner

procedure CHARGER_PROJET(p)
  locale d = nul
  essayer
    d = json.lire(p)
  capturer e
    ui.alerte("Projet illisible : " + e, "stop")
    retourner
  finessayer
  si d.format <> "laser-lexis"
    ui.alerte("Ce fichier n'est pas un projet Laser Lexis+.", "stop")
    retourner
  finsi
  toile:chargersvg(d.svg)
  toile:dimensions(PROFIL.largeur, PROFIL.hauteur)
  && réglages des calques (valeurs manquantes complétées)
  locale cl = {}
  pour chaque c0 dans d.calques
    locale c = CALQUE_NEUF(c0.nom, c0.couleur ou "#000000", c0.mode ou "Ligne")
    pour chaque k, v dans c0
      c[k] = v
    suivant
    inserer c dans cl
  suivant
  si taille(cl) > 0
    CALQUES = cl
  finsi
  && repère de tête de l'ancien enregistrement
  locale vieux = {}
  pour chaque fo dans toile:formes()
    si fo.calque = "Tête laser" ou fo.nom = "tete"
      inserer fo.id dans vieux
    finsi
  suivant
  si taille(vieux) > 0
    toile:calque("Tête laser", {verrouille = faux})
    pour chaque id dans vieux
      toile:modifier(id, {verrouille = faux})
    suivant
    toile:supprimer(vieux)
  finsi
  TETE_CREER()
  CALQUE_SEL = 1
  CALQUES_AFFICHER()
  CALQUE_VERS_UI()
  toile:ajuster()
  PROJET = p
  JOB = nul
  fen.titre = APP_NOM + " — " + fichier.nom(p)
  ETAT("Projet ouvert : " + p)
retourner

&& ============================================================================= images

procedure IMPORTER_IMAGE(ev)
  locale p = ui.ouvrirfichier{titre = "Importer une image", dossier = REG.dossier, filtre = "*.png;*.jpg;*.jpeg;*.bmp;*.gif"}
  si p <> nul
    REG.dossier = fichier.dossier(p)
    IMPORTER_IMAGE_CHEMIN(p)
  finsi
retourner

procedure IMPORTER_IMAGE_CHEMIN(p)
  locale img = nul
  essayer
    img = dessin.lire(p)
  capturer e
    ui.alerte("Image illisible : " + e, "stop")
    retourner
  finessayer
  && largeur par défaut : 80 % de la zone, proportions gardées
  locale lmax = PROFIL.largeur * 0.8
  locale hmax = PROFIL.hauteur * 0.8
  locale k = min(lmax / img.largeur, hmax / img.hauteur)
  locale l = arrondi(img.largeur * k, 1)
  locale h = arrondi(img.hauteur * k, 1)
  locale c = CALQUE_IMAGE()
  locale id = toile:ajouter{genre = "image", image = p, x = (PROFIL.largeur - l) / 2, y = (PROFIL.hauteur - h) / 2, ;
                            largeur = l, hauteur = h, calque = c.nom}
  toile:selectionner(id)
  SELECTION_AFFICHER()
  INVALIDER_JOB(nul)
  ETAT("Image importée : " + fichier.nom(p) + " (" + img.largeur + " × " + img.hauteur + " px), placée à " + l + " × " + h + " mm dans le calque « " + c.nom + " ».")
retourner

&& premier calque en mode Image (créé au besoin)
fonction CALQUE_IMAGE()
  pour i = 1 a taille(CALQUES)
    si CALQUES[i].mode = "Image"
      retourner CALQUES[i]
    finsi
  suivant
  locale c = CALQUE_NEUF("Image", "#000000", "Image")
  c.vitesse = 3000
  c.puissance = 70
  inserer c dans CALQUES position 1
  CALQUES_AFFICHER()
retourner c

&& calque des dessins importés : le calque choisi, sauf s'il est en mode Image
fonction CALQUE_VECTEUR()
  si CALQUES[CALQUE_SEL].mode <> "Image"
    retourner CALQUES[CALQUE_SEL]
  finsi
  pour chaque c dans CALQUES
    si c.mode = "Ligne"
      retourner c
    finsi
  suivant
retourner CALQUES[CALQUE_SEL]

&& ================================================================================ SVG

procedure IMPORTER_SVG(ev)
  locale p = ui.ouvrirfichier{titre = "Importer un SVG", dossier = REG.dossier, filtre = "*.svg"}
  si p <> nul
    REG.dossier = fichier.dossier(p)
    IMPORTER_SVG_CHEMIN(p)
  finsi
retourner

&& millimètres par unité d'un SVG : d'après width et viewBox de la balise <svg>
fonction SVG_ECHELLE(code)
  locale p = position("<svg", code)
  si p = 0
    retourner 25.4 / 96
  finsi
  locale fin_b = position(">", souschaine(code, p))
  locale balise = souschaine(code, p, fin_b)
  locale w = SVG_ATTR(balise, "width")
  locale vb = SVG_ATTR(balise, "viewBox")
  locale unite_mm = 25.4 / 96
  locale wnum = 0
  si w <> ""
    locale num = ""
    locale u = ""
    pour chaque ch dans caracteres(w)
      si position(ch, "0123456789.-") > 0 et u = ""
        num = num + ch
      sinon
        u = u + ch
      finsi
    suivant
    wnum = valeur(num)
    u = minuscule(rogner(u))
    faire cas
    cas u = "mm"
      unite_mm = 1
    cas u = "cm"
      unite_mm = 10
    cas u = "in"
      unite_mm = 25.4
    cas u = "pt"
      unite_mm = 25.4 / 72
    cas u = "pc"
      unite_mm = 25.4 / 6
    fincas
  finsi
  si vb <> "" et wnum > 0
    locale v = decouper(remplacertexte(rogner(vb), ",", " "), " ")
    locale vals = {}
    pour chaque s dans v
      si s <> ""
        inserer valeur(s) dans vals
      finsi
    suivant
    si taille(vals) = 4 et vals[3] > 0
      retourner wnum * unite_mm / vals[3]
    finsi
  finsi
retourner unite_mm

fonction SVG_ATTR(balise, nom)
  locale p = position(" " + nom + "=", balise)
  si p = 0
    p = position(car(10) + nom + "=", balise)
  finsi
  si p = 0
    retourner ""
  finsi
  locale reste = souschaine(balise, p + #nom + 2)
  locale q = gauche(reste, 1)
  reste = souschaine(reste, 2)
  locale f = position(q, reste)
  si f = 0
    retourner ""
  finsi
retourner gauche(reste, f - 1)

procedure IMPORTER_SVG_CHEMIN(p)
  locale code = ""
  essayer
    code = fichier.lire(p)
  capturer e
    ui.alerte("SVG illisible : " + e, "stop")
    retourner
  finessayer
  locale k = SVG_ECHELLE(code)
  && la toile d'aperçu sert à décoder le SVG
  apercu:chargersvg(code, fichier.dossier(p))
  locale formes = apercu:formes()
  apercu:vider()
  locale c = CALQUE_VECTEUR()
  locale ids = {}
  pour chaque fo dans formes
    si non fo.masque
      locale props = {}
      pour chaque cle, v dans fo
        si non contient({"ID", "CALQUE", "GROUPE", "X", "Y", "LARGEUR", "HAUTEUR", "VERROUILLE", "MASQUE", "X1", "Y1", "X2", "Y2"}, majuscule(cle))
          props[majuscule(cle)] = v
        finsi
      suivant
      props.selectionner = faux
      props.calque = c.nom
      si fo.genre = "texte" et fo.taille <> nul
        props.taille = fo.taille * k
      finsi
      locale id = toile:ajouter(props)
      && la boîte d'origine, mise à l'échelle
      si fo.genre <> "chemin" et fo.genre <> "ligne"
        toile:modifier(id, {largeur = max(0.05, fo.largeur * k), hauteur = max(0.05, fo.hauteur * k)})
      sinon
        toile:modifier(id, {largeur = max(0.05, fo.largeur * k), hauteur = max(0.05, fo.hauteur * k)})
      finsi
      toile:modifier(id, {x = fo.x * k, y = fo.y * k})
      inserer id dans ids
    finsi
  suivant
  si taille(ids) = 0
    ETAT("Aucune forme trouvée dans " + fichier.nom(p))
    retourner
  finsi
  pour chaque id dans ids
    locale fo = toile:forme(id)
    si fo.genre <> "image"
      COLORER_FORME(id, c)
    finsi
  suivant
  toile:selectionner(ids)
  AJUSTER_IMPORT(ids)
  INVALIDER_JOB(nul)
  ETAT("SVG importé : " + taille(ids) + " forme(s) dans le calque « " + c.nom + " » (1 unité = " + arrondi(k, 4) + " mm).")
retourner

&& réduit l'importation si elle dépasse la zone de travail, et la centre
procedure AJUSTER_IMPORT(ids)
  toile:selectionner(ids)
  locale b = toile:boite()
  si b = nul
    retourner
  finsi
  locale kmax = min(PROFIL.largeur * 0.95 / max(0.01, b.largeur), PROFIL.hauteur * 0.95 / max(0.01, b.hauteur))
  locale kx = 1
  si kmax < 1
    kx = kmax
    JOURNAL("Importation réduite à " + arrondi(kx * 100, 1) + " % pour tenir dans la zone de travail.", "avertissement")
  finsi
  && centrée sur la zone de travail (à déplacer ensuite, ou « Position et taille »)
  locale nx = (PROFIL.largeur - b.largeur * kx) / 2
  locale ny = (PROFIL.hauteur - b.hauteur * kx) / 2
  pour chaque id dans ids
    locale fo = toile:forme(id)
    si fo <> nul
      si kx < 1
        locale props = {largeur = max(0.05, fo.largeur * kx), hauteur = max(0.05, fo.hauteur * kx)}
        si fo.genre = "texte"
          props.taille = max(1, (fo.taille ou 10) * kx)
          props.hauteur = nul
        finsi
        toile:modifier(id, props)
      finsi
      toile:modifier(id, {x = nx + (fo.x - b.x) * kx, y = ny + (fo.y - b.y) * kx})
    finsi
  suivant
  SELECTION_AFFICHER()
retourner

&& ================================================================================ DXF

procedure IMPORTER_DXF(ev)
  locale p = ui.ouvrirfichier{titre = "Importer un DXF", dossier = REG.dossier, filtre = "*.dxf"}
  si p <> nul
    REG.dossier = fichier.dossier(p)
    IMPORTER_DXF_CHEMIN(p)
  finsi
retourner

&& lit un DXF (ASCII) : {chemins = {{points = {x, y, …}, ferme}}, unite_mm, ignores}
fonction DXF_LIRE(texte)
  locale lignes = decouper(remplacertexte(texte, car(13), ""), car(10))
  locale paires = {}
  locale i = 1
  tantque i < taille(lignes)
    inserer {valeur(rogner(lignes[i])), rogner(lignes[i + 1])} dans paires
    i += 2
  fintantque
  locale res = {chemins = {}, unite_mm = 1, ignores = {}}
  && unités ($INSUNITS)
  pour i = 1 a taille(paires) - 2
    si paires[i][1] = 9 et paires[i][2] = "$INSUNITS"
      locale u = valeur(paires[i + 1][2])
      faire cas
      cas u = 1
        res.unite_mm = 25.4
      cas u = 2
        res.unite_mm = 304.8
      cas u = 5
        res.unite_mm = 10
      cas u = 6
        res.unite_mm = 1000
      fincas
      sortir
    finsi
  suivant
  && entités
  locale dans_ent = faux
  locale ent = nul
  locale poly = nul
  i = 1
  tantque i <= taille(paires)
    locale cd = paires[i][1]
    locale v = paires[i][2]
    si cd = 2 et v = "ENTITIES"
      dans_ent = vrai
    sinonsi cd = 0
      si ent <> nul
        DXF_ENTITE(res, ent, poly)
        si ent.genre = "POLYLINE"
          poly = ent
        sinonsi ent.genre = "SEQEND"
          poly = nul
        finsi
      finsi
      ent = nul
      si v = "ENDSEC"
        dans_ent = faux
      sinonsi dans_ent
        ent = {genre = v, xs = {}, ys = {}, bulges = {}, d = {}}
      finsi
    sinonsi ent <> nul
      si cd = 10
        inserer valeur(v) dans ent.xs
        inserer 0 dans ent.bulges
      sinonsi cd = 20
        inserer valeur(v) dans ent.ys
      sinonsi cd = 42 et taille(ent.bulges) > 0
        ent.bulges[taille(ent.bulges)] = valeur(v)
      sinon
        ent.d[cd] = v
      finsi
    finsi
    i += 1
  fintantque
retourner res

procedure DXF_ENTITE(res, ent, poly)
  locale g = ent.genre
  faire cas
  cas g = "LINE"
    inserer {points = {valeur(ent.xs[1]), valeur(ent.ys[1]), valeur(ent.d[11]), valeur(ent.d[21])}, ferme = faux} dans res.chemins
  cas g = "LWPOLYLINE"
    locale ferme = binaire.et(entier(valeur(ent.d[70] ou "0")), 1) = 1
    inserer {points = DXF_BULGES(ent.xs, ent.ys, ent.bulges, ferme), ferme = ferme} dans res.chemins
  cas g = "POLYLINE"
    ent.ferme = binaire.et(entier(valeur(ent.d[70] ou "0")), 1) = 1
    ent.vx = {}
    ent.vy = {}
    ent.vb = {}
  cas g = "VERTEX"
    si poly <> nul et taille(ent.xs) > 0
      inserer ent.xs[1] dans poly.vx
      inserer ent.ys[1] dans poly.vy
      inserer valeur(ent.d[42] ou "0") dans poly.vb
    finsi
  cas g = "SEQEND"
    si poly <> nul et taille(poly.vx) >= 2
      inserer {points = DXF_BULGES(poly.vx, poly.vy, poly.vb, poly.ferme), ferme = poly.ferme} dans res.chemins
    finsi
  cas g = "CIRCLE"
    inserer {points = DXF_ARC(ent.xs[1], ent.ys[1], valeur(ent.d[40]), 0, 360), ferme = vrai} dans res.chemins
  cas g = "ARC"
    inserer {points = DXF_ARC(ent.xs[1], ent.ys[1], valeur(ent.d[40]), valeur(ent.d[50]), valeur(ent.d[51])), ferme = faux} dans res.chemins
  cas g = "ELLIPSE"
    locale cx = ent.xs[1]
    locale cy = ent.ys[1]
    locale ax = valeur(ent.d[11])
    locale ay = valeur(ent.d[21])
    locale rap = valeur(ent.d[40] ou "1")
    locale t0 = valeur(ent.d[41] ou "0")
    locale t1 = valeur(ent.d[42] ou "6.283185307")
    si t1 <= t0
      t1 += 2 * pi()
    finsi
    locale ra = racine(ax * ax + ay * ay)
    locale ang = atan(ay, ax)
    locale n = max(24, entier((t1 - t0) / (2 * pi()) * 96))
    locale pts = {}
    pour k = 0 a n
      locale t = t0 + (t1 - t0) * k / n
      locale ex = ra * cos(t)
      locale ey = ra * rap * sin(t)
      inserer cx + ex * cos(ang) - ey * sin(ang) dans pts
      inserer cy + ex * sin(ang) + ey * cos(ang) dans pts
    suivant
    inserer {points = pts, ferme = abs(t1 - t0 - 2 * pi()) < 0.001} dans res.chemins
  cas g = "SPLINE"
    && approximation : polygone de contrôle lissé (B-spline uniforme quadratique)
    locale n = taille(ent.xs)
    si n >= 2
      locale pts = {ent.xs[1], ent.ys[1]}
      pour k = 1 a n - 2
        pour s = 1 a 8
          locale t = s / 8
          locale ax1 = (ent.xs[k] + ent.xs[k + 1]) / 2
          locale ay1 = (ent.ys[k] + ent.ys[k + 1]) / 2
          locale bx1 = (ent.xs[k + 1] + ent.xs[k + 2]) / 2
          locale by1 = (ent.ys[k + 1] + ent.ys[k + 2]) / 2
          locale qx = (1 - t) * (1 - t) * ax1 + 2 * (1 - t) * t * ent.xs[k + 1] + t * t * bx1
          locale qy = (1 - t) * (1 - t) * ay1 + 2 * (1 - t) * t * ent.ys[k + 1] + t * t * by1
          inserer qx dans pts
          inserer qy dans pts
        suivant
      suivant
      inserer ent.xs[n] dans pts
      inserer ent.ys[n] dans pts
      inserer {points = pts, ferme = faux} dans res.chemins
    finsi
  cas g = "POINT" ou g = "TEXT" ou g = "MTEXT" ou g = "INSERT" ou g = "HATCH" ou g = "DIMENSION" ou g = "SOLID"
    si non contient(res.ignores, g)
      inserer g dans res.ignores
    finsi
  fincas
retourner

fonction DXF_ARC(cx, cy, r, a0, a1)
  si a1 <= a0
    a1 += 360
  finsi
  locale n = max(8, entier((a1 - a0) / 3))
  locale pts = {}
  pour k = 0 a n
    locale a = (a0 + (a1 - a0) * k / n) * pi() / 180
    inserer cx + r * cos(a) dans pts
    inserer cy + r * sin(a) dans pts
  suivant
retourner pts

&& sommets d'une polyligne avec renflements (bulge = tan(angle / 4))
fonction DXF_BULGES(xs, ys, bulges, ferme)
  locale pts = {}
  locale n = min(taille(xs), taille(ys))
  locale dern = sisinon(ferme, n, n - 1)
  inserer xs[1] dans pts
  inserer ys[1] dans pts
  pour i = 1 a dern
    locale j = sisinon(i = n, 1, i + 1)
    locale b = bulges[i] ou 0
    si abs(b) > 0.0001
      locale x1 = xs[i]
      locale y1 = ys[i]
      locale x2 = xs[j]
      locale y2 = ys[j]
      locale th = 4 * atan(b)
      locale cdist = racine((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
      si cdist > 0
        locale r = cdist / (2 * sin(th / 2))
        locale mx = (x1 + x2) / 2
        locale my = (y1 + y2) / 2
        locale hd = r * cos(th / 2)
        locale ux = -(y2 - y1) / cdist
        locale uy = (x2 - x1) / cdist
        locale cx = mx + ux * hd
        locale cy = my + uy * hd
        locale a1 = atan(y1 - cy, x1 - cx)
        locale nseg = max(4, entier(abs(th) * 180 / pi() / 4))
        pour k = 1 a nseg
          locale a = a1 + th * k / nseg
          inserer cx + abs(r) * cos(a) dans pts
          inserer cy + abs(r) * sin(a) dans pts
        suivant
      finsi
    sinon
      si j <> 1 ou non ferme
        inserer xs[j] dans pts
        inserer ys[j] dans pts
      finsi
    finsi
  suivant
retourner pts

procedure IMPORTER_DXF_CHEMIN(p)
  locale d = nul
  essayer
    d = DXF_LIRE(fichier.lire(p))
  capturer e
    ui.alerte("DXF illisible : " + e, "stop")
    retourner
  finessayer
  si taille(d.chemins) = 0
    ui.alerte("Aucune ligne, polyligne, cercle ou arc trouvé dans ce DXF (format binaire ou blocs seulement ?).", "attention")
    retourner
  finsi
  && boîte, puis repère de la planche (Y inversé), unités en mm
  locale k = d.unite_mm
  locale x0 = 1e18
  locale y0 = 1e18
  locale x1 = -1e18
  locale y1 = -1e18
  pour chaque ch dans d.chemins
    locale pts = ch.points
    locale i = 1
    tantque i < taille(pts)
      x0 = min(x0, pts[i])
      x1 = max(x1, pts[i])
      y0 = min(y0, pts[i + 1])
      y1 = max(y1, pts[i + 1])
      i += 2
    fintantque
  suivant
  locale c = CALQUE_VECTEUR()
  locale ids = {}
  locale morceaux = {}
  pour chaque ch dans d.chemins
    locale pts = ch.points
    locale seg = {"M" + FN((pts[1] - x0) * k) + " " + FN((y1 - pts[2]) * k)}
    locale i = 3
    tantque i < taille(pts)
      inserer "L" + FN((pts[i] - x0) * k) + " " + FN((y1 - pts[i + 1]) * k) dans seg
      i += 2
    fintantque
    si ch.ferme
      inserer "Z" dans seg
    finsi
    inserer joindre(seg, " ") dans morceaux
  suivant
  && une forme par entité tant qu'elles sont peu nombreuses, sinon une seule forme
  si taille(morceaux) <= 400
    pour chaque m dans morceaux
      inserer toile:ajouter{genre = "chemin", chemin = m, calque = c.nom, selectionner = faux} dans ids
    suivant
  sinon
    inserer toile:ajouter{genre = "chemin", chemin = joindre(morceaux, " "), calque = c.nom, selectionner = faux} dans ids
  finsi
  pour chaque id dans ids
    COLORER_FORME(id, c)
  suivant
  AJUSTER_IMPORT(ids)
  INVALIDER_JOB(nul)
  locale msg = "DXF importé : " + taille(d.chemins) + " élément(s), " + FN2((x1 - x0) * k) + " × " + FN2((y1 - y0) * k) + " mm, calque « " + c.nom + " »."
  si taille(d.ignores) > 0
    msg = msg + " Ignorés : " + joindre(d.ignores, ", ") + "."
  finsi
  ETAT(msg)
  JOURNAL(msg, "etape")
retourner

&& ============================================================================ G-code

procedure OUVRIR_GCODE(ev)
  locale p = ui.ouvrirfichier{titre = "Ouvrir un fichier G-code", dossier = REG.dossier, filtre = "*.gcode;*.nc;*.gc;*.ngc;*.tap;*.txt"}
  si p <> nul
    REG.dossier = fichier.dossier(p)
    OUVRIR_GCODE_CHEMIN(p)
  finsi
retourner

procedure OUVRIR_GCODE_CHEMIN(p)
  locale texte = ""
  essayer
    texte = fichier.lire(p)
  capturer e
    ui.alerte("Fichier illisible : " + e, "stop")
    retourner
  finessayer
  locale lignes = decouper(remplacertexte(texte, car(13), ""), car(10))
  ETAT("Analyse du G-code…")
  locale j = TR_ANALYSER_GCODE(lignes, PROFIL)
  j.origine = "fichier"
  j.placement = nul
  j.nom = fichier.nom(p)
  si j.xmin < -0.01 ou j.ymin < -0.01 ou j.xmax > PROFIL.largeur + 0.01 ou j.ymax > PROFIL.hauteur + 0.01
    inserer "Le G-code sort de la zone de travail (" + PROFIL.largeur + " × " + PROFIL.hauteur + " mm)." dans j.alertes
  finsi
  JOB = j
  JOB_A_JOUR = vrai
  APERCU_AFFICHER(j)
  onglets.valeur = "2"
  ETAT("G-code « " + j.nom + " » chargé : " + j.nb + " lignes, environ " + DUREE_TEXTE(j.temps) + ". « ▶ Démarrer » l'envoie tel quel.")
retourner
