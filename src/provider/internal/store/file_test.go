package store

import (
	"bytes"
	"os"
	"path/filepath"
	"testing"
)

// file 驱动：写后读得回，落盘状态与写入字节一致。
func TestFileStoreRoundTrip(t *testing.T) {
	path := filepath.Join(t.TempDir(), "data", "solutions.json")

	st, err := New(Config{Driver: "file", Path: path})
	if err != nil {
		t.Fatalf("New(file): %v", err)
	}
	if _, found, err := st.Load(); err != nil || found {
		t.Fatalf("文件还没有时该当空存储起步：found=%v err=%v", found, err)
	}

	payload := []byte(`[{"id":"a","name":"方案 A"}]`)
	if err := st.Save(payload); err != nil {
		t.Fatalf("Save: %v", err)
	}

	onDisk, err := os.ReadFile(path)
	if err != nil {
		t.Fatalf("读落盘文件: %v", err)
	}
	if !bytes.Equal(onDisk, payload) {
		t.Fatalf("落盘字节 = %q, want %q", onDisk, payload)
	}

	again, err := New(Config{Driver: "file", Path: path})
	if err != nil {
		t.Fatalf("重新打开: %v", err)
	}
	data, found, err := again.Load()
	if err != nil || !found {
		t.Fatalf("写后读回失败：found=%v err=%v", found, err)
	}
	if !bytes.Equal(data, payload) {
		t.Fatalf("读回字节 = %q, want %q", data, payload)
	}
}

// file 驱动：读失败要报错，不吞成空存储。
func TestFileStoreReportsReadFailure(t *testing.T) {
	path := filepath.Join(t.TempDir(), "as-file")
	if err := os.MkdirAll(path, 0o700); err != nil {
		t.Fatal(err)
	}

	st, err := New(Config{Driver: "file", Path: path})
	if err != nil {
		t.Fatalf("New(file): %v", err)
	}
	if _, found, err := st.Load(); err == nil || found {
		t.Fatalf("读失败必须报错，不能当成空存储：found=%v err=%v", found, err)
	}
}

func TestNewRejectsUnknownDriver(t *testing.T) {
	if _, err := New(Config{Driver: "memory", Path: t.TempDir()}); err == nil {
		t.Fatal("未知驱动要报错")
	}
}
