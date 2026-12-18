package main

import (
	"crypto/md5"
	"encoding/hex"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

// The manifest's addon files: a stale file is downloaded, a current one is not, a path outside Interface/AddOns panics.
func TestAddonFiles(t *testing.T) {
	body := []byte("## Interface: 70300\n")
	sum := md5.Sum(body)
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/launcher/files/Interface/AddOns/Shop/Shop.toc" {
			http.NotFound(w, r)
			return
		}
		w.Write(body)
	}))
	defer srv.Close()
	server = srv.URL

	root := t.TempDir()
	man := Manifest{Files: []File{{Path: "Interface/AddOns/Shop/Shop.toc", MD5: hex.EncodeToString(sum[:]), Size: int64(len(body))}}}
	stale := staleFiles(root, man)
	if len(stale) != 1 {
		t.Fatalf("want 1 stale file, got %d", len(stale))
	}
	downloadFiles(root, stale, &tracker{})
	got, err := os.ReadFile(filepath.Join(root, "Interface", "AddOns", "Shop", "Shop.toc"))
	if err != nil || string(got) != string(body) {
		t.Fatalf("file not written: %v", err)
	}
	if len(staleFiles(root, man)) != 0 {
		t.Fatal("a current file is stale")
	}

	for _, bad := range []string{"../evil.exe", "Interface/AddOns/../../Wow.exe", "/etc/passwd", "WTF/Config.wtf", "Interface/AddOnsX/a.lua"} {
		if addonPath(root, bad) != "" {
			t.Errorf("path %q accepted", bad)
		}
	}
}

// Config.wtf: portal always ours, a language only when none is chosen (new install, or "" after a cancelled choice).
func TestSetPortal(t *testing.T) {
	portal = "chronicles-wow.com"
	for _, c := range []struct{ in, want string }{
		{"", "SET portal \"chronicles-wow.com\"\r\nSET textLocale \"enUS\"\r\nSET audioLocale \"enUS\"\r\n"},
		{"SET portal \"\"\r\nSET textLocale \"\"\r\nSET audioLocale \"\"\r\n",
			"SET portal \"chronicles-wow.com\"\r\nSET textLocale \"enUS\"\r\nSET audioLocale \"enUS\"\r\n"},
		{"SET gxWindow \"1\"\r\nSET portal \"184.174.37.33\"\r\nSET textLocale \"ruRU\"\r\nSET audioLocale \"ruRU\"\r\n",
			"SET gxWindow \"1\"\r\nSET portal \"chronicles-wow.com\"\r\nSET textLocale \"ruRU\"\r\nSET audioLocale \"ruRU\"\r\n"},
	} {
		root := t.TempDir()
		os.MkdirAll(filepath.Join(root, "WTF"), 0755)
		if c.in != "" {
			os.WriteFile(filepath.Join(root, "WTF", "Config.wtf"), []byte(c.in), 0644)
		}
		setPortal(root)
		if got, _ := os.ReadFile(filepath.Join(root, "WTF", "Config.wtf")); string(got) != c.want {
			t.Errorf("in %q:\n got %q\nwant %q", c.in, got, c.want)
		}
	}
}

// No patch server (server ""): no manifest is fetched, the client is used as it is, only the portal is set; without
// the game exe it stops with a message.
func TestNoServer(t *testing.T) {
	server, portal = "", "chronicles-wow.com"
	man, newer := checkLauncher(false)
	if newer {
		t.Fatal("a launcher update without a server")
	}
	root := t.TempDir()
	os.WriteFile(filepath.Join(root, ".build.info"), []byte("Active!DEC:1|Build Key!HEX:16|Version!STRING:0\n1|0123|"+baseVersion), 0644)
	func() {
		defer func() {
			if recover() == nil {
				t.Error("no panic without " + gameExe)
			}
		}()
		prepare(root, man, false)
	}()
	os.WriteFile(filepath.Join(root, gameExe), []byte("exe"), 0644)
	prepare(root, man, false)
	if got, _ := os.ReadFile(filepath.Join(root, "WTF", "Config.wtf")); string(got) != "SET portal \"chronicles-wow.com\"\r\nSET textLocale \"enUS\"\r\nSET audioLocale \"enUS\"\r\n" {
		t.Errorf("Config.wtf: %q", got)
	}
}

// An update made on top of one build must not be applied to a client on another (its root and encoding would replace
// the client's own): prepare refuses before touching anything.
func TestBaseBuild(t *testing.T) {
	old := server
	server = "http://127.0.0.1:1" // never reached: the guard comes first
	defer func() { server = old }()
	root := t.TempDir()
	os.WriteFile(filepath.Join(root, ".build.info"), []byte("Active!DEC:1|Build Key!HEX:16|Version!STRING:0\n1|0123|"+baseVersion), 0644)
	man := Manifest{Build: "4567", Base: []string{"89ab"}}
	defer func() {
		if r := recover(); r == nil || !strings.Contains(fmt.Sprint(r), "not made for") {
			t.Errorf("want the base build refusal, got %v", r)
		}
	}()
	prepare(root, man, true)
}
