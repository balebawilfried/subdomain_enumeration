#!/bin/bash

# ========= Configuration =========
WORDLIST_PATH="$HOME/wordlists/sub_domain_wordlist.txt"
PERM_WORDLIST="$HOME/wordlists/perm.txt"
RESOLVERS_FILE="$HOME/wordlists/resolvers.txt"
BASE_WORK_DIR="/mnt/diskdrive"
# =================================

# Vérification des prérequis 
check_tools(){
    if ! command -v $tool &> /dev/null; then
        echo "L'outil $tool n'est pas installé. Veuillez l'installer avant de continuer."
        exit 1
    fi
}


check_file(){
    if [! -f "$1"]; then
        echo "Erreur: Le fichier '$1' n'existe pas. veuillez le créer ou vérifier le chemin."
        exit 1
}

# Vérification des outils, il faut d'abord installer les outils suivants 
check_tools "amass"
check_tools "subfinder"
check_tools "curl"
check_tools "jq"
check_tools "sed"
check_tools "sort"
check_tools "assetfinder"
check_tools "openssl"
check_tools "grep"
check_tools "tr" __
check_tools "gau" __
check_tools "unfurl"
check_tools "cero" __sudo su
check_tools "ffuf"
check_tools "puredns"
check_tools "anew"
check_tools "altdns"
check_tools "dnsx"
check_tools "naabu"
check_tools "httpx"
check_tools "gowitness"

# vérifier les chemins essentiels 
check_file "$WORDLIST_PATH"
check_file "$RESOLVERS_FILE"

# Créer le repertoire de base s'il n'existe pas
mkdir -p "$BASE_WORK_DIR"

