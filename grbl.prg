&& CC BY-NC-SA 4.0 - jean-marc "jihem" quere 2026
&& Laser Lexis+ : dialogue avec un contrôleur GRBL 1.1 (port série ou machine virtuelle).
&&
&& Envoi en « comptage de caractères » : on garde en vol au plus 127 octets non acquittés
&& (tampon de réception de 128 octets du contrôleur) ; chaque « ok » ou « error:N » libère
&& la plus ancienne ligne. Les commandes temps réel (?, !, ~, Ctrl-X, 0x85, 0x90…0x9D)
&& passent hors file. GRBL_TIC() est appelé par la minuterie de l'interface.
&&
&& Rappels vers principal.prg : SUR_GRBL_LIGNE(texte, genre), SUR_GRBL_STATUT(),
&& SUR_GRBL_FIN_TRAVAIL(raison), SUR_GRBL_REGLAGES().

procedure GRBL_INIT
  GR = {port = nul, virtuel = faux, connecte = faux, chemin = "", rx = "", ;
        file = {}, ifile = 1, vol = {}, ivol = 1, octets_vol = 0, tampon = 127, ;
        travail = faux, pause = faux, total = 0, envoyees = 0, acquittees = 0, erreurs = 0, ;
        t_debut = 0, t_pause = 0, duree_pause = 0, etat = "Déconnecté", souseta = "", ;
        mx = 0, my = 0, mz = 0, wcox = 0, wcoy = 0, wcoz = 0, wx = 0, wy = 0, wz = 0, ;
        vitesse = 0, puissance = 0, ovf = 100, ovr = 100, ovs = 100, bf = "", alarme = 0, ;
        reglages = {}, version = "", options = "", dernier_poll = 0, poll_ms = 250, ;
        attente_statut = faux, t_statut = 0, lignes_erreur = {}, vm = nul, ;
        silence_ok = 0, journal_ok = faux, arret_sur_erreur = faux, accueil = faux, arret_differe = 0, attente_fin = faux, ;
        t_reponse = 0, resyncs = 0, tampon_annonce = 0}
retourner

&& ------------------------------------------------------------------------- connexion

fonction GRBL_PORTS()
  locale r1 = {}
  essayer
    pour chaque p dans serie.ports()
      inserer {chemin = p.chemin, description = p.description} dans r1
    suivant
  capturer e
  finessayer
  inserer {chemin = "virtuel", description = "Machine virtuelle (simulation sans graveur)"} dans r1
retourner r1

fonction GRBL_CONNECTER(chemin, debit)
  si GR.connecte
    GRBL_DECONNECTER()
  finsi
  GR.rx = ""
  GRBL_VIDER_FILES()
  GR.reglages = {}
  GR.version = ""
  GR.alarme = 0
  GR.accueil = faux
  GR.options = ""
  GR.tampon = 127
  GR.tampon_annonce = 0
  si chemin = "virtuel"
    GR.vm = VM_CREER()
    GR.virtuel = vrai
    GR.port = nul
  sinon
    GR.virtuel = faux
    GR.port = serie.ouvrir(chemin, debit)
    && l'ouverture du port réinitialise souvent la carte (DTR) : on attend sa bannière ;
    && un Ctrl-X la provoque sinon
  finsi
  GR.connecte = vrai
  GR.chemin = chemin
  GR.t_connexion = horodatage()
  GR.etat = "Connexion…"
  GR.relance = faux
retourner vrai

procedure GRBL_DECONNECTER
  si GR.travail
    GRBL_FIN_TRAVAIL("déconnexion")
  finsi
  si GR.port <> nul
    essayer
      GR.port:fermer()
    capturer e
    finessayer
  finsi
  GR.port = nul
  GR.vm = nul
  GR.connecte = faux
  GR.etat = "Déconnecté"
  GRBL_VIDER_FILES()
retourner

procedure GRBL_VIDER_FILES
  GR.file = {}
  GR.ifile = 1
  GR.vol = {}
  GR.ivol = 1
  GR.octets_vol = 0
retourner

procedure GRBL_ECRIRE_BRUT(s)
  si non GR.connecte
    retourner
  finsi
  si GR.virtuel
    VM_RECEVOIR(GR.vm, s)
  sinon
    essayer
      GR.port:ecrire(s)
    capturer e
      SUR_GRBL_LIGNE("Port perdu : " + e, "erreur")
      GRBL_DECONNECTER()
      SUR_GRBL_STATUT()
    finessayer
  finsi
retourner

fonction GRBL_LIRE_BRUT(delai_ms)
  si non GR.connecte
    retourner ""
  finsi
  si GR.virtuel
    si delai_ms > 0
      systeme.attendre(delai_ms / 1000)
    finsi
    VM_AVANCER(GR.vm)
    retourner VM_LIRE(GR.vm)
  finsi
  locale s = ""
  essayer
    s = GR.port:lire(8192, delai_ms)
  capturer e
    SUR_GRBL_LIGNE("Port perdu : " + e, "erreur")
    GRBL_DECONNECTER()
    SUR_GRBL_STATUT()
  finessayer
retourner s

&& ---------------------------------------------------------------------- temps réel

procedure GRBL_TEMPS_REEL(code_octet)
  GRBL_ECRIRE_BRUT(car(code_octet))
retourner

&& binaire : les octets ≥ 0x80 s'écrivent avec binaire.depuisoctets (car() produirait de l'UTF-8)
procedure GRBL_OCTET(n)
  GRBL_ECRIRE_BRUT(binaire.depuisoctets({n}))
retourner

procedure GRBL_STATUT_DEMANDER
  GRBL_ECRIRE_BRUT("?")
retourner

