#
# patch.py
#
# Created on 2026-12-23.
# Copyright © 2026 Cloudmanic Labs, LLC. All rights reserved.
#
# Applies the local-only patches to the copy of the backend in src/.
import pathlib, sys

SRC = pathlib.Path(__file__).resolve().parent / "src"


# Replace exactly one occurrence, failing loudly if the source has drifted.
def sub(rel, old, new):
    p = SRC / rel
    text = p.read_text()
    if text.count(old) != 1:
        sys.exit(f"patch failed: {rel}: {old[:60]!r} matched {text.count(old)} times")
    p.write_text(text.replace(old, new))


# Cron jobs call Stripe, Slack and Sendy.
sub("main.go", "go cron.Start(db)", "_ = cron.Start // LOCAL: cron disabled")
# Loopback only.
sub("controllers/base.go", 'Addr:         ":" + os.Getenv("HTTP_PORT"),', 'Addr:         "127.0.0.1:" + os.Getenv("HTTP_PORT"), // LOCAL')
# Serve stored files over the API server, honouring the signed-URL expiry.
sub("controllers/base.go", "	// Register Routes\n", '''	// LOCAL: serve the on-disk object store and reject expired URLs like CloudFront does.
	router.GET("/local-files/*filepath", func(c *gin.Context) {
		expires, _ := strconv.ParseInt(c.Query("Expires"), 10, 64)
		if time.Now().Unix() > expires {
			c.String(http.StatusForbidden, "URL expired")
			return
		}
		c.File(filepath.Join(os.Getenv("STORE_DIR"), filepath.Clean("/"+c.Param("filepath"))))
	})

	// Register Routes
''')
sub("controllers/base.go", '\t"os"\n', '\t"os"\n\t"path/filepath"\n\t"strconv"\n') if '"strconv"' not in (SRC / "controllers/base.go").read_text() else sub("controllers/base.go", '\t"os"\n', '\t"os"\n\t"path/filepath"\n')
# Serve the web app from WEB_DIR, where setup-web.sh builds it.
sub("controllers/routes.go", 'r.Use(static.Serve("/", static.LocalFile("/app/frontend", true)))', 'r.Use(static.Serve("/", static.LocalFile(os.Getenv("WEB_DIR"), true))) // LOCAL')
sub("controllers/routes.go", 'r.NoRoute(func(c *gin.Context) { c.File("/app/frontend/index.html") })', 'r.NoRoute(func(c *gin.Context) { c.File(os.Getenv("WEB_DIR") + "/index.html") }) // LOCAL')
sub("controllers/routes.go", 'import (\n', 'import (\n\t"os"\n\n')
# Turnstile: accept one fixed token and nothing else.
sub("controllers/turnstile.go", "hostnames ...string) bool {\n", 'hostnames ...string) bool {\n\t// LOCAL: no Cloudflare call; only the fixed test token passes.\n\tif true {\n\t\treturn token == "local-test-token"\n\t}\n\n')
# Mail, Slack and Sendy are no-ops.
sub("library/email/send.go", '	// Skip email sending during tests\n', '	// LOCAL: mail is never sent.\n	if true {\n		services.InfoMsg("LOCAL mail suppressed: " + subject)\n		return nil\n	}\n\n	// Skip email sending during tests\n')
sub("library/slack/slack.go", "func Notify(channel string, msg string) (string, error) {\n", 'func Notify(channel string, msg string) (string, error) {\n\t// LOCAL: Slack disabled.\n\tif true {\n\t\treturn "", nil\n\t}\n')
sub("library/sendy/sendy.go", "func IsUnSubscribed(listId string, email string) (bool, error) {\n", "func IsUnSubscribed(listId string, email string) (bool, error) {\n\tif true { // LOCAL\n\t\treturn false, nil\n\t}\n")
sub("library/sendy/sendy.go", "func Subscribe(listId string, email string, first string, last string, ip string, paid string) {\n", "func Subscribe(listId string, email string, first string, last string, ip string, paid string) {\n\tif true { // LOCAL\n\t\treturn\n\t}\n")
sub("library/sendy/sendy.go", "func Unsubscribe(listId string, email string) {\n", "func Unsubscribe(listId string, email string) {\n\tif true { // LOCAL\n\t\treturn\n\t}\n")
# No Gravatar lookup: it is outbound and exits the process on a network error.
sub("models/contact.go", "	if len(email) > 0 {\n		g, err := gravatar.New()", "	if false && len(email) > 0 { // LOCAL\n		g, err := gravatar.New()")
# Signed URLs expire after 5 minutes, as in production.
sub("models/file.go", 'return rawURL + "?Expires="\n', 'return fmt.Sprintf("%s?Expires=%d", rawURL, time.Now().Add(5*time.Minute).Unix()) // LOCAL\n')
# PDF thumbnails with macOS sips instead of the imaginary service.
sub("models/file.go", 'if fileType == "application/pdf" && (len(os.Getenv("AWS_CLOUDFRONT_PRIVATE_SIGN_KEY")) > 0) {', 'if fileType == "application/pdf" { // LOCAL')
sub("models/file.go", '	// Set a signed url of the orginal\n', '''	// LOCAL: render the first page with sips and skip the imaginary service.
	if true {
		os.MkdirAll(cacheDir, 0755)
		out := cacheDir + "/" + tbn
		err := exec.Command("/usr/bin/sips", "-s", "format", "jpeg", "-Z", "600", os.Getenv("STORE_DIR")+"/"+file.Path, "--out", out).Run()
		return out, err
	}

	// Set a signed url of the orginal
''')
sub("models/file.go", '\t"os"\n', '\t"os"\n\t"os/exec"\n')
# Object store on local disk.
(SRC / "library/store/object/base.go").write_text('''//
// Date: 2026-12-22
// Copyright: 2026 Cloudmanic Labs, LLC. All rights reserved.
//
// LOCAL ONLY: the object store is a directory named by STORE_DIR.

package object

import (
	"io"
	"os"
	"path/filepath"

	minio "github.com/minio/minio-go"
)

// ListObjects is unused locally and returns nothing.
func ListObjects(prefix string) ([]minio.ObjectInfo, error) {
	return nil, nil
}

// copyFile streams src to dst, creating parent directories.
func copyFile(src, dst string) error {
	// Make sure the destination directory exists.
	if err := os.MkdirAll(filepath.Dir(dst), 0755); err != nil {
		return err
	}
	// Open both ends.
	in, err := os.Open(src)
	if err != nil {
		return err
	}
	defer in.Close()
	out, err := os.Create(dst)
	if err != nil {
		return err
	}
	defer out.Close()
	// Stream the bytes.
	_, err = io.Copy(out, in)
	return err
}

// UploadObject stores a file in the local object store.
func UploadObject(filePath string, storePath string) error {
	// Copy into the store directory.
	return copyFile(filePath, filepath.Join(os.Getenv("STORE_DIR"), storePath))
}

// DownloadObject copies a stored file into the cache and returns its path.
func DownloadObject(objectPath string) (string, error) {
	// Mirror the production cache layout.
	dst := filepath.Join(os.Getenv("CACHE_DIR"), "object-store", objectPath)
	return dst, copyFile(filepath.Join(os.Getenv("STORE_DIR"), objectPath), dst)
}
''')
