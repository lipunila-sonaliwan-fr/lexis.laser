&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& Laser Lexis+ : génération du G-code d'un travail à partir de la planche (toile) et des
&& réglages des calques, comme LaserGRBL / LightBurn :
&&
&&   Ligne        contours suivis par le laser (découpe, marquage), passes, ordre optimisé
&&                (intérieurs d'abord, plus proche voisin), début des formes fermées au plus près
&&   Remplissage  formes pleines balayées ligne à ligne (intervalle, surcourse, bidirectionnel,
&&                balayage croisé, sauts rapides au-dessus des blancs)
&&   Image        photo ou dessin en niveaux de gris ou tramé (Floyd-Steinberg, Jarvis, Stucki,
&&                Atkinson, Sierra, ordonné, demi-ton, seuil), luminosité, contraste, gamma…
&&
&& Repères : la planche a son origine en haut à gauche, Y vers le bas (en mm) ; la machine a son
&& origine en bas à gauche, Y vers le fond. Y machine = hauteur de la zone − y planche.

&& état de l'émetteur de G-code
fonction TR_EMETTEUR(profil, ox, oy)
  locale E = {lignes = {}, x = nul, y = nul, g = -1, f = -1, s = -1, ox = ox, oy = oy, ;
              h = profil.hauteur, invy = (profil.origine <> "haut-gauche"), smax = profil.smax, ;
              rapide = profil.vitesse_rapide, temps = 0, d_g0 = 0, d_g1 = 0, ;
              xmin = 1e9, ymin = 1e9, xmax = -1e9, ymax = -1e9, svg = {}, alertes = {}, ;
              nb_raster = 0, segments_g0 = {}}
retourner E

fonction TR_MX(E, xs)
retourner xs + E.ox

fonction TR_MY(E, ys)
  si E.invy
    retourner (E.h - ys) + E.oy
  finsi
retourner ys + E.oy

fonction FN(v)
  locale r = arrondi(v, 3)
  si r = 0
    retourner "0"
  finsi
retourner chaine(r)

fonction FN2(v)
  locale r = arrondi(v, 2)
  si r = 0
    retourner "0"
  finsi
retourner chaine(r)

procedure TR_LIGNE(E, l)
  inserer l dans E.lignes
retourner

procedure TR_BORNES(E, x, y)
  si x < E.xmin
    E.xmin = x
  finsi
  si x > E.xmax
    E.xmax = x
  finsi
  si y < E.ymin
    E.ymin = y
  finsi
  si y > E.ymax
    E.ymax = y
  finsi
retourner

&& déplacement rapide (laser éteint en mode laser $32=1)
procedure TR_G0(E, x, y)
  si E.x <> nul
    si abs(x - E.x) < 0.0005 et abs(y - E.y) < 0.0005
      retourner
    finsi
    locale d = racine((x - E.x) ^ 2 + (y - E.y) ^ 2)
    E.d_g0 += d
    E.temps += d / E.rapide * 60
  finsi
  TR_LIGNE(E, "G0X" + FN(x) + "Y" + FN(y))
  E.g = 0
  E.x = x
  E.y = y
retourner

&& déplacement en gravure à la puissance s (unités S) et à la vitesse f (mm/min)
procedure TR_G1(E, x, y, s, f)
  locale l = ""
  si E.g <> 1
    l = "G1"
    E.g = 1
  finsi
  si E.x = nul ou abs(x - E.x) >= 0.0005
    l = l + "X" + FN(x)
  finsi
  si E.y = nul ou abs(y - E.y) >= 0.0005
    l = l + "Y" + FN(y)
  finsi
  si s <> E.s
    l = l + "S" + s
    E.s = s
  finsi
  si f <> E.f
    l = l + "F" + f
    E.f = f
  finsi
  si E.x <> nul
    locale d = racine((x - E.x) ^ 2 + (y - E.y) ^ 2)
    E.d_g1 += d
    E.temps += d / max(1, f) * 60
  finsi
  si l <> "" et l <> "G1"
    TR_LIGNE(E, l)
  finsi
  E.x = x
  E.y = y
  TR_BORNES(E, x, y)
retourner

fonction TR_S(E, pourcent)
retourner arrondi(E.smax * max(0, min(100, pourcent)) / 100)

&& --------------------------------------------------------------- ordre des contours

&& polys : {{points = {x1, y1, …}, ferme}} en coordonnées de la planche
fonction TR_ORDONNER(polys, depx, depy)
  locale n = taille(polys)
  si n <= 1
    retourner polys
  finsi
  && boîtes et profondeur d'imbrication (les contours intérieurs passent avant ceux qui les
  && entourent : une pièce découpée ne bouge pas avant que ses trous soient faits)
  pour chaque p dans polys
    locale pts = p.points
    locale x0 = pts[1]
    locale x1 = pts[1]
    locale y0 = pts[2]
    locale y1 = pts[2]
    locale k = 3
    tantque k < taille(pts)
      si pts[k] < x0
        x0 = pts[k]
      finsi
      si pts[k] > x1
        x1 = pts[k]
      finsi
      si pts[k + 1] < y0
        y0 = pts[k + 1]
      finsi
      si pts[k + 1] > y1
        y1 = pts[k + 1]
      finsi
      k += 2
    fintantque
    p.bx0 = x0
    p.bx1 = x1
    p.by0 = y0
    p.by1 = y1
    p.prof = 0
    p.fait = faux
  suivant
  locale pmax = 0
  si n <= 1500
    pour i = 1 a n
      locale p = polys[i]
      pour j = 1 a n
        locale q = polys[j]
        si i <> j et q.ferme et q.bx0 <= p.bx0 et q.bx1 >= p.bx1 et q.by0 <= p.by0 et q.by1 >= p.by1
          si (q.bx1 - q.bx0) * (q.by1 - q.by0) > (p.bx1 - p.bx0) * (p.by1 - p.by0) + 0.0001
            p.prof += 1
          finsi
        finsi
      suivant
      si p.prof > pmax
        pmax = p.prof
      finsi
    suivant
  finsi
  locale res = {}
  locale cx = depx
  locale cy = depy
  pour niveau = pmax a 0 pas -1
    locale groupe = {}
    pour chaque p dans polys
      si p.prof = niveau
        inserer p dans groupe
      finsi
    suivant
    locale reste = taille(groupe)
    tantque reste > 0
      locale meilleur = 0
      locale dmin = 1e18
      locale idx_pt = 1
      locale inverse = faux
      pour i = 1 a taille(groupe)
        locale p = groupe[i]
        si non p.fait
          locale pts = p.points
          locale np = taille(pts) / 2
          si p.ferme
            && départ au sommet le plus proche (au plus 24 candidats)
            locale pas_k = max(1, entier(np / 24))
            locale k = 1
            tantque k <= np
              locale d = (pts[2 * k - 1] - cx) ^ 2 + (pts[2 * k] - cy) ^ 2
              si d < dmin
                dmin = d
                meilleur = i
                idx_pt = k
                inverse = faux
              finsi
              k += pas_k
            fintantque
          sinon
            locale d1 = (pts[1] - cx) ^ 2 + (pts[2] - cy) ^ 2
            locale d2 = (pts[2 * np - 1] - cx) ^ 2 + (pts[2 * np] - cy) ^ 2
            si d1 < dmin
              dmin = d1
              meilleur = i
              idx_pt = 1
              inverse = faux
            finsi
            si d2 < dmin
              dmin = d2
              meilleur = i
              idx_pt = 1
              inverse = vrai
            finsi
          finsi
        finsi
      suivant
      locale p = groupe[meilleur]
      p.fait = vrai
      reste -= 1
      locale pts = p.points
      locale np = taille(pts) / 2
      locale nouv = {}
      si p.ferme
        pour k = 0 a np - 1
          locale m = ((idx_pt - 1 + k) % np) + 1
          inserer pts[2 * m - 1] dans nouv
          inserer pts[2 * m] dans nouv
        suivant
      sinonsi inverse
        pour k = np a 1 pas -1
          inserer pts[2 * k - 1] dans nouv
          inserer pts[2 * k] dans nouv
        suivant
      sinon
        nouv = pts
      finsi
      inserer {points = nouv, ferme = p.ferme, id = p.id} dans res
      si p.ferme
        cx = nouv[1]
        cy = nouv[2]
      sinon
        cx = nouv[taille(nouv) - 1]
        cy = nouv[taille(nouv)]
      finsi
    fintantque
  suivant
