# Glossaire FinOps Azure

## A

**Advisor** — Service Azure gratuit qui analyse vos métriques et propose des recommandations chiffrées (catégories : Cost, Security, Reliability, Performance, Operational Excellence).

**AHB** — *Azure Hybrid Benefit*. Permet de réutiliser vos licences Windows Server / SQL Server / RHEL / SUSE on-prem dans Azure pour éviter de payer la licence dans la VM.

**Allocation** — Mécanisme de répartition des coûts aux unités métier consommatrices (BU, projet, application). Repose sur tags + Cost Management.

**AKS** — *Azure Kubernetes Service*. Hébergement Kubernetes managé. Peut bénéficier de Spot node pools pour -90 % sur les workers stateless.

**Archive (tier)** — Tier Blob Storage le moins cher (~0,001 €/Go/mois). Réhydratation requise pour accéder aux données (jusqu'à 15h en Standard priority).

## B

**Basic Logs** — Tier moins cher de Log Analytics (depuis 2022). ~80 % moins cher que le tier Analytics, mais avec recherches limitées.

**Budget** — Seuil de dépense défini sur une souscription / RG / MG / tag. Déclenche des alertes (50/80/100/110 %) mais ne bloque pas automatiquement.

**Burstable VMs (B-series)** — VMs avec banque de crédits CPU. Bon compromis pour les workloads avec CPU avg < 10 % mais pics réguliers.

## C

**Capacity Reservation Group (CRG)** — Réservation de capacité **physique** Azure (≠ Reserved Instance financière). Facture **24/7 au prix VM**, **même sans VM dessus**. Source d'erreur très coûteuse (cf. [Quick Win #4](../docs/04-orphan-resources.md)).

**Commitment Tier (Log Analytics)** — Engagement d'ingestion (100 GB/jour, 200 GB/jour...) qui réduit le tarif au Go de 15-30 %.

**Compute** — Catégorie de coût comprenant VMs, AKS nodes, App Service Plans, Container Apps, Functions Premium.

**Cool (tier)** — Tier Blob entre Hot et Cold. -47 % vs Hot. Minimum retention 30j.

**Cold (tier)** — Tier Blob plus froid que Cool. -81 % vs Hot. Minimum retention 90j.

**Cost analysis** — Vue interactive de Cost Management : par service, RG, tag, etc.

**Cost Management** — Service Azure gratuit pour analyser, allouer et exporter les coûts.

## D

**Deallocate** — Mettre une VM hors tension *et* libérer la capacité Azure. Pas de facturation compute mais facturation du stockage. À ne pas confondre avec "Stop" (qui maintient la capacité réservée).

**Deny (policy effect)** — Bloque la création / modification d'une ressource non-conforme.

## E

**Egress** — Trafic réseau **sortant** d'Azure. Toujours facturé (5 premiers Go gratuits par mois en général). À l'inverse de **ingress** (gratuit).

**EA** — *Enterprise Agreement*. Contrat d'engagement annuel avec Microsoft, généralement avec Software Assurance incluse.

**ESU** — *Extended Security Updates*. Patches de sécurité pour les versions Windows/SQL Server hors support standard.

**Eviction (Spot VMs)** — Récupération par Azure d'une VM Spot avec 30 s de préavis. Deux politiques : `Deallocate` (préserve la VM) ou `Delete` (supprime).

## F

**FinOps** — Discipline qui combine pratique financière, opérationnelle et culturelle pour maximiser la valeur business du cloud.

**FinOps Framework** — Référentiel ouvert publié par la FinOps Foundation.

**FinOps Hub** — Solution Microsoft (Bicep + Power BI) pour industrialiser le reporting FinOps. Partie du FinOps Toolkit.

**FOCUS** — *FinOps Open Cost & Usage Specification*. Standard de format de données multi-cloud.

**Forecast** — Prévision Azure de la fin de mois basée sur la consommation actuelle.

## G

**Granularité** — Niveau de découpage des coûts (Daily, Monthly, Hourly...).

## H

**Hot (tier)** — Tier Blob par défaut. Le plus cher en stockage, le moins cher en accès.

**Hybrid Benefit** — Voir AHB.

## I

**IOPS** — *Input/Output Operations Per Second*. Métrique critique pour le sizing des disques.

## K

**KQL** — *Kusto Query Language*. Langage de requête utilisé par Azure Resource Graph, Azure Monitor, Log Analytics, Sentinel.

## L

**License Mobility** — Inclus dans AHB : autorise l'usage simultané d'une licence on-prem + cloud pendant 180 jours (migration).

**Lifecycle Management** — Policy automatique sur Storage Accounts : déplace les blobs entre tiers selon l'âge ou la dernière modification.

**Log Analytics** — Workspace de stockage et requête de logs. Tarif principal d'Azure Monitor / Sentinel.

## M

**Managed Disk** — Disque géré par Azure (vs disque non managé sur un Storage Account). Standard depuis 2017.

**Management Group (MG)** — Conteneur hiérarchique de souscriptions. Permet d'appliquer policies et RBAC à grande échelle.

**MCP** — *Model Context Protocol*. Protocole d'Anthropic pour exposer des données aux LLMs (Claude, GPT, etc.).

## O

**Orphan resource** — Ressource qui continue à facturer alors que son contexte d'usage a disparu (disque sans VM, IP sans LB, snapshot oublié...).

## P

**PaaS** — *Platform as a Service*. Services managés (App Service, SQL Database, Cosmos DB...).

**PAYG** — *Pay-as-you-go*. Tarif standard, sans engagement.

**Premium SSD / SSD v2 / Ultra SSD** — Tiers de disques managés performants. Cf. [Quick Win #6](../docs/06-managed-disks.md).

**Private Link** — Connexion privée aux services PaaS via le VNet. Élimine l'egress public.

## R

**Reserved Instance (RI)** — Engagement 1 ou 3 ans sur un SKU + région spécifique. Jusqu'à -72 % vs PAYG. Échangeable.

**Resource Graph** — Service Azure pour requêter en KQL toutes les ressources du tenant.

**Right-sizing** — Ajuster la taille d'une VM/DB à son usage réel. Souvent présenté comme un quick win, en pratique un chantier de fond.

## S

**SA / Software Assurance** — Contrat Microsoft qui débloque l'AHB.

**Savings Plan for Compute** — Engagement $/h flexible toutes régions/SKUs compute. Jusqu'à -65 % vs PAYG. Plus flexible que RI.

**Sentinel** — SIEM Microsoft basé sur Log Analytics. Add-on facturé en plus.

**SKU** — Identifiant de configuration produit (ex: `Standard_D4s_v5`).

**Smart Tier** — Évolution automatisée du Lifecycle Management Blob (2026). Glissement automatique Hot → Cool → Cold + remontée à l'accès.

**Spot VM** — VM achetée sur la capacité Azure inutilisée. Jusqu'à -90 %, avec risque d'éviction (30 s).

**Standard SSD / HDD** — Tiers de disques moins chers que Premium. Suffisants pour la majorité des workloads non-critiques.

## T

**Tag** — Métadonnée clé-valeur sur une ressource. Base de la gouvernance (Environment, Owner, CostCenter, etc.).

**Tag inheritance** — Héritage des tags du RG vers les ressources (Cost Management settings).

**TCO** — *Total Cost of Ownership*. Coût total d'une application (compute + stockage + DB + monitoring + bandwidth + licences).

## U

**Utilization (Reservations)** — % d'utilisation effective d'une réservation. Cible : > 95 %.

## V

**VMSS** — *Virtual Machine Scale Set*. Cluster de VMs auto-scalables. Supporte le Spot mix.

**vCore** — Unité de calcul des SQL Databases (modèle vCore-based).

## W

**Well-Architected Framework (WAF)** — Référentiel d'architecture Azure (5 piliers dont Cost optimization).