# Fonction principale d'énumératio pour un domaine 
enumerer_domaine(){
    local target_domain="$1"
    local base_domain=$(echo "$target_domain" | grep -op '[a-zA-Z0-9-]+\.[a-zA-Z]{2,}(?:\.[a-zA-Z]{2,})?') # Extrait

    echo "--- Démarrage de l'énumération pour le domaine $base_domain ---"

    # Créer le répertoire de travail dans /mnt/pcloud_drive
    local work_dir="$BASE_WORK_DIR/wildcards/$base_domain"
    mkdir -p "$work_dir"
    cd "$work_dir" || { echo "Erreur: Impossible de changer de répertoire vers $work_dir"; return 1; }
    echo "Répertoire de travail: $(pwd)"

    #1. Amass
    echo" [1/22] Exécution d'Amass..."
    amass enum -brute -active -d "$base_domain" -r 208.67.220.222,8.8.4.4,1.0.0.1,208.67.222.222,198.82.247.34,129.250.35.251,8.8.8.8,195.113.144.194 -o "amass_${base_domain}.txt" &> /dev/null
    echo " Amass terminé."
    
    #2. Subfinder
    echo" [2/22] Exécution de Subfinder..."
    subfinder -d "$base_domain" -o "subfinder_${base_domain}.txt" &> /dev/null
    echo " Subfinder terminé."
    
    #3. Crt.sh
    echo " [3/22] Récupération via Crt.sh..."
    curl -s "https://crt.sh/?q=%25.$base_domain&output=json" | jq -r '.[].name_value' | sed 's/\*\.\?//g' | sort -u >> "crtsh_${base_domain}.txt" 
    echo " Crt.sh terminé." 

    #4. Assetfinder
    echo " [4/22] Exécution d'Assetfinder..."
    assetfinder --subs-only "$base_domain" > "assetfinder_${base_domain}.txt"
    echo " Assetfinder terminé."

    #5. CSP Headers
    echo "[5/22] Récupération via CSP Headers..."
    curl -I -s "https://$base_domain" | grep -iE "content-security-policy|CSP" | tr " " "\n" | grep "\." | tr -d ";" | sed 's/\*\.//g' | sort -u "csp_${base_domain}.txt" 
    echo " CSP Headers terminés."

    #6. Certificat Openssl
    echo "[6/22] Récupération via certificats SSL (Openssl)..."
    openssl s_client -connect "$base_domain":443 -servername "$base_domain" 2>/dev/null | openssl x509 -nout -text |
    echo " Openssl terminé." 

    #7. Gau
    echo " [7/22] Récupération via Gau..."
    echo "$base_domain" | gau --subs | unfurl -u domains | sort -u > "gau_${$base_domain}.txt"
    echo " Gau terminé."

    #8. Cero
    echo " [8/22] Exécution de cero..."
    cero "$base_domain" 2>/dev/null | sed 's/^\*\.//' | grep -E "\." | sort -u > "cero_${$base_domain}.txt"
    echo " Cero terminé."

    #9. Ffuf (Subdomain Bruteforce)
    echo " [9/22] Exécution de Ffuf (Bruteforce)..."
    if[ -f "$WORDLIST_PATH"]; then
        ffuf -u "https://FUZZ.$base_domain" -w "$WORDLIST_PATH" -c -t 350 -mc 200,403 -fs 0 -of "ffud_${$base_domain}"
    else
        echo "Avertissement: $WORDLIST_PATH non trouvé pour Ffuf."
    fi
    echo " Ffuf (Bruteforce) terminé."

    #10. Ffuf (vhosts)
    echo " [10/22] Exécution de Ffuf (vhost)..."
    if [ -f "$WORDLIST_PATH"]; then
        ffuf -u "https://$base_domain" -H "Host: FUZZ.$base_domain" -w "$WORDLIST_PATH" -mc 200 -of md -o "ffuf_vhosts_${base_domain}"
    else
        echo "Avertissement: $WORDLIST_PATH non trouvé Ffuf vhosts."
    fi
    echo " Ffuf (vhosts) terminé."

    #11. Puredns bruteforce
    echo " [11/22] Exécution de Puredns (Bruteforce)..."
    if [ -f "$WORDLIST_PATH"] && [ -f "$RESOLVERS_FILE" ]; then
        puredns bruteforce "$WORDLIST_PATH" "$RESOLVERS_FILE" >  "puredns_${base_domain}.txt" &> /dev/null
    else
        echo "Avertissement: wordlist ou resolvers non trouvés pour la Bruteforce avec puredns."
    fi
    echo " Puredns (Bruteforce) terminé."

    #12 Bucket Cloud

    #13. Regroupement des sous domaines trouvés (avant permutation)
    echo "[13/22] Consolidation des sous-domaines..."
    cat *_"$base_domain".txt | grep -Eo '[a-zA-Z0-9\.\-]+\.'$base_domain'' | sort -u | grep "$base_domain" > "subdomains_${base_domain}.txt"
    echo " Regroupement terminé."

    #14. Altdns (permutation)
    echo "[14/22] Exécution d'Altdns (permutation)..."
    if [ -f "subdomains_${base_domain}.txt" ] && [ -f "$PERM_WORDLIST" ]; then
        altdns -i "subdomains_${base_domain}.txt" -o "all_subdomains_${base_domain}.txt" -w "$PERM_WORDLIST" &> /dev/null
    else
        echo "Avertissement: subdomains_${base_domain}.txt ou $PERM_WORDLIST non trouvés pour Altdns."
    fi
    echo " Altdns terminé."

    #15. Dnsx (résolutions de sous-domaines permutés + initiaux)
    echo "[15/22] Résolution des sous-domaines avec Dnsx..."
    #cat "subdomains_${base_domain}.txt" "allsubdomains_${base_domain}.txt" | sort -u > "combined_for_resolution_${base_domain}"
    cat "subdomains_${base_domain}.txt"  | sort -u > "combined_for_resolution_${base_domain}"
   if [ -f "$RESOLVERS_FILE" ]; then
        dnsx -silent -r "$RESOLVERS_FILE" -l "combined_for_resolution_${base_domain}.txt" -o "live_subdomain_${base_domain}.txt"
    else
        echo "Avertissement: $RESOLVERS_FILE non trouvé pour Dnsx."
    fi
    echo " Dnsx terminé."

    #16. Naabu (scan de ports)
    echo " [16/22] Exécution de Naabu (scan de ports)..."
    if [ -f "live_subdomain_${base_domain}.txt"]; then
        naabu -list "live_subdomain_${base_domain}.txt" -p - -exlude-cdn -o "live_subdomain_open_ports_${base_domain}.txt"
    else
        echo "Avertissement: live_subdomain_${base_domain}.txt non trouvé par Naabu."
    fi
    echo " Naabu terminée."

    #17. Httpx (sur les ports ouvers)
    echo " [17/22] Exécution de Httpx (sur les ports ouverts)..."
    if [ -f "live_subdomain_open_ports_${base_domain}.txt"]; then
        httpx -list "live_subdomain_open_ports_${base_domain}.txt" -silent -o "http1_${base_domain}.txt" &> /dev/null
    else
        echo "Avertissement: live_subdomain_open_ports_${base_domain}.txt non trouvé pour Httpx."
    fi
    echo " Httpx (ports ouverts) terminé."

    #18 Httpx (sur tous les sous-domaines vivants)
    echo "[18/22] Exécution de Httpx (sur tous les sous-domaines vivants)..."
    if [ -f "live_subdomain_${base_domain}.txt"]; then 
        httpx -list "live_subdmain_${base_domain}.txt" -silent -o "httpx2_${base_domain}.txt" &> /dev/null
    else
        echo "Avertissement: live_subdomain_${base_domain}.txt non trouvé pour Httpx."
    fi
    echo " Httpx (sur tous les sous-domaines vivants) terminé."

    #19. Combinaison des résultats Httpx
    echo "[19/22] Combinaison des résultats de Httpx..."
    cat "httpx1_${base_domain}.txt" "httpx2_${base_domain}.txt" | sort -u | tee "httpx_live_${base_domain}.txt"
    echo "Combinaison httpx terminé"

    #20.  Filtrage final des sous domaines actifs et redirection 
    echo "[20/22] Filtrage final des sous domaines actifs..."
    if [ -f "httpx_live_${base_domain}.txt"]; then
        httpx -list "httpx_live_${base_domain}.txt" --follow-redirects -silent | sort -u | grep -Eo '[a-zA-Z0-9\.\-]+\'
    else
        echo "Avertissement: httpx_live_${base_domain}.txt non trouvé pour le filtrage final."
    fi
    echo "Filtrage final terminé. Résultats dans live_subs_${base_domain}.txt"

    #21. Gowitness - capture d'écrans des sous domaines actifs
    echo "[21/22] Exécution de Gowitness (captures d'écran)..."
    if [ -f "live_subs_${base_domain}.txt"]; then
        #Créer le repertoire des screenshots
        mkdir -p screenshots

        #Détection automatique du chemin Chrome sur Linux
        chrome_path=""
        if [ -x "/usr/bin/google-chrome"]; then
            chrome_path="/usr/bin/google-chrome"
        elif [ -x "/usr/bin/google-chrome-stable"]; then
            chrome_path="/usr/bin/google-chrome-stable"
        elif [ -x "/usr/bin/chromim"]; then
            chrome_path="/usr/bin/chromim"
        elif [ -x "/usr/bin/chromim-browser"]; then
            chrome_path="/usr/bin/chromim-browser"
        elif [ -x "/snap/bin/chromim"]; then 
            chrome_path="/snap/bin/chromim"
        else
            echo "Avertissement: Aucun navigateur Chrome|Chromium trouvé. Tentative sans spécifier le chemin..."
        fi

        if [ -n "$chrome_path"]; then 
            gowitness scan file -f "liver_subs_${base_domain}.txt" --chrome-path "$chrome_path" --screeshot-path screenshots
        else 
            echo "Avertissement: Aucun navigateur CHrome/Chromium trouvé. Tentative sans spécifier le chemin..."
        fi
    else
        echo "Avertissement: live_subs_${base_domain}.txt non trouvé pour Gowitness"
    fi
    echo "Gowitness terminé."

    #22. Résumé final
    echo "[22/22 Génération d'un résumé final...]"
    {
        echo "=== RESUME DE L'ENUMERATION POUR $base_domain ==="
        echo "Date: $(date)"
        echo "Répertoire de travail: $work_dir"
        echo ""

        if [ -f "live_subs_${base_domain}.txt"]; then 
            echo "Sous-domaines actifs trouvés: $(wc -l < "live_subs_${base_domain}.txt")"
        fi

        echo ""
        echo "Fichiers générés:"
        ls -la *_"${base_domain}".txt 2>/dev/null | awk '{print " " $9 " (" $5" bytes)"}'
    }
}

# --- Logique de traitement des entrées ---
if ["$#" -eq 0]; then 
    echo "Utilisation: $0 <domaine_cible> | $0 -l <liste_de_domaines.txt>"
    echo ""
    echo " $0 exemple.com"
    echo " $0 -l domaine.txt"
    echo ""
    echo "Le script créera les résultats dans: $BASE_WORK_DIR/wildcards/"
    exit 1
elif [ "$#" -eq 1]; then 
    # Traiter un seul domaine
    enumerer_domaine "$1"
elif ["$#" -eq 2] && [ "$1" == "-1"]; then 
    # Traiter une liste de domaines 
    input_file="$2"
    check_file="$input_file"
    echo "Traitement de la liste de domaines: $input_file"
    echo ""
    while IFS= read -r domain || [[ -n "$domain"]]; do
        if [ -n "$domain"] && [[ ! "$domain" =~ ^[[:space:]]*#]]; then 
            enumerer_domaine "$domain"
        fi 
    done < "$input_file"
else
    echo "Utilisation: $0 <domaine_cible> | $0 -l <liste_de_domaines.txt>"
    exit 1
fi

echo "=== SCRIPT TERMINE ==="