procedure GRBL_PAUSE
  si GR.connecte
    GRBL_ECRIRE_BRUT("!")
    si GR.travail et non GR.pause
      GR.pause = vrai
      GR.t_pause = horodatage()
    finsi
  finsi
retourner

procedure GRBL_REPRENDRE
  si GR.connecte
    GRBL_ECRIRE_BRUT("~")
    si GR.pause
      GR.pause = faux
      GR.duree_pause += horodatage() - GR.t_pause
    finsi
  finsi
retourner

&& arrêt immédiat : réinitialisation logicielle (le laser s'éteint, la position est gardée
&& si la machine n'était pas en mouvement ; sinon GRBL passe en alarme 3)
procedure GRBL_ARRET_URGENCE
  si non GR.connecte
    retourner
  finsi
  GRBL_ECRIRE_BRUT(car(24))
  si GR.travail
    GRBL_FIN_TRAVAIL("arrêt demandé")
  finsi
  GRBL_VIDER_FILES()
  GR.pause = faux
retourner

&& arrêt propre : maintien d'avance (la tête ralentit sans perdre de pas, le laser s'éteint),
&& puis réinitialisation une fois la machine arrêtée : pas d'alarme, la position reste juste
procedure GRBL_ARRET_PROPRE
  si non GR.connecte
    retourner
  finsi
  si GR.etat = "Run" ou GR.etat = "Jog" ou (GR.travail et GR.etat <> "Hold" et GR.etat <> "Alarm")
    GRBL_ECRIRE_BRUT("!")
    si GR.travail
      GRBL_FIN_TRAVAIL("arrêt demandé")
    finsi
    GRBL_VIDER_FILES()
    GR.arret_differe = horodatage()
    GRBL_ECRIRE_BRUT("?")
  sinon
    GRBL_ARRET_URGENCE()
  finsi
retourner

&& surcharges : f (avance) r (rapides) s (puissance)
procedure GRBL_SURCHARGE(genre, action)
  faire cas
  cas genre = "f"
    si action = "0"
      GRBL_OCTET(0x90)
    sinonsi action = "+"
      GRBL_OCTET(0x91)
    sinonsi action = "-"
      GRBL_OCTET(0x92)
    sinonsi action = "+1"
      GRBL_OCTET(0x93)
    sinonsi action = "-1"
      GRBL_OCTET(0x94)
    finsi
  cas genre = "r"
    si action = "100"
      GRBL_OCTET(0x95)
    sinonsi action = "50"
      GRBL_OCTET(0x96)
    sinon
      GRBL_OCTET(0x97)
    finsi
  cas genre = "s"
    si action = "0"
      GRBL_OCTET(0x99)
    sinonsi action = "+"
      GRBL_OCTET(0x9A)
    sinonsi action = "-"
      GRBL_OCTET(0x9B)
    sinonsi action = "+1"
      GRBL_OCTET(0x9C)
    sinonsi action = "-1"
      GRBL_OCTET(0x9D)
    finsi
  fincas
retourner

&& ------------------------------------------------------------------------- envoi

&& nettoie une ligne de G-code : commentaires ( ) et ;, espaces, fin de ligne
fonction GRBL_NETTOYER(l)
  locale s = l
  locale p = position(";", s)
  si p > 0
    s = gauche(s, p - 1)
  finsi
  tantque position("(", s) > 0
    locale p1 = position("(", s)
    locale p2 = position(")", s)
    si p2 < p1
      s = gauche(s, p1 - 1)
    sinon
      s = gauche(s, p1 - 1) + souschaine(s, p2 + 1)
    finsi
  fintantque
  s = remplacertexte(s, car(13), "")
  s = remplacertexte(s, car(9), "")
  si gauche(s, 1) <> "$"
    s = remplacertexte(s, " ", "")
  finsi
retourner rogner(s)

&& commande isolée (console, déplacements, réglages) : refusée pendant un travail
fonction GRBL_COMMANDE(l)
  si non GR.connecte
    SUR_GRBL_LIGNE("Non connecté.", "avertissement")
    retourner faux
  finsi
  locale s = GRBL_NETTOYER(l)
  si s = ""
    retourner faux
  finsi
  si GR.travail et gauche(s, 1) <> "$" et non GR.pause
    SUR_GRBL_LIGNE("Travail en cours : commande refusée (" + s + ")", "avertissement")
    retourner faux
  finsi
  inserer {texte = s, travail = faux} dans GR.file
  GRBL_POMPER()
retourner vrai

&& lance un travail : liste de lignes de G-code
fonction GRBL_TRAVAIL(lignes)
  si non GR.connecte
    SUR_GRBL_LIGNE("Non connecté.", "avertissement")
    retourner faux
  finsi
  si GR.travail
    SUR_GRBL_LIGNE("Un travail est déjà en cours.", "avertissement")
    retourner faux
  finsi
  si GR.etat = "Alarm"
    SUR_GRBL_LIGNE("Machine en alarme : déverrouillez ($X) ou faites l'origine ($H) d'abord.", "avertissement")
    retourner faux
  finsi
  GRBL_VIDER_FILES()
  locale n = 0
  pour chaque l dans lignes
    locale s = GRBL_NETTOYER(l)
    si s <> ""
      inserer {texte = s, travail = vrai} dans GR.file
      n += 1
    finsi
  suivant
  GR.total = n
  GR.envoyees = 0
  GR.acquittees = 0
  GR.erreurs = 0
  GR.lignes_erreur = {}
  GR.travail = vrai
  GR.attente_fin = faux
  GR.pause = faux
  GR.duree_pause = 0
  GR.t_debut = horodatage()
  GR.t_reponse = horodatage()
  GR.resyncs = 0
  GRBL_POMPER()
retourner vrai

