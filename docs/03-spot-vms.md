# Quick Win #3 — Spot Virtual Machines

> **Économies typiques** : jusqu'à **-90 %** vs Pay-as-you-go
> **Effort** : Moyen (architecture à adapter)
> **Risque** : Eviction avec 30 s de préavis — workloads stateless uniquement

## Principe de fonctionnement

Azure dispose en permanence d'une **capacité compute en surplus** dans ses datacenters — capacité provisionnée mais non utilisée par les clients Pay-as-you-go ou Réservations. Plutôt que de laisser cette capacité inutile, Microsoft la revend à prix cassé via le mécanisme des **Spot VMs**.

### Le chiffre

**Jusqu'à -90 %** par rapport au tarif Pay-as-you-go classique.

Exemple : une VM `Standard_D8s_v3` qui coûte ~330 €/mois en normal peut descendre à **30-40 €/mois** en Spot. Sur du batch nocturne ou des runners CI/CD intensifs, l'économie est massive.

### La contrepartie : l'éviction

Azure peut récupérer votre VM avec **30 secondes de préavis** dès qu'il a besoin de la capacité pour d'autres clients.

#### Deux types d'éviction

| Type | Comportement |
|---|---|
| **Capacity-only** | Éviction uniquement si manque de capacité |
| **Price and Capacity** | Éviction aussi si le prix Spot dépasse votre Max Price |

#### Deux politiques d'éviction

| Politique | Effet |
|---|---|
| **Deallocate** (défaut) | VM stoppée mais redéployable plus tard (vous payez le stockage) |
| **Delete** | VM supprimée avec ses disques (plus de coût) |

---

## Workloads adaptés

| Workload | Adapté ? | Pourquoi |
|---|:---:|---|
| Batch nocturne / ETL | Très adapté | Tolérant aux interruptions, checkpoints possibles |
| Rendering vidéo / 3D | Très adapté | Re-render facile, gain massif sur les fermes |
| Runners CI/CD (GitHub Actions, AzDO) | Très adapté | Si un build échoue : relance |
| Environnements DEV/TEST stateless | Adapté | Si une VM tombe : on en relance une |
| AKS — node pools additionnels (autoscaler) | Très adapté | Kubernetes reschedule les pods |
| HPC parallélisable (Monte Carlo, ML training) | Adapté | Avec checkpoints |
| Web frontends stateless derrière un Load Balancer | Mitigé | Possible avec mix Spot + On-Demand |
| **VMs de PROD avec utilisateurs finaux** | À éviter | Eviction = perte de session |
| **Bases de données / Stateful workloads** | À éviter | Corruption possible |
| **Domain Controllers, AD, services critiques** | À éviter | SLA incompatible |

---

## Configuration

### Via Azure CLI — VM individuelle

```bash
az vm create -g rg-batch -n vm-batch-spot-01 \
  --image Ubuntu2204 \
  --size Standard_D4s_v5 \
  --priority Spot \
  --eviction-policy Deallocate \
  --max-price -1 \
  --admin-username azureuser \
  --generate-ssh-keys
```

| Paramètre | Valeurs |
|---|---|
| `--priority Spot` | Active le mode Spot |
| `--eviction-policy` | `Deallocate` (préserve la VM) ou `Delete` (supprime tout) |
| `--max-price -1` | `-1` = prix max = prix On-Demand (recommandé) |
| `--max-price 0.05` | Cap à 0.05 USD/h |

### Via Bicep — VMSS Spot

Voir [scripts/bicep/vmss-spot.bicep](../scripts/bicep/vmss-spot.bicep).

### Mix Spot + On-Demand dans un VMSS

L'option **Spot Mix** d'un VMSS permet de définir un ratio :

```bicep
properties: {
  spotRestorePolicy: {
    enabled: true
    restoreTimeout: 'PT1H'
  }
  priorityMixPolicy: {
    baseRegularPriorityCount: 2          // toujours 2 VMs On-Demand
    regularPriorityPercentageAboveBase: 30  // 30% On-Demand au-delà
  }
  virtualMachineProfile: {
    priority: 'Spot'
    evictionPolicy: 'Deallocate'
  }
}
```

➡ Garantit un baseline résilient + scale-out massif en Spot.

---

## AKS — Spot Node Pools

C'est l'un des meilleurs cas d'usage. Kubernetes reschedule automatiquement les pods.

