#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")/.." && pwd)
cd "$root"
mkdir -p evidence

kubectl create namespace guestbook-lab
kubectl config set-context --current --namespace=guestbook-lab
kubectl apply -f v1/guestbook/services.yml
kubectl rollout status statefulset/redis-master --timeout=120s

# Start with an HPA that has not yet observed any application replicas.
{
  echo '$ kubectl apply -f v1/guestbook/hpa.yml'
  kubectl apply -f v1/guestbook/hpa.yml
  echo '$ kubectl get hpa guestbook'
  kubectl get hpa guestbook
} | tee evidence/hpa.txt
awk '$1 == "guestbook" && $(NF-1) == 0 { found = 1 } END { exit !found }' evidence/hpa.txt

kubectl apply -f v1/guestbook/deployment.yml
kubectl rollout status deployment/guestbook --timeout=120s

verify_guestbook() (
  local version=$1 label
  label="Guestbook - $version"
  kubectl port-forward deployment/guestbook 13000:3000 > "/tmp/guestbook-$version-port-forward.log" 2>&1 &
  local forwarding=$!
  trap 'kill "$forwarding" 2>/dev/null || true; wait "$forwarding" 2>/dev/null || true' EXIT
  local base=http://127.0.0.1:13000 page
  page=$(curl -fsS --max-time 12 --retry 10 --retry-connrefused --retry-delay 1 "$base/")
  grep -F "<title>$label</title>" <<< "$page"
  grep -F "<h1>$label</h1>" <<< "$page"
  if [[ "${2:-}" == write ]]; then
    curl -fsS -H 'Content-Type: application/json'       -d '{"message":"Guestbook CI test across revisions"}' "$base/entries"
  fi
  curl -fsS "$base/entries" | grep -F 'Guestbook CI test across revisions'
)

verify_guestbook v1 write

{
  echo '$ kubectl get hpa guestbook'
  kubectl get hpa guestbook
  echo '$ kubectl run guestbook-load --image=busybox:1.36 --restart=Never -- /bin/sh -c "<continuous HTTP requests to the guestbook service>"'
  kubectl run guestbook-load --image=busybox:1.36 --restart=Never -- /bin/sh -c     'for i in 1 2 3 4; do (while :; do wget -q -O /dev/null http://guestbook:3000/; done) & done; wait'
  kubectl wait --for=condition=Ready pod/guestbook-load --timeout=90s
  ready=0
  for ((attempt=1; attempt<=42; attempt++)); do
    ready=$(kubectl get deployment guestbook -o jsonpath='{.status.readyReplicas}')
    current=$(kubectl get hpa guestbook -o jsonpath='{.status.currentReplicas}')
    if [[ "${ready:-0}" -ge 2 && "${current:-0}" -ge 2 ]]; then
      break
    fi
    sleep 5
  done
  echo '$ kubectl get hpa guestbook'
  kubectl get hpa guestbook
  echo '$ kubectl get deployment guestbook'
  kubectl get deployment guestbook
  echo '$ kubectl top pods -l app=guestbook'
  kubectl top pods -l app=guestbook
  echo '$ kubectl get events --field-selector involvedObject.kind=HorizontalPodAutoscaler,reason=SuccessfulRescale'
  kubectl get events --field-selector involvedObject.kind=HorizontalPodAutoscaler,reason=SuccessfulRescale
  test "${ready:-0}" -ge 2
  test "${current:-0}" -ge 2
} | tee evidence/hpa2.txt

kubectl delete pod guestbook-load --wait=true
kubectl delete hpa guestbook
{
  cd "$root/v2/guestbook"
  echo '$ kubectl apply -f deployment.yml'
  kubectl apply -f deployment.yml
  echo '$ kubectl rollout status deployment/guestbook'
  kubectl rollout status deployment/guestbook --timeout=120s
} | tee evidence/deployment.txt

verify_guestbook v2

{
  echo '$ kubectl rollout history deployment/guestbook'
  kubectl rollout history deployment/guestbook
  for revision in 1 2; do
    echo "\$ kubectl rollout history deployment/guestbook --revision=$revision"
    kubectl rollout history deployment/guestbook --revision="$revision"
  done
} | tee evidence/rev.txt

{
  echo '$ kubectl rollout undo deployment/guestbook --to-revision=1'
  kubectl rollout undo deployment/guestbook --to-revision=1
  echo '$ kubectl rollout status deployment/guestbook'
  kubectl rollout status deployment/guestbook --timeout=120s
  echo '$ kubectl get rs'
  kubectl get rs
  echo '$ kubectl get rs -l app=guestbook -o wide'
  kubectl get rs -l app=guestbook -o wide
} | tee evidence/rs.txt
test "$(kubectl get rs -l app=guestbook --no-headers | wc -l)" -eq 2
test "$(kubectl get deployment guestbook -o jsonpath='{.spec.template.spec.containers[0].image}')" = guestbook:v1
verify_guestbook v1