&& remplit le tampon du contrôleur (comptage de caractères)
procedure GRBL_POMPER
  si non GR.connecte
    retourner
  finsi
  locale paquet_tx = {}
  tantque GR.ifile <= taille(GR.file)
    locale e1 = GR.file[GR.ifile]
    locale n = #e1.texte + 1
    si GR.octets_vol + n > GR.tampon
      sortir
    finsi
    inserer e1.texte dans paquet_tx
    GR.ifile += 1
    inserer {n = n, texte = e1.texte, travail = e1.travail} dans GR.vol
    GR.octets_vol += n
    si e1.travail
      GR.envoyees += 1
    sinon
      SUR_GRBL_LIGNE("> " + e1.texte, "commande")
    finsi
  fintantque
  si taille(paquet_tx) > 0
    GRBL_ECRIRE_BRUT(joindre(paquet_tx, car(10)) + car(10))
  finsi
  && libère la mémoire des listes consommées
  si GR.ifile > 2000 et GR.ifile > taille(GR.file)
    GR.file = {}
    GR.ifile = 1
  finsi
retourner

procedure GRBL_ACQUITTER(erreur_code)
  si GR.ivol > taille(GR.vol)
    && réponse sans ligne en vol (commande envoyée avant la connexion, $$…)
    si erreur_code > 0
      SUR_GRBL_LIGNE("error:" + erreur_code + " — " + GRBL_TEXTE_ERREUR(erreur_code), "erreur")
    finsi
    retourner
  finsi
  locale e1 = GR.vol[GR.ivol]
  GR.ivol += 1
  GR.octets_vol -= e1.n
  GR.t_reponse = horodatage()
  si GR.ivol > 500 et GR.ivol > taille(GR.vol)
    GR.vol = {}
    GR.ivol = 1
  finsi
  si e1.travail
    GR.acquittees += 1
  finsi
  si erreur_code > 0
    locale msg = "error:" + erreur_code + " — " + GRBL_TEXTE_ERREUR(erreur_code) + "  [" + e1.texte + "]"
    SUR_GRBL_LIGNE(msg, "erreur")
    si e1.travail
      GR.erreurs += 1
      si taille(GR.lignes_erreur) < 200
        inserer msg dans GR.lignes_erreur
      finsi
      si GR.arret_sur_erreur
        GRBL_ARRET_URGENCE()
        retourner
      finsi
    finsi
  sinonsi non e1.travail et GR.journal_ok
    SUR_GRBL_LIGNE("ok", "ok")
  finsi
  si GR.travail et GR.acquittees >= GR.total
    && tout est dans le planificateur du contrôleur : la fin arrive quand il revient au repos
    GR.attente_fin = vrai
    GR.t_attente_fin = horodatage()
    GRBL_ECRIRE_BRUT("?")
  finsi
retourner