```bash
az aks nodepool add \
  --resource-group rg-aks-prod \
  --cluster-name aks-prod-01 \
  --name spotpool \
  --priority Spot \
  --eviction-policy Delete \
  --spot-max-price -1 \
  --enable-cluster-autoscaler \
  --min-count 0 \
  --max-count 10 \
  --node-vm-size Standard_D4s_v5
```

Marquer les workloads tolérants à l'éviction avec :
- **Node taint** sur le pool : `kubernetes.azure.com/scalesetpriority=spot:NoSchedule`
- **Toleration** sur les pods déployés dessus

[Documentation AKS Spot pools](https://learn.microsoft.com/azure/aks/spot-node-pool)

---

## Voir les prix Spot en temps réel

- [Spot VM pricing page](https://azure.microsoft.com/pricing/spot/) — affiche l'**eviction rate** par SKU/région
- [Pricing Calculator](https://azure.microsoft.com/pricing/calculator/) avec toggle "Spot"

Pour la décision : **éviction rate < 5 %** = workload viable, **> 20 %** = à éviter.

---

## Démo Azure CLI — comparer prix

```bash
# Prix On-Demand
az vm list-skus --location francecentral --size Standard_D4s_v5 -o table

# Prix Spot (via la Retail Prices API)
curl -s "https://prices.azure.com/api/retail/prices?\$filter=serviceName eq 'Virtual Machines' and armSkuName eq 'Standard_D4s_v5' and armRegionName eq 'francecentral' and priceType eq 'Consumption'" | jq '.Items[] | {skuName, productName, unitPrice, type:.meterName}'
```

---

## Bonnes pratiques

| Pratique | Pourquoi |
|---|---|
| **Toujours un pool baseline On-Demand** | Survivre à une éviction massive |
| **Scheduled Events** ([doc](https://learn.microsoft.com/azure/virtual-machines/scheduled-events)) | 30 s pour shutdown gracieux |
| **Checkpoints applicatifs** | Reprendre après éviction |
| **Eviction policy = Deallocate** pour les workloads avec disques persistants | Préserve les data |
| **Eviction policy = Delete** pour les jobs éphémères | Pas de coût stockage résiduel |
| **Max price = -1** | Évite l'éviction "Price" |
| **Tagger les VMs Spot** (`Priority=Spot`) | Filtrer en Cost Management |

---

## Le piège à éviter en entreprise

> "On va mettre tout en Spot pour économiser !"

**Non.** Spot = workloads **stateless** et **tolérants à l'interruption**. Sinon c'est la catastrophe applicative garantie.

Si vous voulez économiser sur des workloads stateful : voir [Quick Win #7 — Réservations](07-reservations-savings-plans.md).

---

## Économies typiques

| Cas d'usage | Économie |
|---|---|
| Runners CI/CD GitHub Actions self-hosted | -85 à -90 % |
| Batch processing nocturne | -70 à -85 % |
| Rendering Blender / Maya | -80 à -90 % |
| AKS node pools (workers stateless) | -60 à -80 % |
| Dev environments éphémères | -70 à -85 % |

Sur un parc de batch processing à 10 k€/mois, c'est **6-9 k€/mois d'économies**.

---

## Liens utiles

- [Spot VMs — Documentation](https://learn.microsoft.com/azure/virtual-machines/spot-vms)
- [Spot VM pricing](https://azure.microsoft.com/pricing/spot/)
- [AKS Spot node pools](https://learn.microsoft.com/azure/aks/spot-node-pool)
- [Scheduled Events (eviction notification)](https://learn.microsoft.com/azure/virtual-machines/scheduled-events)
- [Spot Restore policy](https://learn.microsoft.com/azure/virtual-machine-scale-sets/spot-restore)

---

## Artefacts du repo

- [scripts/bicep/vmss-spot.bicep](../scripts/bicep/vmss-spot.bicep) — VMSS avec mix Spot/On-Demand
- [scripts/az-cli/list-spot-eligible-vms.sh](../scripts/az-cli/list-spot-eligible-vms.sh)
- [kql/inventory/spot-vms.kql](../kql/inventory/spot-vms.kql) — inventaire des VMs déjà en Spot

---

**Précédent** : [02 — Auto-shutdown DEV/TEST](02-auto-shutdown-dev-test.md) · **Suivant** : [04 — Ressources orphelines](04-orphan-resources.md)