retourner res

&& ---------------------------------------------------------------- calque « Ligne »

procedure TR_VECTEUR(E, c, polys)
  si taille(polys) = 0
    retourner
  finsi
  locale depx = 0
  locale depy = E.h
  si E.x <> nul
    depx = E.x - E.ox
    depy = sisinon(E.invy, E.h - (E.y - E.oy), E.y - E.oy)
  finsi
  locale ordre = TR_ORDONNER(polys, depx, depy)
  locale s = TR_S(E, c.puissance)
  locale f = c.vitesse
  locale coul = c.couleur
  pour passe = 1 a max(1, c.passes)
    si c.passes > 1
      TR_LIGNE(E, "; passe " + passe + "/" + c.passes)
    finsi
    pour chaque p dans ordre
      locale pts = p.points
      locale np = taille(pts) / 2
      TR_G0(E, TR_MX(E, pts[1]), TR_MY(E, pts[2]))
      pour k = 2 a np
        TR_G1(E, TR_MX(E, pts[2 * k - 1]), TR_MY(E, pts[2 * k]), s, f)
      suivant
      si p.ferme
        TR_G1(E, TR_MX(E, pts[1]), TR_MY(E, pts[2]), s, f)
      finsi
    suivant
  suivant
  && aperçu : chemins en coordonnées de la planche
  locale d = {}
  pour chaque p dans ordre
    locale pts = p.points
    locale seg = "M" + FN(pts[1]) + " " + FN(pts[2])
    locale k = 3
    tantque k < taille(pts)
      seg = seg + " L" + FN(pts[k]) + " " + FN(pts[k + 1])
      k += 2
    fintantque
    si p.ferme
      seg = seg + " Z"
    finsi
    inserer seg dans d
  suivant
  inserer "<path d='" + joindre(d, " ") + "' fill='none' stroke='" + coul + "' stroke-width='0.25' data-calque='Aperçu'/>" dans E.svg
