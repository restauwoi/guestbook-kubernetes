/*
Copyright 2014 The Kubernetes Authors.

Licensed under the Apache License, Version 2.0.
A copy of the license is in the repository root.
*/

package main

import (
	"context"
	"encoding/json"
	"io"
	"log"
	"net/http"
	"os"
	"strings"
	"sync"
	"time"
	"unicode/utf8"

	"github.com/redis/go-redis/v9"
)

const (
	listKey    = "guestbook:entries"
	maxEntries = 100
	maxMessage = 280
)

type entries struct {
	redis *redis.Client
	mutex sync.Mutex
	local []string
}

func (store *entries) list(ctx context.Context) ([]string, error) {
	if store.redis != nil {
		return store.redis.LRange(ctx, listKey, 0, maxEntries-1).Result()
	}
	store.mutex.Lock()
	defer store.mutex.Unlock()
	return append([]string{}, store.local...), nil
}

func (store *entries) add(ctx context.Context, message string) error {
	if store.redis != nil {
		_, err := store.redis.TxPipelined(ctx, func(pipe redis.Pipeliner) error {
			pipe.LPush(ctx, listKey, message)
			pipe.LTrim(ctx, listKey, 0, maxEntries-1)
			return nil
		})
		return err
	}
	store.mutex.Lock()
	defer store.mutex.Unlock()
	store.local = append([]string{message}, store.local...)
	if len(store.local) > maxEntries {
		store.local = store.local[:maxEntries]
	}
	return nil
}

func reply(w http.ResponseWriter, status int, body any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.Header().Set("Cache-Control", "no-store")
	w.WriteHeader(status)
	if err := json.NewEncoder(w).Encode(body); err != nil {
		log.Printf("write response: %v", err)
	}
}

func main() {
	store := &entries{}
	if address := os.Getenv("REDIS_ADDR"); address != "" {
		store.redis = redis.NewClient(&redis.Options{
			Addr: address, DialTimeout: time.Second, ReadTimeout: time.Second, WriteTimeout: time.Second,
			PoolSize: 10, MaxRetries: -1,
		})
		defer store.redis.Close()
	}

	mux := http.NewServeMux()
	mux.Handle("GET /", http.FileServer(http.Dir("public")))
	mux.HandleFunc("GET /healthz", func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusNoContent)
	})
	mux.HandleFunc("GET /entries", func(w http.ResponseWriter, r *http.Request) {
		items, err := store.list(r.Context())
		if err != nil {
			reply(w, http.StatusServiceUnavailable, map[string]string{"error": "Guestbook storage is unavailable."})
			return
		}
		reply(w, http.StatusOK, items)
	})
	mux.HandleFunc("POST /entries", func(w http.ResponseWriter, r *http.Request) {
		var body struct {
			Message string `json:"message"`
		}
		decoder := json.NewDecoder(http.MaxBytesReader(w, r.Body, 4096))
		if err := decoder.Decode(&body); err != nil || decoder.Decode(new(any)) != io.EOF {
			reply(w, http.StatusBadRequest, map[string]string{"error": "Send a valid message."})
			return
		}
		message := strings.TrimSpace(body.Message)
		if message == "" || utf8.RuneCountInString(message) > maxMessage {
			reply(w, http.StatusBadRequest, map[string]string{"error": "Enter a message up to 280 characters."})
			return
		}
		if err := store.add(r.Context(), message); err != nil {
			reply(w, http.StatusServiceUnavailable, map[string]string{"error": "Guestbook storage is unavailable."})
			return
		}
		reply(w, http.StatusCreated, map[string]string{"message": message})
	})

	server := &http.Server{
		Addr: ":3000", Handler: mux, ReadHeaderTimeout: 5 * time.Second,
		ReadTimeout: 10 * time.Second, WriteTimeout: 10 * time.Second, IdleTimeout: 45 * time.Second,
	}
	log.Print("Guestbook listening on :3000")
	log.Fatal(server.ListenAndServe())
}
