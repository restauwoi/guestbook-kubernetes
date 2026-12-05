# Jawaban Proyek Akhir Guestbook Kubernetes

Salin isi blok teks atau kode ke kolom pertanyaan yang sesuai. Semua bukti di bawah berbentuk teks.

Bukti Kubernetes berasal dari cluster kind sementara yang benar-benar dijalankan di GitHub Actions. Image v1 dan v2 di-push ke GitHub Container Registry. Pertanyaan 2 masih memerlukan keluaran dari IBM Cloud Container Registry.

Workflow: <https://github.com/restauwoi/guestbook-kubernetes/actions/runs/47523648142>

## Pertanyaan 1. Dockerfile

Berkas <https://github.com/restauwoi/guestbook-kubernetes/blob/main/v1/guestbook/Dockerfile>

```dockerfile
FROM golang:1.25-alpine AS builder
WORKDIR /app
COPY v1/guestbook/go.mod v1/guestbook/main.go ./
RUN go mod tidy && CGO_ENABLED=0 go build -trimpath -o /guestbook .

FROM alpine:3.22
WORKDIR /app
ARG VERSION=v1
COPY --from=builder /guestbook /app/guestbook
COPY v1/guestbook/public/style.css v1/guestbook/public/script.js /app/public/
COPY ${VERSION}/guestbook/public/index.html /app/public/index.html
USER 65532:65532
EXPOSE 3000
ENTRYPOINT ["/app/guestbook"]
```

## Pertanyaan 2. crimages

**Belum ada keluaran IBM Cloud Container Registry.** Workspace ini tidak memiliki sesi IBM Cloud dan namespace Skills Network yang terautentikasi. Bukti GitHub Container Registry tersedia di [ghcr-v1.txt](evidence/ghcr-v1.txt) sebagai pembanding.

Di terminal lab yang sudah terautentikasi, jalankan perintah di bawah dari root repo. Ganti nilai `MY_NAMESPACE` dengan namespace lab. Salin hasil asli `ibmcloud cr images`, yang harus memuat `us.icr.io/<namespace>/guestbook` dengan tag `v1`.

```sh
ibmcloud cr login
export MY_NAMESPACE='<namespace Skills Network>'
image="us.icr.io/${MY_NAMESPACE}/guestbook"
docker build -f v1/guestbook/Dockerfile --build-arg VERSION=v1 -t "$image:v1" .
docker push "$image:v1"
ibmcloud cr images | tee crimages.txt
```

## Pertanyaan 3. app — Guestbook v1

Berkas <https://github.com/restauwoi/guestbook-kubernetes/blob/main/evidence/app.html>

```html
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Guestbook - v1</title>
  <link rel="stylesheet" href="style.css">
  <script src="script.js" defer></script>
</head>
<body>
  <main>
    <h1>Guestbook - v1</h1>
    <form id="guestbook-form" method="post">
      <label for="guestbook-entry">Leave a message</label>
      <textarea id="guestbook-entry" name="message" rows="3" maxlength="280" required></textarea>
      <button type="submit">Sign the guestbook</button>
      <p id="form-status" role="status"></p>
    </form>
    <section aria-labelledby="entries-title">
      <h2 id="entries-title">Messages</h2>
      <ul id="guestbook-entries"></ul>
    </section>
  </main>
</body>
</html>
```

## Pertanyaan 4. hpa — HPA sebelum Pod aplikasi tersedia

Berkas <https://github.com/restauwoi/guestbook-kubernetes/blob/main/evidence/hpa.txt>

```text
$ kubectl apply -f v1/guestbook/hpa.yml
horizontalpodautoscaler.autoscaling/guestbook created
$ kubectl get hpa guestbook
NAME        REFERENCE              TARGETS             MINPODS   MAXPODS   REPLICAS   AGE
guestbook   Deployment/guestbook   cpu: <unknown>/5%   1         5         0          0s
```

## Pertanyaan 5. hpa2 — HPA setelah beban HTTP

Berkas <https://github.com/restauwoi/guestbook-kubernetes/blob/main/evidence/hpa2.txt>

