#!/usr/bin/env bash
# Drill de disaster recovery: AWS (cluster "aws") cai inteira e a aplicação volta na OCI (cluster "oci").
# Os dois clusters são kind; o bucket de backup é um MinIO compartilhado (MinIO no papel do S3 replicado para a OCI).
# Mede RTO e RPO reais e falha se ficarem fora da meta.
set -euo pipefail

VELERO_VERSION="${VELERO_VERSION:-v1.15.2}"
AWS_PLUGIN="${AWS_PLUGIN:-velero/velero-plugin-for-aws:v1.11.1}"
RTO_TARGET_S="${RTO_TARGET_S:-600}"
RPO_TARGET_S="${RPO_TARGET_S:-900}"
SUMMARY="${GITHUB_STEP_SUMMARY:-/dev/null}"

log() { echo "$(date -u +%H:%M:%S) == $*"; }

log "Instalando Velero CLI ${VELERO_VERSION}"
curl -sSL "https://github.com/vmware-tanzu/velero/releases/download/${VELERO_VERSION}/velero-${VELERO_VERSION}-linux-amd64.tar.gz" \
  | tar xz -C /tmp
VELERO="/tmp/velero-${VELERO_VERSION}-linux-amd64/velero"

log "Criando os clusters: aws (primário) e oci (secundário)"
kind create cluster --name aws --wait 120s
kind create cluster --name oci --wait 120s

log "Subindo o MinIO (storage S3-compatível visto pelas duas nuvens)"
MINIO_IMAGE=""
for img in quay.io/minio/minio:RELEASE.2025-04-22T22-12-26Z quay.io/minio/minio:RELEASE.2024-12-18T13-15-44Z cgr.dev/chainguard/minio:latest; do
  if docker pull -q "$img" >/dev/null 2>&1; then MINIO_IMAGE="$img"; break; fi
done
[ -n "$MINIO_IMAGE" ] || { echo "nenhuma imagem do MinIO disponível"; exit 1; }
log "Imagem: ${MINIO_IMAGE}"
docker run -d --name minio --network kind -p 9000:9000 \
  -e MINIO_ROOT_USER=velero -e MINIO_ROOT_PASSWORD=velero-drill-secret \
  "$MINIO_IMAGE" server /data --address :9000 >/dev/null
aws configure set default.s3.addressing_style path
export AWS_ACCESS_KEY_ID=velero AWS_SECRET_ACCESS_KEY=velero-drill-secret AWS_DEFAULT_REGION=us-east-1
for i in $(seq 1 60); do
  curl -sf -o /dev/null http://localhost:9000/minio/health/ready && break
  sleep 2
done
for i in $(seq 1 15); do
  aws --endpoint-url http://localhost:9000 s3 mb s3://velero 2>/tmp/mb.err && break
  sleep 2
done
if ! aws --endpoint-url http://localhost:9000 s3 ls; then
  cat /tmp/mb.err; docker logs --tail 80 minio; exit 1
fi
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY
printf '[default]\naws_access_key_id=velero\naws_secret_access_key=velero-drill-secret\n' > /tmp/velero-creds

for c in aws oci; do
  log "Instalando Velero no cluster ${c}"
  "$VELERO" install --kubecontext "kind-${c}" --provider aws --plugins "$AWS_PLUGIN" \
    --bucket velero --secret-file /tmp/velero-creds --use-volume-snapshots=false \
    --use-node-agent --default-volumes-to-fs-backup \
    --backup-location-config region=minio,s3ForcePathStyle=true,s3Url=http://minio:9000 --wait
done

log "Deploy da loja na AWS"
kubectl --context kind-aws apply -f k8s/app/shop.yaml
kubectl --context kind-aws -n shop create configmap cloud-identity --from-literal=name=aws
# No kind o PVC vira hostPath, que o file-system backup do Velero não suporta.
# No drill o volume vira emptyDir (suportado); no EKS/OKE o PVC usa snapshot CSI + data mover.
kubectl --context kind-aws -n shop patch deploy orders --type json \
  -p '[{"op":"replace","path":"/spec/template/spec/volumes/0","value":{"name":"data","emptyDir":{}}}]'