retourner

&& ------------------------------------------------- calques « Remplissage » et « Image »

&& zone : {x, y, largeur, hauteur} sur la planche ; noir : formes pleines (remplissage)
procedure TR_RASTER(E, c, toile_src, ids, zone, noir, dossier_tmp)
  locale pas_mm = max(0.02, c.intervalle)
  locale w = max(1, plafond(zone.largeur / pas_mm - 0.001))
  locale h = max(1, plafond(zone.hauteur / pas_mm - 0.001))
  si w * h > 12000000
    inserer "Calque « " + c.nom + " » : zone trop grande pour l'intervalle choisi (" + w + " × " + h + " points)" dans E.alertes
    retourner
  finsi
  E.nb_raster += 1
  locale png = fichier.joindre(dossier_tmp, "raster_" + E.nb_raster + "_" + entier(horodatage() * 1000) % 100000000 + ".png")
  toile_src:rendu(png, w, h, {x = zone.x, y = zone.y, largeur = w * pas_mm, hauteur = h * pas_mm, ;
                              ids = ids, noir = noir, images = non noir})
  locale img = dessin.lire(png)
  locale opts = {largeur = w, hauteur = h}
  si noir
    opts.methode = "seuil"
    opts.seuil = 128
  sinon
    opts.methode = c.tramage
    opts.luminosite = c.luminosite
    opts.contraste = c.contraste
    opts.gamma = c.gamma
    opts.inverser = c.inverser
    opts.nettete = c.nettete
    opts.seuil = c.seuil
  finsi
  locale prep = dessin.preparer(img, opts)
  locale bmp = fichier.joindre(dossier_tmp, "apercu_" + E.nb_raster + "_" + entier(horodatage() * 1000) % 100000000 + ".bmp")
  prep.image:enregistrer(bmp)
  inserer "<image x='" + FN(zone.x) + "' y='" + FN(zone.y) + "' width='" + FN(w * pas_mm) + "' height='" + FN(h * pas_mm) + ;
          "' href='" + bmp + "' preserveAspectRatio='none' opacity='0.85'/>" dans E.svg
  locale v = prep.valeurs
  locale smax_c = TR_S(E, c.puissance)
  locale smin_c = TR_S(E, c.puissance_min)
  && niveaux : seule la puissance varie ; tramé et remplissage : tout ou rien
  locale table_s = {}
  pour k = 0 a 255
    si k = 0
      inserer 0 dans table_s
    sinon
      inserer arrondi(smin_c + (smax_c - smin_c) * k / 255) dans table_s
    finsi
  suivant
  pour passe = 1 a max(1, c.passes)
    si c.passes > 1
      TR_LIGNE(E, "; passe " + passe + "/" + c.passes)
    finsi
    TR_BALAYER(E, c, v, w, h, zone, pas_mm, table_s, faux)
    si c.croise
      TR_BALAYER(E, c, v, w, h, zone, pas_mm, table_s, vrai)
    finsi
  suivant
