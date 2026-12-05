# Guestbook Kubernetes

Final project for IBM's containers, Kubernetes, and OpenShift course. The Go app accepts messages on port 3000. The deployment shares messages through Redis, so a new Guestbook Pod can read messages written before a rollout.

The GitHub Actions workflow uses a disposable kind cluster with Metrics Server, publishes `v1` and `v2` images to GitHub Container Registry, and saves authentic terminal output under the artifact `guestbook-terminal-evidence`.

## Build both versions

Run from the repository root.

```sh
docker build -f v1/guestbook/Dockerfile --build-arg VERSION=v1 -t guestbook:v1 .
docker build -f v1/guestbook/Dockerfile --build-arg VERSION=v2 -t guestbook:v2 .
docker run --rm -p 3000:3000 guestbook:v1
```

Standalone containers use process memory. The Kubernetes workload connects to the lab Redis instance. Redis storage in the example cluster is temporary.

## Push to the Skills Network registry

Run from an authenticated Skills Network lab with the `container-registry` plugin, a Docker daemon, and a writable IBM namespace.

```sh
ibmcloud target
ibmcloud cr namespaces
ibmcloud cr login
export MY_NAMESPACE='<your sn-labs namespace>'
image="us.icr.io/${MY_NAMESPACE}/guestbook"
docker tag guestbook:v1 "$image:v1"
docker push "$image:v1"
ibmcloud cr images | tee crimages.txt
docker tag guestbook:v2 "$image:v2"
docker push "$image:v2" | tee upguestbook.txt
```

Use the IBM-qualified image names in the manifests when running in Skills Network. The workflow instead loads locally built images into kind. The v2 manifest changes the CPU request from 20m to 2m and the limit from 50m to 5m to match the lab rollout exercise.

Jawaban pengumpulan <https://github.com/restauwoi/guestbook-kubernetes/blob/main/JAWABAN.md>

Workflow berhasil <https://github.com/restauwoi/guestbook-kubernetes/actions/runs/47523648142>