```text
$ kubectl get hpa guestbook
NAME        REFERENCE              TARGETS             MINPODS   MAXPODS   REPLICAS   AGE
guestbook   Deployment/guestbook   cpu: <unknown>/5%   1         5         0          4s
$ kubectl run guestbook-load --image=busybox:1.36 --restart=Never -- /bin/sh -c "<continuous HTTP requests to the guestbook service>"
pod/guestbook-load created
pod/guestbook-load condition met
$ kubectl get hpa guestbook
NAME        REFERENCE              TARGETS        MINPODS   MAXPODS   REPLICAS   AGE
guestbook   Deployment/guestbook   cpu: 305%/5%   1         5         4          47s
$ kubectl get deployment guestbook
NAME        READY   UP-TO-DATE   AVAILABLE   AGE
guestbook   4/5     5            4           47s
$ kubectl top pods -l app=guestbook
NAME                         CPU(cores)   MEMORY(bytes)
guestbook-77fd98f4f6-nqmvq   61m          7Mi
$ kubectl get events --field-selector involvedObject.kind=HorizontalPodAutoscaler,reason=SuccessfulRescale
LAST SEEN   TYPE     REASON              OBJECT                              MESSAGE
17s         Normal   SuccessfulRescale   horizontalpodautoscaler/guestbook   New size: 4; reason: cpu resource utilization (percentage of request) above target
2s          Normal   SuccessfulRescale   horizontalpodautoscaler/guestbook   New size: 5; reason: cpu resource utilization (percentage of request) above target
```

## Pertanyaan 6. upguestbook — Docker push v2

Keluaran asli ini berasal dari GitHub Container Registry (GHCR).

Berkas <https://github.com/restauwoi/guestbook-kubernetes/blob/main/evidence/upguestbook.txt>

```text
$ docker push ghcr.io/restauwoi/guestbook-kubernetes/guestbook:v2
The push refers to repository [ghcr.io/restauwoi/guestbook-kubernetes/guestbook]
f8880fab2b75: Waiting
0c58036031ea: Waiting
9e5b498f9cbc: Waiting
2ffff4d1ca20: Waiting
710f3da1112f: Waiting
36a2725b5f1a: Waiting
2ffff4d1ca20: Waiting
710f3da1112f: Waiting
36a2725b5f1a: Waiting
f8880fab2b75: Waiting
0c58036031ea: Waiting
9e5b498f9cbc: Waiting
f8880fab2b75: Waiting
0c58036031ea: Waiting
9e5b498f9cbc: Waiting
2ffff4d1ca20: Waiting
710f3da1112f: Waiting
36a2725b5f1a: Waiting
f8880fab2b75: Waiting
0c58036031ea: Waiting
9e5b498f9cbc: Waiting
2ffff4d1ca20: Waiting
710f3da1112f: Waiting
36a2725b5f1a: Waiting
2ffff4d1ca20: Layer already exists
710f3da1112f: Layer already exists
36a2725b5f1a: Layer already exists
f8880fab2b75: Waiting
0c58036031ea: Waiting
9e5b498f9cbc: Layer already exists
f8880fab2b75: Waiting
0c58036031ea: Waiting
f8880fab2b75: Waiting
0c58036031ea: Waiting
f8880fab2b75: Pushed
0c58036031ea: Pushed
v2: digest: sha256:d78ac26fe5d06fad7f3c784ef4bcd0f3ff96ca8e5a14f587c349e3ec8aed66f3 size: 856
```

## Pertanyaan 7. deployment — kubectl apply -f deployment.yml

Berkas <https://github.com/restauwoi/guestbook-kubernetes/blob/main/evidence/deployment.txt>

```text
$ kubectl apply -f deployment.yml
deployment.apps/guestbook configured
$ kubectl rollout status deployment/guestbook
Waiting for deployment "guestbook" rollout to finish: 0 out of 1 new replicas have been updated...
Waiting for deployment "guestbook" rollout to finish: 0 out of 1 new replicas have been updated...
Waiting for deployment "guestbook" rollout to finish: 1 old replicas are pending termination...
Waiting for deployment "guestbook" rollout to finish: 1 old replicas are pending termination...
deployment "guestbook" successfully rolled out
```

## Pertanyaan 8. up-app — Guestbook v2

