package config

import (
	"os"
	"path/filepath"
	"testing"
)

// clearEnv 清掉本包认的环境变量，测试只看三段式本身。
func clearEnv(t *testing.T) {
	t.Helper()
	for _, key := range []string{
		"CONFIG_PATH",
		"QTCLOUD_CONSULT_ADDR",
		"QTCLOUD_CONSULT_STORE_DRIVER",
		"QTCLOUD_CONSULT_STORE_PATH",
		"QTCLOUD_CONSULT_STORE_KEY",
		"QTCLOUD_OSS_ENDPOINT",
		"QTCLOUD_OSS_ACCESS_KEY_ID",
		"QTCLOUD_OSS_ACCESS_KEY_SECRET",
	} {
		t.Setenv(key, "")
	}
}

func writeConfig(t *testing.T, raw string) string {
	t.Helper()
	path := filepath.Join(t.TempDir(), "config.json")
	if err := os.WriteFile(path, []byte(raw), 0o600); err != nil {
		t.Fatal(err)
	}
	return path
}

// 第一段：没人认领的项走默认值。
func TestLoadDefaults(t *testing.T) {
	clearEnv(t)

	cfg, err := Load()
	if err != nil {
		t.Fatalf("Load: %v", err)
	}
	if want := Defaults(); *cfg != *want {
		t.Fatalf("默认配置 = %+v, want %+v", cfg, want)
	}
}

// 三段顺序：默认值 → CONFIG_PATH JSON → 环境变量逐项覆盖。
func TestLoadThreeStageOrder(t *testing.T) {
	clearEnv(t)
	t.Setenv("CONFIG_PATH", writeConfig(t, `{"addr":":9090","store_path":"/data/from-json.json"}`))
	t.Setenv("QTCLOUD_CONSULT_ADDR", ":7070")

	cfg, err := Load()
	if err != nil {
		t.Fatalf("Load: %v", err)
	}
	if cfg.Addr != ":7070" {
		t.Fatalf("环境变量没盖过 JSON：addr = %q", cfg.Addr)
	}
	if cfg.StorePath != "/data/from-json.json" {
		t.Fatalf("JSON 段没生效：store_path = %q", cfg.StorePath)
	}
	if cfg.StoreDriver != "file" || cfg.StoreKey != "solutions.json" {
		t.Fatalf("默认值段被抹掉：driver=%q key=%q", cfg.StoreDriver, cfg.StoreKey)
	}
}

func TestLoadRejectsBadJSON(t *testing.T) {
	clearEnv(t)
	t.Setenv("CONFIG_PATH", writeConfig(t, `{"addr":`))

	if _, err := Load(); err == nil {
		t.Fatal("CONFIG_PATH 不合法要启动失败")
	}
}

// oss 驱动缺凭证：启动失败，不给空默认、不静默降级到 file。
func TestLoadRejectsOSSWithoutCredentials(t *testing.T) {
	clearEnv(t)
	t.Setenv("QTCLOUD_CONSULT_STORE_DRIVER", "oss")
	t.Setenv("QTCLOUD_CONSULT_STORE_PATH", "qtcloud-consult-provider")

	if _, err := Load(); err == nil {
		t.Fatal("oss 缺凭证必须启动失败")
	}
}

func TestLoadRejectsUnknownDriver(t *testing.T) {
	clearEnv(t)
	t.Setenv("QTCLOUD_CONSULT_STORE_DRIVER", "memory")

	if _, err := Load(); err == nil {
		t.Fatal("未知驱动要启动失败")
	}
}