retourner

&& balayage : vertical = faux → lignes horizontales (le long de X), sinon colonnes (le long de Y)
procedure TR_BALAYER(E, c, v, w, h, zone, pas_mm, table_s, vertical)
  locale f = c.vitesse
  locale sur = max(0, c.surcourse)
  locale saut = c.saut_blanc
  locale nlig = h
  locale nk = w
  locale sl = w
  locale sk = 1
  locale axe = "X"
  locale autre = "Y"
  && position le long de la ligne : m(k) = m0 + k × dm (bord gauche du point k, ib 0)
  locale m0 = TR_MX(E, zone.x)
  locale dm = pas_mm
  si vertical
    nlig = w
    nk = h
    sl = 1
    sk = w
    axe = "Y"
    autre = "X"
    m0 = TR_MY(E, zone.y)
    dm = sisinon(E.invy, -pas_mm, pas_mm)
  finsi
  locale sens = 1
  locale vit_txt = "F" + f
  pour lig = 0 a nlig - 1
    locale ib = lig * sl + 1
    && premier et dernier point à graver
    locale kf = -1
    locale kl = -1
    pour k = 0 a nk - 1
      si v[ib + k * sk] > 0
        kf = k
        sortir
      finsi
    suivant
    si kf < 0
      boucler
    finsi
    pour k = nk - 1 a kf pas -1
      si v[ib + k * sk] > 0
        kl = k
        sortir
      finsi
    suivant
    && coordonnée de la ligne (milieu du point)
    locale tr = 0
    si vertical
      tr = TR_MX(E, zone.x + (lig + 0.5) * pas_mm)
    sinon
      tr = TR_MY(E, zone.y + (lig + 0.5) * pas_mm)
    finsi
    locale sgn = sisinon(dm > 0, 1, -1)
    si non c.bidir
      sens = 1
    finsi
    locale debut_m = 0
    locale fin_m = 0
    si sens = 1
      debut_m = m0 + kf * dm - sgn * sur
      fin_m = m0 + (kl + 1) * dm + sgn * sur
    sinon
      debut_m = m0 + (kl + 1) * dm + sgn * sur
      fin_m = m0 + kf * dm - sgn * sur
    finsi
    && approche rapide puis surcourse laser éteint
    si vertical
      TR_G0(E, tr, debut_m)
    sinon
      TR_G0(E, debut_m, tr)
    finsi
    locale lig_txt = {}
    locale cur = debut_m
    locale gmode = 0
    locale s_cour = -1
    locale entree = sisinon(sens = 1, m0 + kf * dm, m0 + (kl + 1) * dm)
    si abs(entree - cur) > 0.0005
      inserer "G1" + axe + FN2(entree) + "S0" + vit_txt dans lig_txt
      s_cour = 0
      gmode = 1
      cur = entree
    finsi
    locale cible = 0
    locale k = sisinon(sens = 1, kf, kl)
    locale kfin = sisinon(sens = 1, kl, kf)
    tantque (sens = 1 et k <= kfin) ou (sens = -1 et k >= kfin)
      locale val = v[ib + k * sk]
      locale k2 = k
      si sens = 1
        tantque k2 + 1 <= kfin et v[ib + (k2 + 1) * sk] = val
          k2 += 1
        fintantque
        cible = m0 + (k2 + 1) * dm
      sinon
        tantque k2 - 1 >= kfin et v[ib + (k2 - 1) * sk] = val
          k2 -= 1
        fintantque
        cible = m0 + k2 * dm
      finsi
      locale s = table_s[val + 1]
      si s = 0 et saut > 0 et abs(cible - cur) >= saut
        && grand blanc : traversée rapide
        inserer "G0" + axe + FN2(cible) dans lig_txt
        gmode = 0
        E.temps += abs(cible - cur) / E.rapide * 60
      sinon
        locale l = ""
        si gmode <> 1
          l = "G1"
          gmode = 1
        finsi
        l = l + axe + FN2(cible)
        si s <> s_cour
          l = l + "S" + s
          s_cour = s
        finsi
        si gmode = 1 et taille(lig_txt) = 0
          l = l + vit_txt
        finsi
        inserer l dans lig_txt
        E.temps += abs(cible - cur) / max(1, f) * 60
        E.d_g1 += abs(cible - cur)
      finsi
      cur = cible
      si sens = 1
        k = k2 + 1
      sinon
        k = k2 - 1
      finsi
    fintantque
    && surcourse de sortie, laser éteint
    si abs(fin_m - cur) > 0.0005
      si gmode <> 1
        inserer "G1" + axe + FN2(fin_m) + "S0" + vit_txt dans lig_txt
      sinon
        inserer axe + FN2(fin_m) + "S0" dans lig_txt
      finsi
      E.temps += abs(fin_m - cur) / max(1, f) * 60
      gmode = 1
    finsi
    && la première ligne G1 d'un balayage porte la vitesse ; on force F à chaque ligne
    && (après un G0, GRBL garde la dernière F mais on reste explicite)
    pour chaque l dans lig_txt
      TR_LIGNE(E, l)
    suivant
    E.g = gmode
    E.s = -1
    E.f = -1
    si vertical
      E.x = tr
      E.y = fin_m
      TR_BORNES(E, tr, debut_m)
      TR_BORNES(E, tr, fin_m)
    sinon
      E.x = fin_m
      E.y = tr
      TR_BORNES(E, debut_m, tr)
      TR_BORNES(E, fin_m, tr)
    finsi
    si c.bidir
      sens = -sens
    finsi
  suivant