Berkas <https://github.com/restauwoi/guestbook-kubernetes/blob/main/evidence/up-app.html>

```html
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Guestbook - v2</title>
  <link rel="stylesheet" href="style.css">
  <script src="script.js" defer></script>
</head>
<body>
  <main>
    <h1>Guestbook - v2</h1>
    <form id="guestbook-form" method="post">
      <label for="guestbook-entry">Leave a message</label>
      <textarea id="guestbook-entry" name="message" rows="3" maxlength="280" required></textarea>
      <button type="submit">Sign the guestbook</button>
      <p id="form-status" role="status"></p>
    </form>
    <section aria-labelledby="entries-title">
      <h2 id="entries-title">Messages</h2>
      <ul id="guestbook-entries"></ul>
    </section>
  </main>
</body>
</html>
```

## Pertanyaan 9. rev — riwayat rollout dan CPU

Berkas <https://github.com/restauwoi/guestbook-kubernetes/blob/main/evidence/rev.txt>

```text
$ kubectl rollout history deployment/guestbook
deployment.apps/guestbook
REVISION  CHANGE-CAUSE
1         Guestbook v1: CPU request 20m, limit 50m
2         Guestbook v2: CPU request 2m, limit 5m

$ kubectl rollout history deployment/guestbook --revision=1
deployment.apps/guestbook with revision #1
Pod Template:
  Labels:	app=guestbook
	pod-template-hash=77fd98f4f6
  Annotations:	kubernetes.io/change-cause: Guestbook v1: CPU request 20m, limit 50m
  Containers:
   guestbook:
    Image:	guestbook:v1
    Port:	3000/TCP (http)
    Host Port:	0/TCP (http)
    Limits:
      cpu:	50m
      memory:	64Mi
    Requests:
      cpu:	20m
      memory:	16Mi
    Readiness:	http-get http://:http/healthz delay=0s timeout=1s period=2s #success=1 #failure=3
    Environment:
      REDIS_ADDR:	redis-master:6379
    Mounts:	<none>
  Volumes:	<none>
  Node-Selectors:	<none>
  Tolerations:	<none>

$ kubectl rollout history deployment/guestbook --revision=2
deployment.apps/guestbook with revision #2
Pod Template:
  Labels:	app=guestbook
	pod-template-hash=59947d597
  Annotations:	kubernetes.io/change-cause: Guestbook v2: CPU request 2m, limit 5m
  Containers:
   guestbook:
    Image:	guestbook:v2
    Port:	3000/TCP (http)
    Host Port:	0/TCP (http)
    Limits:
      cpu:	5m
      memory:	64Mi
    Requests:
      cpu:	2m
      memory:	16Mi
    Readiness:	http-get http://:http/healthz delay=0s timeout=1s period=2s #success=1 #failure=3
    Environment:
      REDIS_ADDR:	redis-master:6379
    Mounts:	<none>
  Volumes:	<none>
  Node-Selectors:	<none>
  Tolerations:	<none>
```

## Pertanyaan 10. rs — ReplicaSet setelah rollback

Berkas <https://github.com/restauwoi/guestbook-kubernetes/blob/main/evidence/rs.txt>

```text
$ kubectl rollout undo deployment/guestbook --to-revision=1
deployment.apps/guestbook rolled back
$ kubectl rollout status deployment/guestbook
Waiting for deployment "guestbook" rollout to finish: 1 old replicas are pending termination...
Waiting for deployment "guestbook" rollout to finish: 1 old replicas are pending termination...
deployment "guestbook" successfully rolled out
$ kubectl get rs
NAME                   DESIRED   CURRENT   READY   AGE
guestbook-59947d597    0         0         0       10s
guestbook-77fd98f4f6   1         1         1       87s
$ kubectl get rs -l app=guestbook -o wide
NAME                   DESIRED   CURRENT   READY   AGE   CONTAINERS   IMAGES         SELECTOR
guestbook-59947d597    0         0         0       10s   guestbook    guestbook:v2   app=guestbook,pod-template-hash=59947d597
guestbook-77fd98f4f6   1         1         1       87s   guestbook    guestbook:v1   app=guestbook,pod-template-hash=77fd98f4f6
```
