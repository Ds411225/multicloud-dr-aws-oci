# Multi-cloud DR: AWS + OCI

[![multicloud-ci](https://github.com/Ds411225/multicloud-dr-aws-oci/actions/workflows/ci.yml/badge.svg)](https://github.com/Ds411225/multicloud-dr-aws-oci/actions/workflows/ci.yml)

Plataforma de **disaster recovery ativo-passivo entre AWS (primária) e Oracle Cloud (secundária)**,
com Terraform para as duas nuvens e um **drill de DR que roda a cada commit**: o cluster da "AWS" é apagado
inteiro e a aplicação volta na "OCI" com os dados, medindo RTO e RPO de verdade.

![Arquitetura](docs/architecture.png)

## Resultado do último drill (CI)

| Métrica | Resultado | Meta |
|---|---|---|
| RTO (cluster apagado ➜ app no ar na OCI) | **21 s** | < 600 s |
| RPO (perda máxima de dados) | **4 s** | < 900 s |
| Pedidos da AWS restaurados na OCI | **13 de 13** | ≥ 5 |

## Arquitetura

| Camada | AWS (primária) | OCI (secundária, *pilot light*) |
|---|---|---|
| Rede | VPC 10.10.0.0/16, 3 AZs, NAT, flow logs criptografados | VCN 10.20.0.0/16, NAT, Service Gateway, DRG |
| Kubernetes | EKS privado, secrets no KMS, logs de auditoria | OKE (Enhanced) privado, 1 nó em standby |
| Backup | S3 com Object Lock (imutável), KMS, só TLS | Object Storage com retenção imutável e Vault |
| Identidade | Velero via EKS Pod Identity (sem access key) | Customer Secret Key só para a API S3 |
| Interconexão | VPN Gateway (IPsec IKEv2, AES-256) | DRG + IPSec Connection |
| Tráfego | Route 53 failover (PRIMARY) + health check + alarme | Route 53 failover (SECONDARY) |

**Fluxo:** Velero faz backup do namespace `shop` a cada 15 min no S3 ➜ rclone replica para o Object Storage da OCI ➜
se o health check da AWS falhar, o Route 53 manda o tráfego para a OCI e o runbook restaura a aplicação no OKE.

## O que o CI prova a cada commit

1. **Terraform** `fmt` + `validate` da composição completa das duas nuvens (`live/prod`)
2. **TFLint** com o ruleset da AWS
3. **Trivy config** (bloqueia CRITICAL) e **Checkov** (Terraform + Kubernetes)
4. **kubeconform** nos manifests, incluindo os CRDs do Velero
5. **Drill de DR em dois clusters kind** (`scripts/dr_drill.sh`):
   loja grava pedidos na "AWS" ➜ backup com Velero ➜ **`kind delete cluster --name aws`** ➜ restore na "OCI" ➜
   confere os pedidos restaurados, a aplicação voltando a gravar e calcula RTO/RPO. Fora da meta, o build falha.

> No kind os PVCs viram `hostPath`, que o file-system backup do Velero não suporta; por isso o drill usa `emptyDir`.
> No EKS/OKE o mesmo fluxo usa snapshots CSI (EBS / OCI Block Volume) com o data mover do Velero.

## Estrutura

```
modules/
  aws-network         VPC, subnets, NAT, flow logs
  aws-eks             EKS privado, node group, Pod Identity do Velero
  aws-backup-storage  S3 imutável (Object Lock), KMS, política só-TLS
  aws-dns-failover    Route 53 health checks, registros PRIMARY/SECONDARY, alarme
  aws-vpn             VGW, Customer Gateway e VPN IPsec para a OCI
  oci-network         VCN, NAT, Service Gateway, DRG, IPSec para a AWS
  oci-oke             OKE Enhanced privado, node pool pilot light
  oci-backup-storage  Object Storage imutável com Vault
live/prod/            composição das duas nuvens
k8s/                  app com estado, schedules do Velero, replicação AWS ➜ OCI
scripts/dr_drill.sh   drill de DR automatizado
docs/                 runbook de failover
```

## Como aplicar

```bash
cd live/prod
terraform init -backend-config="bucket=MEU-STATE" -backend-config="key=multicloud/prod.tfstate" \
  -backend-config="region=sa-east-1" -backend-config="use_lockfile=true"
terraform apply                                     # 1ª fase: VPN com IP provisório da AWS
terraform apply -var "aws_vpn_tunnel_ip=$(terraform output -raw aws_vpn_tunnel_ip)"   # 2ª fase: fecha a VPN
```

A VPN entre AWS e OCI tem dependência circular de IPs públicos (cada lado precisa do IP do outro),
por isso o apply é feito em duas fases. As credenciais das duas nuvens vêm do ambiente (OIDC no pipeline), nunca do código.

## Runbook

O passo a passo do failover está em [docs/runbook-failover.md](docs/runbook-failover.md), e é ensaiado pelo drill do CI.

---

Feito por **Dionatan SMello**, DevOps / SRE ([LinkedIn](https://www.linkedin.com/in/dionatan-smello-217575383/)).