retourner

&& ------------------------------------------------------------------- un travail

&& calques : liste des réglages ; renvoie {lignes, svg, temps, boite, alertes, nb}
fonction TR_GENERER(toile_src, calques, profil, mode_pl, wx, wy, dossier_tmp)
  locale formes = toile_src:formes()
  && boîte de ce qui sera gravé (repère de la planche)
  locale bx0 = 1e9
  locale by0 = 1e9
  locale bx1 = -1e9
  locale by1 = -1e9
  locale par_calque = {}
  pour chaque c dans calques
    par_calque[c.nom] = {}
  suivant
  pour chaque fo dans formes
    si non fo.masque et par_calque[fo.calque] <> nul
      locale c = TR_CALQUE(calques, fo.calque)
      si c.sortie
        inserer fo dans par_calque[fo.calque]
        bx0 = min(bx0, fo.x)
        by0 = min(by0, fo.y)
        bx1 = max(bx1, fo.x + fo.largeur)
        by1 = max(by1, fo.y + fo.hauteur)
      finsi
    finsi
  suivant
  si bx1 < bx0
    retourner {lignes = {}, svg = "", temps = 0, alertes = {"Rien à graver : aucune forme dans un calque actif."}, nb = 0}
  finsi
  && décalage selon le point de départ
  locale ox = 0
  locale oy = 0
  locale E0 = TR_EMETTEUR(profil, 0, 0)
  locale mx0 = TR_MX(E0, bx0)
  locale mx1 = TR_MX(E0, bx1)
  locale my0 = min(TR_MY(E0, by0), TR_MY(E0, by1))
  locale my1 = max(TR_MY(E0, by0), TR_MY(E0, by1))
  faire cas
  cas mode_pl = "courant_bg"
    ox = wx - mx0
    oy = wy - my0
  cas mode_pl = "courant_centre"
    ox = wx - (mx0 + mx1) / 2
    oy = wy - (my0 + my1) / 2
  cas mode_pl = "courant_hg"
    ox = wx - mx0
    oy = wy - my1
  fincas
  locale E = TR_EMETTEUR(profil, ox, oy)
  TR_LIGNE(E, "; Laser Lexis+ — " + profil.nom + " — " + date() + " " + heure())
  TR_LIGNE(E, "; zone " + FN(bx1 - bx0) + " x " + FN(by1 - by0) + " mm, départ : " + mode_pl)
  TR_LIGNE(E, "G90")
  TR_LIGNE(E, "G21")
  TR_LIGNE(E, "G0 S0")
  locale contours = toile_src:contours(nul, 0.05)
  pour chaque c dans calques
    locale liste_f = par_calque[c.nom]
    si c.sortie et taille(liste_f) > 0
      TR_LIGNE(E, "; ---- calque « " + c.nom + " » : " + c.mode + ", " + c.vitesse + " mm/min, " + c.puissance + " %, " + c.passes + " passe(s)")
      si c.air
        TR_LIGNE(E, "M8")
      finsi
      TR_LIGNE(E, sisinon(c.laser = "M3", "M3", "M4") + " S0")
      E.s = 0
      locale ids_raster = {}
      locale ids_texte = {}
      locale ids_vect = {}
      locale nb_images = 0
      pour chaque fo dans liste_f
        faire cas
        cas fo.genre = "image"
          si c.mode = "Image"
            inserer fo.id dans ids_raster
          sinon
            nb_images += 1
          finsi
        cas fo.genre = "texte"
          si c.mode = "Ligne"
            inserer fo.id dans ids_texte
          sinonsi c.mode = "Remplissage"
            inserer fo.id dans ids_raster
          sinon
            inserer fo.id dans ids_raster
          finsi
        autrement
          si c.mode = "Ligne"
            inserer fo.id dans ids_vect
          sinon
            inserer fo.id dans ids_raster
          finsi
        fincas
      suivant
      si nb_images > 0
        inserer "Calque « " + c.nom + " » : " + nb_images + " image(s) ignorée(s) — une image se grave dans un calque en mode Image." dans E.alertes
      finsi
      si taille(ids_vect) > 0
        locale polys = {}
        pour chaque ct dans contours
          si contient(ids_vect, ct.id)
            inserer {points = ct.points, ferme = ct.ferme, id = ct.id} dans polys
          finsi
        suivant
        TR_VECTEUR(E, c, polys)
      finsi
      si taille(ids_raster) > 0
        locale z = TR_ZONE(liste_f, ids_raster, profil)
        TR_RASTER(E, c, toile_src, ids_raster, z, c.mode <> "Image", dossier_tmp)
      finsi
      si taille(ids_texte) > 0
        && un texte dans un calque Ligne est gravé plein (contours des lettres non disponibles)
        inserer "Calque « " + c.nom + " » : texte gravé en remplissage (intervalle 0,1 mm) ; pour graver le contour des lettres ou un trait unique : « Vectoriser… »." dans E.alertes
        locale c2 = copier(c)
        c2.intervalle = min(0.1, c.intervalle)
        c2.surcourse = 1
        c2.bidir = vrai
        c2.croise = faux
        c2.saut_blanc = 3
        c2.puissance_min = 0
        locale z2 = TR_ZONE(liste_f, ids_texte, profil)
        TR_RASTER(E, c2, toile_src, ids_texte, z2, vrai, dossier_tmp)
      finsi
      TR_LIGNE(E, "M5")
      E.s = -1
      si c.air
        TR_LIGNE(E, "M9")
      finsi
    finsi
  suivant
  si E.lignes[taille(E.lignes)] <> "M5"
    TR_LIGNE(E, "M5")
  finsi
  si profil.retour_origine
    TR_G0(E, sisinon(mode_pl = "absolu", 0, wx), sisinon(mode_pl = "absolu", 0, wy))
  finsi
  locale svg = "<svg xmlns='http://www.w3.org/2000/svg' width='" + profil.largeur + "' height='" + profil.hauteur + ;
               "' viewBox='0 0 " + profil.largeur + " " + profil.hauteur + "'>" + joindre(E.svg, "") + "</svg>"
  && hors de la zone de travail ?
  si E.xmin < -0.01 ou E.ymin < -0.01 ou E.xmax > profil.largeur + 0.01 ou E.ymax > profil.hauteur + 0.01
    inserer "Le travail sort de la zone de travail (" + profil.largeur + " × " + profil.hauteur + " mm) : X " + FN(E.xmin) + " à " + FN(E.xmax) + ", Y " + FN(E.ymin) + " à " + FN(E.ymax) + "." dans E.alertes
  finsi