&& Surveillance de l'envoi : le contrôleur est au repos (Idle), donc son tampon de réception et
&& son planificateur sont vides, mais des lignes envoyées attendent encore leur « ok » depuis plus
&& de 2 s. Des octets ont été perdus en route (tampon de réception du contrôleur plus petit
&& qu'annoncé, liaison USB) : sans cette reprise, le comptage de caractères resterait bloqué
&& — la tête s'arrête après quelques millimètres et la progression reste à 0 %.
procedure GRBL_SURVEILLER
  si non GR.travail ou GR.pause ou GR.attente_fin ou GR.ivol > taille(GR.vol)
    retourner
  finsi
  locale t = horodatage()
  si GR.etat <> "Idle" ou t - GR.t_reponse < 2 ou GR.t_statut < GR.t_reponse + 1
    retourner
  finsi
  locale perdues = 0
  pour i = GR.ivol a taille(GR.vol)
    si GR.vol[i].travail
      GR.acquittees += 1
      perdues += 1
    finsi
  suivant
  GR.vol = {}
  GR.ivol = 1
  GR.octets_vol = 0
  GR.resyncs += 1
  locale ancien = GR.tampon
  GR.tampon = max(15, entier((GR.tampon + 1) / 2) - 1)
  SUR_GRBL_LIGNE("Envoi bloqué : le contrôleur est au repos mais " + perdues + " ligne(s) envoyée(s) " + ;
                 "n'ont jamais été acquittées (octets perdus : tampon de réception du contrôleur " + ;
                 "plus petit que " + (ancien + 1) + " octets, ou liaison USB). Reprise avec un tampon de " + ;
                 (GR.tampon + 1) + " octets ; ces lignes peuvent manquer sur la gravure.", "avertissement")
  si GR.acquittees >= GR.total
    GR.attente_fin = vrai
    GR.t_attente_fin = t
    GRBL_ECRIRE_BRUT("?")
  finsi
  GRBL_POMPER()
retourner

procedure GRBL_FIN_TRAVAIL(raison)
  si non GR.travail
    retourner
  finsi
  GR.travail = faux
  GR.attente_fin = faux
  GR.pause = faux
  GR.duree = horodatage() - GR.t_debut - GR.duree_pause
  SUR_GRBL_FIN_TRAVAIL(raison)
retourner

fonction GRBL_PROGRESSION()
  si GR.total <= 0
    retourner 0
  finsi
retourner GR.acquittees / GR.total

fonction GRBL_TEMPS_ECOULE()
  si GR.t_debut = 0
    retourner 0
  finsi
  locale fin_t = horodatage()
  si GR.pause
    fin_t = GR.t_pause
  finsi
retourner fin_t - GR.t_debut - GR.duree_pause

&& --------------------------------------------------------------------- réception

procedure GRBL_TIC
  si non GR.connecte
    retourner
  finsi
  && pendant un travail, la minuterie garde la main ~40 ms et lit le port toutes les 2 ms :
  && un balayage d'image demande plusieurs centaines de lignes par seconde
  locale t_fin = horodatage() + sisinon(GR.travail, 0.04, 0)
  locale premier = vrai
  tantque premier ou horodatage() < t_fin
    locale s = GRBL_LIRE_BRUT(sisinon(premier, 0, 2))
    premier = faux
    si non GR.connecte
      retourner
    finsi
    si s <> ""
      GR.rx = GR.rx + s
      locale p = position(car(10), GR.rx)
      tantque p > 0
        locale l = rogner(remplacertexte(gauche(GR.rx, p - 1), car(13), ""))
        GR.rx = souschaine(GR.rx, p + 1)
        si l <> ""
          GRBL_TRAITER(l)
        finsi
        p = position(car(10), GR.rx)
      fintantque
    finsi
    GRBL_POMPER()
    si non GR.travail
      sortir
    finsi
  fintantque
  GRBL_SURVEILLER()
  && pas de bannière 2,5 s après l'ouverture : réinitialisation logicielle pour l'obtenir
  si non GR.accueil et non GR.relance et horodatage() - GR.t_connexion > 2.5
    GR.relance = vrai
    GRBL_ECRIRE_BRUT(car(24))
  finsi
  si non GR.accueil et GR.relance et horodatage() - GR.t_connexion > 6
    SUR_GRBL_LIGNE("Aucune réponse du contrôleur : vérifiez le port, le débit (115200 bauds) et que la machine est sous tension.", "avertissement")
    GR.t_connexion = horodatage() + 1000000
  finsi
  locale t = horodatage()
  si (t - GR.dernier_poll) * 1000 >= GR.poll_ms
    si non GR.attente_statut ou t - GR.dernier_poll > 2
      GR.dernier_poll = t
      GR.attente_statut = vrai
      GRBL_ECRIRE_BRUT("?")
    finsi
  finsi
retourner

procedure GRBL_TRAITER(l)
  locale u = minuscule(l)
  faire cas
  cas u = "ok"
    GRBL_ACQUITTER(0)
  cas commencepar(u, "error:")
    GRBL_ACQUITTER(valeur(souschaine(l, 7)))
  cas commencepar(l, "<")
    GR.attente_statut = faux
    GRBL_STATUT(l)
  cas commencepar(u, "alarm:")
    GR.alarme = valeur(souschaine(l, 7))
    GR.etat = "Alarm"
    SUR_GRBL_LIGNE(l + " — " + GRBL_TEXTE_ALARME(GR.alarme), "erreur")
    si GR.travail
      GRBL_FIN_TRAVAIL("alarme " + GR.alarme)
    finsi
    GRBL_VIDER_FILES()
    SUR_GRBL_STATUT()
  cas commencepar(u, "grbl")
    && bannière : le contrôleur vient de (re)démarrer, ses tampons sont vides
    GR.version = l
    GR.accueil = vrai
    si GR.travail
      GRBL_FIN_TRAVAIL("réinitialisation du contrôleur")
    finsi
    GRBL_VIDER_FILES()
    GR.attente_statut = faux
    SUR_GRBL_LIGNE(l, "etape")
    si taille(clefs(GR.reglages)) = 0
      GRBL_COMMANDE("$$")
    finsi
    si GR.options = ""
      GRBL_COMMANDE("$I")             && [OPT:…,blocs,octets] : taille réelle du tampon de réception
    finsi
  cas commencepar(l, "$") et position("=", l) > 0
    locale k = valeur(souschaine(l, 2, position("=", l) - 2))
    GR.reglages[k] = souschaine(l, position("=", l) + 1)
    SUR_GRBL_LIGNE(l, "texte")
    SUR_GRBL_REGLAGES()
  cas commencepar(l, "[MSG:")
    SUR_GRBL_LIGNE(l, "avertissement")
  cas commencepar(l, "[OPT:")
    GR.options = souschaine(l, 6, #l - 6)
    locale parts = decouper(GR.options, ",")
    si taille(parts) >= 3 et valeur(parts[3]) > 16
      GR.tampon_annonce = valeur(parts[3])
      GR.tampon = valeur(parts[3]) - 1
      SUR_GRBL_LIGNE("Tampon de réception du contrôleur : " + GR.tampon_annonce + " octets.", "etape")
    finsi
    SUR_GRBL_LIGNE(l, "texte")
  autrement
    SUR_GRBL_LIGNE(l, "texte")
  fincas
retourner

&& <Idle|MPos:1.000,2.000,0.000|FS:0,0|WCO:0.000,0.000,0.000|Ov:100,100,100>
procedure GRBL_STATUT(l)
  locale corps = souschaine(l, 2, #l - 2)
  locale champs = decouper(corps, "|")
  locale st = champs[1]
  locale pdp = position(":", st)
  si pdp > 0
    GR.souseta = souschaine(st, pdp + 1)
    st = gauche(st, pdp - 1)
  sinon
    GR.souseta = ""
  finsi
  GR.etat = st
  GR.t_statut = horodatage()
  si st <> "Alarm"
    GR.alarme = 0
  finsi
  locale wpos_donne = faux
  pour i = 2 a taille(champs)
    locale c = champs[i]
    locale dp = position(":", c)
    si dp > 0
      locale k = gauche(c, dp - 1)
      locale v = decouper(souschaine(c, dp + 1), ",")
      faire cas
      cas k = "MPos"
        GR.mx = valeur(v[1])
        GR.my = valeur(v[2])
        GR.mz = valeur(v[3] ou "0")
      cas k = "WPos"
        GR.wx = valeur(v[1])
        GR.wy = valeur(v[2])
        GR.wz = valeur(v[3] ou "0")
        wpos_donne = vrai
      cas k = "WCO"
        GR.wcox = valeur(v[1])
        GR.wcoy = valeur(v[2])
        GR.wcoz = valeur(v[3] ou "0")
      cas k = "FS"
        GR.vitesse = valeur(v[1])
        GR.puissance = valeur(v[2] ou "0")
      cas k = "F"
        GR.vitesse = valeur(v[1])
      cas k = "Ov"
        GR.ovf = valeur(v[1])
        GR.ovr = valeur(v[2])
        GR.ovs = valeur(v[3])
      cas k = "Bf"
        GR.bf = souschaine(c, dp + 1)
      fincas
    finsi
  suivant
  si wpos_donne
    GR.mx = GR.wx + GR.wcox
    GR.my = GR.wy + GR.wcoy
    GR.mz = GR.wz + GR.wcoz
  sinon
    GR.wx = GR.mx - GR.wcox
    GR.wy = GR.my - GR.wcoy
    GR.wz = GR.mz - GR.wcoz
  finsi
  si non GR.accueil
    GR.accueil = vrai
  finsi
  si GR.arret_differe <> nul et GR.arret_differe > 0
    si (st = "Hold" et GR.souseta = "0") ou st = "Idle" ou horodatage() - GR.arret_differe > 3
      GR.arret_differe = 0
      GRBL_ECRIRE_BRUT(car(24))
      GRBL_VIDER_FILES()
      GR.pause = faux
    finsi
  finsi
  si GR.travail et GR.attente_fin et (st = "Idle" ou horodatage() - GR.t_attente_fin > 3600)
    GRBL_FIN_TRAVAIL("terminé")
  finsi
  SUR_GRBL_STATUT()
retourner

&& ------------------------------------------------------------------------- textes

fonction GRBL_TEXTE_ERREUR(n)
  locale t = {"Commande sans lettre (G-code mal formé)", "Valeur numérique manquante ou mal formée", ;
              "Commande $ inconnue", "Valeur négative interdite", "Origine machine ($H) désactivée ($22=0)", ;
              "Durée d'impulsion de pas trop courte (3 µs minimum)", "Lecture des réglages en mémoire impossible (valeurs par défaut restaurées)", ;
              "Commande $ refusée : machine pas au repos (Idle)", "G-code verrouillé pendant une alarme ou un déplacement manuel", ;
              "Limites logicielles ($20) sans origine machine ($22)", "Ligne trop longue (plus de 80 caractères)", ;
              "Fréquence de pas trop élevée pour ce réglage", "Porte de sécurité ouverte", ;
              "Ligne d'information ou de démarrage trop longue", "Déplacement manuel hors des limites de la machine", ;
              "Commande de déplacement manuel ($J=) invalide", "Mode laser : nécessite une sortie PWM", ;
              "", "", "Commande G non prise en charge", "Deux commandes du même groupe modal sur la ligne", ;
              "Vitesse d'avance (F) non définie", "Commande demandant une valeur entière", ;
              "Deux commandes utilisent les axes sur la même ligne", "Mot répété sur la ligne", ;
              "Pas d'axe dans une commande qui en demande", "Numéro de ligne invalide", ;
              "Valeur manquante dans la commande", "G59.x non pris en charge", "G53 seulement avec G0 ou G1", ;
              "Axe superflu dans la commande", "Arc sans axe dans le plan choisi", ;
              "Cible de déplacement invalide", "Rayon d'arc invalide", "G2/G3 sans décalage dans le plan", ;
              "Mot G superflu", "G43.1 : décalage d'outil sur un axe interdit", "Numéro d'outil trop grand"}
  si n >= 1 et n <= taille(t) et t[n] <> ""
    retourner t[n]
  finsi
retourner "erreur inconnue"

fonction GRBL_TEXTE_ALARME(n)
  locale t = {"Fin de course matérielle déclenchée : position perdue, refaire l'origine", ;
              "Cible hors de la zone de travail (limites logicielles) : déplacement refusé", ;
              "Réinitialisation pendant un mouvement : position perdue, refaire l'origine", ;
              "Échec de palpage (état initial)", "Échec de palpage (pas de contact)", ;
              "Origine : réinitialisation pendant le cycle", "Origine : porte de sécurité ouverte pendant le cycle", ;
              "Origine : le fin de course ne se libère pas au recul", "Origine : fin de course introuvable", ;
              "Origine : double déclenchement des fins de course"}
  si n >= 1 et n <= taille(t)
    retourner t[n]
  finsi
retourner "alarme inconnue"

&& description des réglages $n (GRBL 1.1)
fonction GRBL_REGLAGES_INFO()
retourner {{0, "Durée d'impulsion de pas", "µs"}, {1, "Délai avant mise au repos des moteurs (255 : toujours alimentés)", "ms"}, ;
           {2, "Inversion des impulsions de pas (masque)", "masque"}, {3, "Inversion du sens des axes (masque X=1 Y=2 Z=4)", "masque"}, ;
           {4, "Inversion de l'activation des moteurs", "booléen"}, {5, "Inversion des fins de course", "booléen"}, ;
           {6, "Inversion de la sonde", "booléen"}, {10, "Rapport d'état (1 : MPos, 2 : tampon)", "masque"}, ;
           {11, "Déviation aux jonctions", "mm"}, {12, "Tolérance des arcs", "mm"}, ;
           {13, "Rapports en pouces", "booléen"}, {20, "Limites logicielles", "booléen"}, ;
           {21, "Fins de course matériels", "booléen"}, {22, "Cycle d'origine ($H)", "booléen"}, ;
           {23, "Sens de recherche d'origine (masque)", "masque"}, {24, "Vitesse lente d'origine", "mm/min"}, ;
           {25, "Vitesse de recherche d'origine", "mm/min"}, {26, "Anti-rebond des fins de course", "ms"}, ;
           {27, "Recul après origine", "mm"}, {30, "Puissance maximale du laser (S max)", "S"}, ;
           {31, "Puissance minimale du laser (S min)", "S"}, {32, "Mode laser (laser éteint pendant les G0, puissance suivant la vitesse en M4)", "booléen"}, ;
           {100, "Pas par mm en X", "pas/mm"}, {101, "Pas par mm en Y", "pas/mm"}, {102, "Pas par mm en Z", "pas/mm"}, ;
           {110, "Vitesse maximale en X", "mm/min"}, {111, "Vitesse maximale en Y", "mm/min"}, {112, "Vitesse maximale en Z", "mm/min"}, ;
           {120, "Accélération en X", "mm/s²"}, {121, "Accélération en Y", "mm/s²"}, {122, "Accélération en Z", "mm/s²"}, ;
           {130, "Course maximale en X", "mm"}, {131, "Course maximale en Y", "mm"}, {132, "Course maximale en Z", "mm"}}

&& ============================================================ machine virtuelle
&& Simule un GRBL 1.1 en mode laser : tampon de 128 octets, planificateur de 15 blocs,
&& déplacements à la vitesse demandée (surcharges comprises), alarmes de limites,
&& réglages $$, commandes temps réel. Sert aux essais sans graveur.

fonction VM_CREER()
  locale vm = {entree = "", sortie = {}, rx = {}, rx_octets = 0, plan = {}, ;
               x = 0, y = 0, z = 0, wcox = 0, wcoy = 0, wcoz = 0, absolu = vrai, ;
               f = 0, s = 0, laser = 0, etat = "Idle", maintien = faux, ;
               ovf = 100, ovr = 100, ovs = 100, t = horodatage(), mouv = nul, ;
               reglages = {}, gmode = 1, banniere = faux, t0 = horodatage(), ;
               brule = 0, lignes = 0}
  locale defauts = {{0, "10"}, {1, "25"}, {2, "0"}, {3, "0"}, {4, "0"}, {5, "0"}, {6, "0"}, {10, "1"}, ;
                    {11, "0.010"}, {12, "0.002"}, {13, "0"}, {20, "0"}, {21, "0"}, {22, "0"}, {23, "0"}, ;
                    {24, "25.000"}, {25, "500.000"}, {26, "250"}, {27, "1.000"}, {30, "1000"}, {31, "0"}, ;
                    {32, "1"}, {100, "80.000"}, {101, "80.000"}, {102, "80.000"}, {110, "6000.000"}, ;
                    {111, "6000.000"}, {112, "500.000"}, {120, "1000.000"}, {121, "1000.000"}, ;
                    {122, "100.000"}, {130, "130.000"}, {131, "130.000"}, {132, "10.000"}}
  pour chaque d dans defauts
    inserer d dans vm.reglages
  suivant
retourner vm

fonction VM_REGLAGE(vm, n)
  pour chaque d dans vm.reglages
    si d[1] = n
      retourner valeur(d[2])
    finsi
  suivant
retourner 0

procedure VM_DIRE(vm, l)
  inserer l dans vm.sortie
retourner

fonction VM_LIRE(vm)
  si non vm.banniere et horodatage() - vm.t0 > 0.3
    vm.banniere = vrai
    VM_DIRE(vm, "")
    VM_DIRE(vm, "Grbl 1.1h ['$' for help]")
  finsi
  si taille(vm.sortie) = 0
    retourner ""
  finsi
  locale s = joindre(vm.sortie, car(13) + car(10)) + car(13) + car(10)
  vm.sortie = {}
retourner s

procedure VM_RECEVOIR(vm, s)
  locale octets = binaire.octets(s)
  locale tampon = {}
  pour chaque b dans octets
    faire cas
    cas b = 63
      VM_STATUT(vm)
    cas b = 33
      si vm.etat = "Run" ou vm.etat = "Jog"
        vm.maintien = vrai
        vm.etat = "Hold"
      finsi
    cas b = 126
      si vm.maintien
        vm.maintien = faux
        vm.etat = sisinon(vm.mouv = nul, "Idle", "Run")
      finsi
    cas b = 24
      && réinitialisation : en mouvement, la position est perdue (alarme 3)
      locale bouge = vm.mouv <> nul et non vm.maintien
      vm.rx = {}
      vm.rx_octets = 0
      vm.plan = {}
      vm.mouv = nul
      vm.laser = 0
      vm.maintien = faux
      vm.entree = ""
      vm.ovf = 100
      vm.ovr = 100
      vm.ovs = 100
      VM_DIRE(vm, "")
      VM_DIRE(vm, "Grbl 1.1h ['$' for help]")
      vm.banniere = vrai
      si bouge
        vm.etat = "Alarm"
        VM_DIRE(vm, "ALARM:3")
      sinonsi vm.etat <> "Alarm"
        vm.etat = "Idle"
      finsi
    cas b = 0x85
      si vm.etat = "Jog"
        vm.plan = {}
        vm.mouv = nul
        vm.etat = "Idle"
      finsi
    cas b = 0x90
      vm.ovf = 100
    cas b = 0x91
      vm.ovf = min(200, vm.ovf + 10)
    cas b = 0x92
      vm.ovf = max(10, vm.ovf - 10)
    cas b = 0x93
      vm.ovf = min(200, vm.ovf + 1)
    cas b = 0x94
      vm.ovf = max(10, vm.ovf - 1)
    cas b = 0x95
      vm.ovr = 100
    cas b = 0x96
      vm.ovr = 50
    cas b = 0x97
      vm.ovr = 25
    cas b = 0x99
      vm.ovs = 100
    cas b = 0x9A
      vm.ovs = min(200, vm.ovs + 10)
    cas b = 0x9B
      vm.ovs = max(10, vm.ovs - 10)
    cas b = 0x9C
      vm.ovs = min(200, vm.ovs + 1)
    cas b = 0x9D
      vm.ovs = max(10, vm.ovs - 1)
    cas b = 10
      inserer vm.entree dans vm.rx
      vm.rx_octets += #vm.entree + 1
      si vm.rx_octets > 128
        VM_DIRE(vm, "[MSG:débordement du tampon de réception]")
      finsi
      vm.entree = ""
    cas b = 13
    autrement
      si b < 128
        vm.entree = vm.entree + car(b)
      finsi
    fincas
  suivant
  VM_EXECUTER(vm)
retourner

procedure VM_STATUT(vm)
  locale px = vm.x
  locale py = vm.y
  si vm.mouv <> nul
    locale m = vm.mouv
    locale k = 1
    si m.duree > 0
      k = min(1, m.ecoule / m.duree)
    finsi
    px = m.x0 + (m.x1 - m.x0) * k
    py = m.y0 + (m.y1 - m.y0) * k
  finsi
  locale st = vm.etat
  si st = "Hold"
    st = "Hold:0"
  finsi
  locale fs_v = 0
  locale fs_s = 0
  si vm.mouv <> nul et non vm.maintien
    fs_v = arrondi(vm.mouv.f * sisinon(vm.mouv.rapide, vm.ovr, vm.ovf) / 100)
    fs_s = sisinon(vm.mouv.rapide, 0, arrondi(vm.mouv.s * vm.ovs / 100))
  finsi
  VM_DIRE(vm, "<" + st + "|MPos:" + chaine(px, 1, 3) + "," + chaine(py, 1, 3) + "," + chaine(vm.z, 1, 3) + ;
          "|Bf:" + (15 - taille(vm.plan)) + "," + (128 - vm.rx_octets) + "|FS:" + fs_v + "," + fs_s + ;
          "|WCO:" + chaine(vm.wcox, 1, 3) + "," + chaine(vm.wcoy, 1, 3) + "," + chaine(vm.wcoz, 1, 3) + ;
          "|Ov:" + vm.ovf + "," + vm.ovr + "," + vm.ovs + ">")
retourner

&& lignes reçues → planificateur (au plus 15 blocs) ; « ok » dès qu'une ligne est prise
procedure VM_EXECUTER(vm)
  tantque taille(vm.rx) > 0 et taille(vm.plan) < 15
    locale l = vm.rx[1]
    retirer(vm.rx, 1)
    vm.rx_octets -= #l + 1
    locale rep = VM_LIGNE(vm, l)
    si rep <> ""
      VM_DIRE(vm, rep)
    finsi
  fintantque
retourner

fonction VM_MOT(u, lettre)
  && valeur du mot « lettre » (X12.5) dans une ligne en majuscules ; nul s'il manque
  locale p = position(lettre, u)
  si p = 0
    retourner nul
  finsi
  locale j = p + 1
  locale n = #u
  tantque j <= n
    locale c = souschaine(u, j, 1)
    si position(c, "0123456789.-+") = 0
      sortir
    finsi
    j += 1
  fintantque
  si j = p + 1
    retourner nul
  finsi
retourner valeur(souschaine(u, p + 1, j - p - 1))

fonction VM_LIGNE(vm, l)
  locale u = majuscule(rogner(l))
  vm.lignes += 1
  si u = ""
    retourner "ok"
  finsi
  si vm.etat = "Alarm" et non (commencepar(u, "$X") ou commencepar(u, "$H") ou u = "$$" ou commencepar(u, "$I") ou commencepar(u, "$G") ou commencepar(u, "$#"))
    retourner "error:9"
  finsi
  si commencepar(u, "$")
    faire cas
    cas u = "$$"
      pour chaque d dans vm.reglages
        VM_DIRE(vm, "$" + d[1] + "=" + d[2])
      suivant
      retourner "ok"
    cas u = "$I"
      VM_DIRE(vm, "[VER:1.1h.20190825:Machine virtuelle Laser Lexis+]")
      VM_DIRE(vm, "[OPT:VL,15,128]")
      retourner "ok"
    cas u = "$G"
      VM_DIRE(vm, "[GC:G" + sisinon(vm.gmode = 0, "0", "1") + " G54 G17 G21 " + sisinon(vm.absolu, "G90", "G91") + " G94 M" + sisinon(vm.laser = 0, "5", sisinon(vm.laser = 3, "3", "4")) + " M9 T0 F" + vm.f + " S" + vm.s + "]")
      retourner "ok"
    cas u = "$#"
      VM_DIRE(vm, "[G54:" + chaine(vm.wcox, 1, 3) + "," + chaine(vm.wcoy, 1, 3) + ",0.000]")
      VM_DIRE(vm, "[G28:0.000,0.000,0.000]")
      VM_DIRE(vm, "[G30:0.000,0.000,0.000]")
      VM_DIRE(vm, "[G92:0.000,0.000,0.000]")
      VM_DIRE(vm, "[TLO:0.000]")
      retourner "ok"
    cas u = "$X"
      si vm.etat = "Alarm"
        vm.etat = "Idle"
        VM_DIRE(vm, "[MSG:Caution: Unlocked]")
      finsi
      retourner "ok"
    cas u = "$H"
      si VM_REGLAGE(vm, 22) = 0
        retourner "error:5"
      finsi
      vm.x = 0
      vm.y = 0
      vm.etat = "Idle"
      retourner "ok"
    cas commencepar(u, "$J=")
      retourner VM_MOUVEMENT(vm, souschaine(u, 4), vrai)
    cas position("=", u) > 0
      locale k = valeur(souschaine(u, 2, position("=", u) - 2))
      locale v = souschaine(u, position("=", u) + 1)
      pour chaque d dans vm.reglages
        si d[1] = k
          d[2] = v
          retourner "ok"
        finsi
      suivant
      retourner "error:3"
    autrement
      retourner "error:3"
    fincas
  finsi
retourner VM_MOUVEMENT(vm, u, faux)

fonction VM_MOUVEMENT(vm, u, est_jog)
  locale absolu = vm.absolu
  locale g92 = faux
  locale g10 = faux
  pour chaque mo dans GC_MOTS(u)
    si mo[1] = "G"
      locale g = mo[2]
      faire cas
      cas g = 0 ou g = 1 ou g = 2 ou g = 3
        si non est_jog
          vm.gmode = sisinon(g = 0, 0, 1)
        finsi
      cas g = 90
        absolu = vrai
        si non est_jog
          vm.absolu = vrai
        finsi
      cas g = 91
        absolu = faux
        si non est_jog
          vm.absolu = faux
        finsi
      cas g = 92
        g92 = vrai
      cas g = 10
        g10 = vrai
      cas g = 4 ou g = 17 ou g = 20 ou g = 21 ou g = 54 ou g = 94 ou g = 53 ou g = 28 ou g = 40 ou g = 49 ou g = 80
      autrement
        retourner "error:20"
      fincas
    finsi
  suivant
  locale fv = VM_MOT(u, "F")
  si fv <> nul
    vm.f = fv
  finsi
  locale sv = VM_MOT(u, "S")
  si sv <> nul
    vm.s = sv
  finsi
  locale mv = VM_MOT(u, "M")
  si mv = 3
    vm.laser = 3
  sinonsi mv = 4
    vm.laser = 4
  sinonsi mv = 5
    vm.laser = 0
  finsi
  locale xv = VM_MOT(u, "X")
  locale yv = VM_MOT(u, "Y")
  locale zv = VM_MOT(u, "Z")
  && position de travail actuelle (fin du dernier bloc planifié)
  locale fx = vm.x
  locale fy = vm.y
  si taille(vm.plan) > 0
    fx = vm.plan[taille(vm.plan)].x1
    fy = vm.plan[taille(vm.plan)].y1
  sinonsi vm.mouv <> nul
    fx = vm.mouv.x1
    fy = vm.mouv.y1
  finsi
  si g92 ou g10
    && origine de travail : la position actuelle devient (X, Y)
    si xv <> nul
      vm.wcox = fx - xv
    finsi
    si yv <> nul
      vm.wcoy = fy - yv
    finsi
    retourner "ok"
  finsi
  si xv = nul et yv = nul et zv = nul
    si est_jog
      retourner "error:16"
    finsi
    retourner "ok"
  finsi
  locale tx = fx
  locale ty = fy
  si absolu
    si xv <> nul
      tx = xv + vm.wcox
    finsi
    si yv <> nul
      ty = yv + vm.wcoy
    finsi
  sinon
    tx = fx + (xv ou 0)
    ty = fy + (yv ou 0)
  finsi
  && limites logicielles
  si VM_REGLAGE(vm, 20) = 1 ou est_jog
    si tx < -0.001 ou ty < -0.001 ou tx > VM_REGLAGE(vm, 130) + 0.001 ou ty > VM_REGLAGE(vm, 131) + 0.001
      si est_jog
        retourner "error:15"
      finsi
      vm.etat = "Alarm"
      vm.plan = {}
      vm.mouv = nul
      VM_DIRE(vm, "ALARM:2")
      retourner ""
    finsi
  finsi
  locale rapide = (vm.gmode = 0) et non est_jog
  locale f = vm.f
  si rapide
    f = min(VM_REGLAGE(vm, 110), VM_REGLAGE(vm, 111))
  finsi
  si f <= 0
    retourner "error:22"
  finsi
  inserer {x0 = fx, y0 = fy, x1 = tx, y1 = ty, f = f, rapide = rapide, s = vm.s, est_jog = est_jog, ;
           laser = vm.laser, duree = 0, ecoule = 0} dans vm.plan
retourner "ok"

&& fait avancer la simulation au temps réel
procedure VM_AVANCER(vm)
  locale t = horodatage()
  locale dt = t - vm.t
  vm.t = t
  si vm.maintien ou vm.etat = "Alarm"
    retourner
  finsi
  tantque dt > 0
    si vm.mouv = nul
      si taille(vm.plan) = 0
        si vm.etat = "Run" ou vm.etat = "Jog"
          vm.etat = "Idle"
        finsi
        sortir
      finsi
      locale m = vm.plan[1]
      retirer(vm.plan, 1)
      locale d = racine((m.x1 - m.x0) ^ 2 + (m.y1 - m.y0) ^ 2)
      m.duree = d / max(1, m.f) * 60
      m.ecoule = 0
      vm.mouv = m
      vm.etat = sisinon(m.est_jog, "Jog", "Run")
      VM_EXECUTER(vm)
    finsi
    locale m = vm.mouv
    locale ov = sisinon(m.rapide, vm.ovr, vm.ovf) / 100
    locale reste_t = (m.duree - m.ecoule) / ov
    si reste_t <= dt
      dt -= reste_t
      vm.x = m.x1
      vm.y = m.y1
      si non m.rapide et m.laser > 0 et m.s > 0
        vm.brule += m.duree
      finsi
      vm.mouv = nul
    sinon
      m.ecoule += dt * ov
      dt = 0
    finsi
  fintantque
retourner
