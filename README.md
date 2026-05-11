# Enumération de sous-domaine pour un scope 


L'objectif de ce script est de permettre la recherche de sous-domaines à partir d'un domaine principal. Donc nous irons fouiller dans plusieurs base de données afin de resortir tous les sous-domaines. Nous ferons une recherche verticale et horizontale.  

## Prérequis
Pour que le script fonctionne de manière optimale, on doit :
* Etre sur une distribution Linux ;
* Télécharger et installer `amass`, `subfinder`, `curl`, `jq`, `sed`, `sort`, `assetfinder`, `openssl`, `grep`, `tr`, `gau`, `unfurl`, `cero`, `ffuf`, `puredns`, `anew`, `altdns`, `dnsx`, `naabu`,`httpx`, `gowitness`, etc.


## Exécution 
Une fois fois le périmètre définit, nous connaissons exactement sur quoi notre recherche va se focaliser (soit un domaine, soit plusieurs). La suite c'est de rechercher dans ces fichiers des éléments que les developpeurs auraient pu laisser fuiter/oublier dans le code par manque d'inattention. C'est justement l'objectif de ce script. Pour l'exécuter on pourra procéder de  plusieurs manière.   

1. Pour un Dossier
Si nous voulons faire cette recherche de sous-domaines sur tous plusieurs domaines (`ex : balebawilfrie.cloud, manageme.cloud`) se trouvant dans un repertoire/folder. Dans ce cas cas, nous allons procédé de la manière suivante :
```bash
    ./subdomain_enumeration.sh ./subdomain
```
2. Pour un fichier
Si nous voulons faire cette recherche de sous-domaines pour un domaine spécifique (`ex : balebawilfrie.cloud`). Dans ce cas cas, nous allons procédé de la manière suivante :

```bash
    ./subdomain_enumeration.sh domain
```  

  
__NB :__ A la place du chemin *relatif*, nous pouvons aussi utiliser le chemin *absolu*.