retourner {lignes = E.lignes, svg = svg, temps = E.temps * 1.08 + 2, alertes = E.alertes, nb = taille(E.lignes), ;
           xmin = E.xmin, ymin = E.ymin, xmax = E.xmax, ymax = E.ymax, d_g0 = E.d_g0, d_g1 = E.d_g1, ox = ox, oy = oy}

fonction TR_CALQUE(calques, nom)
  pour chaque c dans calques
    si c.nom = nom
      retourner c
    finsi
  suivant
retourner nul

&& boîte des formes choisies, rognée sur la planche
fonction TR_ZONE(liste_f, ids, profil)
  locale x0 = 1e9
  locale y0 = 1e9
  locale x1 = -1e9
  locale y1 = -1e9
  pour chaque fo dans liste_f
    si contient(ids, fo.id)
      locale ep = 0
      si fo.contour <> "none" et fo.contour <> ""
        ep = (fo.epaisseur ou 0) / 2
      finsi
      x0 = min(x0, fo.x - ep)
      y0 = min(y0, fo.y - ep)
      x1 = max(x1, fo.x + fo.largeur + ep)
      y1 = max(y1, fo.y + fo.hauteur + ep)
    finsi
  suivant
  x0 = max(0, x0)
  y0 = max(0, y0)
  x1 = min(profil.largeur, x1)
  y1 = min(profil.hauteur, y1)
