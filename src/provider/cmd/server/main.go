// qtcloud-consult provider：解决方案清单的数据面服务。
//
// 定位：lite 是清单站，本服务是它背后的数据面——店铺外的人经接口提交方案，
// 不必改前端数据文件再发版。持久化只经 internal/store：file 给本地开发，
// oss 给生产（桶 qtcloud-consult-provider，私有）。
package main

import (
	"context"
	"errors"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/quanttide/quanttide-auth-toolkit/packages/go/pkg/identity"

	"github.com/quanttide/qtcloud-consult-provider/internal/api"
	"github.com/quanttide/qtcloud-consult-provider/internal/config"
	"github.com/quanttide/qtcloud-consult-provider/internal/store"
	"github.com/quanttide/qtcloud-consult-provider/internal/version"
)

// shutdownTimeout 优雅关闭上限，测试注入时长用，不真实等待。
var shutdownTimeout = 10 * time.Second

func main() {
	cfg, err := config.Load()
	if err != nil {
		slog.Error("配置不合法，拒绝启动", "err", err)
		os.Exit(1)
	}

	st, err := store.New(store.Config{Driver: cfg.StoreDriver, Path: cfg.StorePath, Key: cfg.StoreKey})
	if err != nil {
		slog.Error("初始化存储失败，拒绝启动", "err", err)
		os.Exit(1)
	}

	// 咨询清单单独落一份：oss 用同桶的另一个对象键，file 用另一个本地文件。
	consultCfg := store.Config{Driver: cfg.StoreDriver, Key: cfg.ConsultationsKey}
	if cfg.StoreDriver == "oss" {
		consultCfg.Path = cfg.StorePath
	} else {
		consultCfg.Path = cfg.ConsultationsPath
	}
	consultStore, err := store.New(consultCfg)
	if err != nil {
		slog.Error("初始化咨询存储失败，拒绝启动", "err", err)
		os.Exit(1)
	}

	// 写操作要认人：身份云基址由 API 网关基址派生，不另配一项。
	auth := identity.New(cfg.AuthBase())

	state, err := api.NewStateWithConsultations(st, consultStore, auth)
	if err != nil {
		slog.Error("加载 solutions 失败，拒绝启动", "err", err)
		os.Exit(1)
	}

	srv := &http.Server{
		Addr:              cfg.Addr,
		Handler:           api.WithNoStore(api.WithCORS(api.Router(state))),
		ReadHeaderTimeout: 10 * time.Second,
	}

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	go func() {
		<-ctx.Done()
		slog.Info("收到退出信号，开始优雅关闭")
		shutdownCtx, cancel := context.WithTimeout(context.Background(), shutdownTimeout)
		defer cancel()
		if err := srv.Shutdown(shutdownCtx); err != nil {
			slog.Error("优雅关闭失败", "err", err)
		}
	}()

	slog.Info("qtcloud-consult-provider 启动",
		"version", version.Version,
		"addr", cfg.Addr,
		"store", cfg.StoreDriver,
	)
	if err := srv.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
		slog.Error("服务退出", "err", err)
		os.Exit(1)
	}
}
