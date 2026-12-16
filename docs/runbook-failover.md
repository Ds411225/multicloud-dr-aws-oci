# Runbook: failover da AWS para a OCI

**Gatilho:** alarme `loja-primary-unhealthy` (health check do Route 53 falhando por 2 minutos) ou decisão do incident commander.
**Metas:** RTO 15 min, RPO 15 min (intervalo do schedule do Velero).

## 1. Confirmar o incidente (até 3 min)
1. Confira o status do health check primário no Route 53 e o AWS Health Dashboard da região.
2. Confirme que não é um falso positivo: teste o endpoint da AWS de mais de uma origem.
3. Abra o canal de incidente e nomeie o incident commander.

## 2. Preparar a OCI (pilot light → produção)
```bash
# escalar o node pool do OKE (estava com 1 nó em standby)
oci ce node-pool update --node-pool-id "$OKE_NODE_POOL_ID" --size 3 --force
kubectl --context oke get nodes -w
```

## 3. Restaurar a aplicação
```bash
# o backup replicado na OCI aparece no catálogo do Velero do OKE
velero --kubecontext oke backup get | grep shop-every-15m | head -3
velero --kubecontext oke restore create failover-$(date +%Y%m%d%H%M) \
  --from-schedule shop-every-15m --wait
kubectl --context oke -n shop rollout status deploy/orders
```

## 4. Tráfego
O failover do Route 53 é automático quando o health check da OCI passa. Valide:
```bash
dig +short loja.exemplo.com.br        # deve resolver para o LB da OCI
curl -sf https://loja.exemplo.com.br/healthz
```

## 5. Depois do incidente
- Registre o RTO e o RPO reais e compare com a meta.
- Failback para a AWS só em janela planejada, invertendo o fluxo de backup (OCI → AWS).
- Post-mortem sem culpados em até 5 dias úteis.

> Este runbook é ensaiado a cada commit no CI (`scripts/dr_drill.sh`), com dois clusters kind no papel da AWS e da OCI.