retourner {x = x0, y = y0, largeur = max(0.1, x1 - x0), hauteur = max(0.1, y1 - y0)}

&& ---------------------------------------------------------------- cadrage

&& parcourt le rectangle englobant du travail ; puissance en % (0 : laser éteint)
fonction TR_CADRAGE(job, vitesse, puissance, profil)
  locale l = {"G90", "G21"}
  locale x0 = job.xmin
  locale y0 = job.ymin
  locale x1 = job.xmax
  locale y1 = job.ymax
  inserer "G0X" + FN(x0) + "Y" + FN(y0) dans l
  si puissance > 0
    inserer "M3 S" + arrondi(profil.smax * puissance / 100) dans l
  sinon
    inserer "M4 S0" dans l
  finsi
  inserer "G1X" + FN(x1) + "Y" + FN(y0) + "F" + vitesse dans l
  inserer "G1X" + FN(x1) + "Y" + FN(y1) dans l
  inserer "G1X" + FN(x0) + "Y" + FN(y1) dans l
  inserer "G1X" + FN(x0) + "Y" + FN(y0) dans l
  inserer "M5" dans l
retourner l

&& ---------------------------------------------------------- matrice d'essai

&& carrés pleins : colonnes = vitesses, rangées = puissances ; origine (x0, y0) machine
fonction TR_MATRICE(m, profil)
  locale E = TR_EMETTEUR(profil, 0, 0)
  E.invy = faux
  TR_LIGNE(E, "; Laser Lexis+ — matrice d'essai " + m.colonnes + " × " + m.rangees)
  TR_LIGNE(E, "G90")
  TR_LIGNE(E, "G21")
  TR_LIGNE(E, "M4 S0")
  locale legende = {}
  pour r = 1 a m.rangees
    locale p = m.p_min
    si m.rangees > 1
      p = m.p_min + (m.p_max - m.p_min) * (r - 1) / (m.rangees - 1)
    finsi
    p = arrondi(p)
    pour co = 1 a m.colonnes
      locale vt = m.v_min
      si m.colonnes > 1
        vt = m.v_min + (m.v_max - m.v_min) * (co - 1) / (m.colonnes - 1)
      finsi
      vt = arrondi(vt / 10) * 10
      locale xa = m.x0 + (co - 1) * (m.cote + m.ecart)
      locale ya = m.y0 + (r - 1) * (m.cote + m.ecart)
      locale s = TR_S(E, p)
      TR_LIGNE(E, "; rangée " + r + " (" + p + " %), colonne " + co + " (" + vt + " mm/min)")
      si m.mode = "Ligne"
        TR_G0(E, xa, ya)
        TR_G1(E, xa + m.cote, ya, s, vt)
        TR_G1(E, xa + m.cote, ya + m.cote, s, vt)
        TR_G1(E, xa, ya + m.cote, s, vt)
        TR_G1(E, xa, ya, s, vt)
      sinon
        locale n = max(1, arrondi(m.cote / m.intervalle))
        pour k = 0 a n - 1
          locale y = ya + (k + 0.5) * m.cote / n
          si k % 2 = 0
            TR_G0(E, xa, y)
            TR_G1(E, xa + m.cote, y, s, vt)
          sinon
            TR_G0(E, xa + m.cote, y)
            TR_G1(E, xa, y, s, vt)
          finsi
        suivant
      finsi
      inserer {rangee = r, colonne = co, puissance = p, vitesse = vt} dans legende
    suivant
  suivant
  TR_LIGNE(E, "M5")
  TR_G0(E, m.x0, m.y0)
retourner {lignes = E.lignes, temps = E.temps * 1.1 + 2, legende = legende, xmin = E.xmin, ymin = E.ymin, ;
           xmax = E.xmax, ymax = E.ymax, alertes = {}, nb = taille(E.lignes)}

&& ------------------------------------------------------ fichier G-code existant

