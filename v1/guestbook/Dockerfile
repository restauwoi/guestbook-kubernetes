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