kubectl --context kind-aws -n shop delete pvc orders-data --wait=false
kubectl --context kind-aws -n shop rollout status deploy/orders --timeout=180s
sleep 20
AWS_ORDERS=$(kubectl --context kind-aws -n shop exec deploy/orders -c web -- wc -l /data/orders.log | awk '{print $1}')
log "Pedidos gravados na AWS antes do backup: ${AWS_ORDERS}"

log "Backup (Velero, file-system backup do volume)"
"$VELERO" --kubecontext kind-aws backup create drill --include-namespaces shop \
  --exclude-resources configmaps --default-volumes-to-fs-backup --wait
"$VELERO" --kubecontext kind-aws backup describe drill | grep -E "Phase|Items backed up" || true

log "DESASTRE: apagando o cluster da AWS inteiro"
T_DISASTER=$(date +%s)
kind delete cluster --name aws

log "Failover: preparando a OCI e esperando o backup aparecer no catálogo"
kubectl --context kind-oci create namespace shop
kubectl --context kind-oci -n shop create configmap cloud-identity --from-literal=name=oci
for i in $(seq 1 60); do
  "$VELERO" --kubecontext kind-oci backup get drill 2>/dev/null | grep -q Completed && break
  sleep 3
done

log "Restore na OCI"
"$VELERO" --kubecontext kind-oci restore create failover --from-backup drill --wait
kubectl --context kind-oci -n shop rollout status deploy/orders --timeout=300s
kubectl --context kind-oci -n shop wait pod -l app=orders --for=condition=Ready --timeout=120s
T_RECOVERED=$(date +%s)
sleep 6

LOG=$(kubectl --context kind-oci -n shop exec deploy/orders -c web -- cat /data/orders.log)
RESTORED_AWS=$(grep -c "origem=aws" <<<"$LOG" || true)
NEW_OCI=$(grep -c "origem=oci" <<<"$LOG" || true)
LAST_AWS_TS=$( (grep "origem=aws" <<<"$LOG" || true) | tail -1 | awk '{print $1}')
LAST_AWS_TS=${LAST_AWS_TS:-0}
RTO=$((T_RECOVERED - T_DISASTER))
RPO=$((T_DISASTER - LAST_AWS_TS))

kubectl --context kind-oci -n shop run probe --image=busybox:1.36 --restart=Never --rm -i --quiet -- \
  wget -qO- http://orders.shop/orders.log | tail -3

cat <<MD | tee -a "$SUMMARY"
## Drill de DR: AWS ➜ OCI

| Métrica | Resultado | Meta |
|---|---|---|
| RTO (cluster apagado ➜ app no ar na OCI) | **${RTO}s** | < ${RTO_TARGET_S}s |
| RPO (último pedido salvo antes da queda) | **${RPO}s** | < ${RPO_TARGET_S}s |
| Pedidos da AWS restaurados na OCI | **${RESTORED_AWS}** | ≥ 5 |
| Novos pedidos já gravados na OCI | **${NEW_OCI}** | ≥ 1 |
MD

FAIL=0
[ "$RTO" -lt "$RTO_TARGET_S" ] || { echo "❌ RTO acima da meta"; FAIL=1; }
[ "$RPO" -lt "$RPO_TARGET_S" ] || { echo "❌ RPO acima da meta"; FAIL=1; }
[ "$RESTORED_AWS" -ge 5 ] || { echo "❌ dados da AWS não foram restaurados"; FAIL=1; }
[ "$NEW_OCI" -ge 1 ] || { echo "❌ a aplicação não voltou a gravar na OCI"; FAIL=1; }
[ "$FAIL" -eq 0 ] && echo "✅ DRILL APROVADO: a AWS caiu e a loja voltou na OCI com os dados." 
exit "$FAIL"