&& analyse un G-code (aperçu, durée, bornes) ; lignes : liste de textes
fonction TR_ANALYSER_GCODE(lignes, profil)
  locale x = 0
  locale y = 0
  locale f = 1000
  locale s = 0
  locale g = 0
  locale absolu = vrai
  locale laser = 0
  locale temps = 0
  locale xmin = 1e9
  locale ymin = 1e9
  locale xmax = -1e9
  locale ymax = -1e9
  locale chemins = {}
  locale courant = {}
  locale nseg = 0
  locale rapide = profil.vitesse_rapide
  pour chaque l0 dans lignes
    locale u = majuscule(GRBL_NETTOYER(l0))
    si u <> "" et gauche(u, 1) <> "$"
      locale xv = nul
      locale yv = nul
      pour chaque mo dans GC_MOTS(u)
        locale lt = mo[1]
        locale vv = mo[2]
        faire cas
        cas lt = "G"
          si vv = 0 ou vv = 1 ou vv = 2 ou vv = 3
            g = vv
          sinonsi vv = 90
            absolu = vrai
          sinonsi vv = 91
            absolu = faux
          finsi
        cas lt = "M"
          si vv = 3 ou vv = 4
            laser = 1
          sinonsi vv = 5
            laser = 0
          finsi
        cas lt = "F"
          si vv > 0
            f = vv
          finsi
        cas lt = "S"
          s = vv
        cas lt = "X"
          xv = vv
        cas lt = "Y"
          yv = vv
        fincas
      suivant
      si xv <> nul ou yv <> nul
        locale nx = x
        locale ny = y
        si absolu
          si xv <> nul
            nx = xv
          finsi
          si yv <> nul
            ny = yv
          finsi
        sinon
          nx = x + (xv ou 0)
          ny = y + (yv ou 0)
        finsi
        locale d = racine((nx - x) ^ 2 + (ny - y) ^ 2)
        si g = 0
          temps += d / rapide * 60
          si taille(courant) > 0
            inserer courant dans chemins
            courant = {}
          finsi
        sinon
          temps += d / f * 60
          si laser = 1 et s > 0
            si taille(courant) = 0
              inserer "M" + FN2(x) + " " + FN2(sisinon(profil.origine = "haut-gauche", y, profil.hauteur - y)) dans courant
            finsi
            inserer "L" + FN2(nx) + " " + FN2(sisinon(profil.origine = "haut-gauche", ny, profil.hauteur - ny)) dans courant
            nseg += 1
            xmin = min(xmin, x, nx)
            xmax = max(xmax, x, nx)
            ymin = min(ymin, y, ny)
            ymax = max(ymax, y, ny)
          sinonsi taille(courant) > 0
            inserer courant dans chemins
            courant = {}
          finsi
        finsi
        x = nx
        y = ny
      finsi
    finsi
  suivant
  si taille(courant) > 0
    inserer courant dans chemins
  finsi
  locale d_svg = {}
  locale n = 0
  pour chaque ch dans chemins
    si n < 120000
      inserer joindre(ch, " ") dans d_svg
      n += taille(ch)
    finsi
  suivant
  locale svg = "<svg xmlns='http://www.w3.org/2000/svg' width='" + profil.largeur + "' height='" + profil.hauteur + ;
               "' viewBox='0 0 " + profil.largeur + " " + profil.hauteur + "'><path d='" + joindre(d_svg, " ") + ;
               "' fill='none' stroke='#1d4ed8' stroke-width='0.12'/></svg>"
  si xmax < xmin
    xmin = 0
    ymin = 0
    xmax = 0
    ymax = 0
  finsi
retourner {lignes = lignes, svg = svg, temps = temps * 1.08, xmin = xmin, ymin = ymin, xmax = xmax, ymax = ymax, ;
           alertes = {}, nb = taille(lignes), segments = nseg}

&& mots d'une ligne de G-code en majuscules : {{lettre, valeur}, …}
fonction GC_MOTS(u)
  locale r = {}
  locale n = #u
  locale i = 1
  tantque i <= n
    locale c = souschaine(u, i, 1)
    si c >= "A" et c <= "Z"
      locale j = i + 1
      tantque j <= n et position(souschaine(u, j, 1), "0123456789.-+") > 0
        j += 1
      fintantque
      inserer {c, valeur(souschaine(u, i + 1, j - i - 1))} dans r
      i = j
    sinon
      i += 1
    finsi
  fintantque
retourner r
