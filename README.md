# Multi-cloud DR: AWS + OCI

> 🚧 Em construção: Terraform das duas nuvens pronto; CI e drill de DR automatizado chegando nos próximos commits.

Plataforma de **disaster recovery ativo-passivo entre AWS (primária) e Oracle Cloud (secundária)**:

- **AWS:** VPC, EKS privado, S3 de backup imutável (Object Lock + KMS), Route 53 com failover por health check
- **OCI:** VCN, OKE em *pilot light*, Object Storage com retenção imutável
- **Interconexão:** VPN IPsec site-to-site (VGW na AWS ↔ DRG na OCI)
- **Backups:** Velero no EKS a cada 15 min (RPO), replicados para a OCI com rclone
- **Failover:** Route 53 muda o DNS para a OCI quando o health check da AWS falha

## Estrutura

```
modules/      aws-network, aws-eks, aws-backup-storage, aws-dns-failover, aws-vpn,
              oci-network, oci-oke, oci-backup-storage
live/prod/    composição das duas nuvens
k8s/          app de exemplo com estado, schedules do Velero, replicação AWS → OCI
```
