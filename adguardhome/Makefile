# SPDX-License-Identifier: GPL-2.0-only

include $(TOPDIR)/rules.mk

PKG_NAME:=adguardhome
# [意图] 官方 feeds/packages 与 small-package 当前同为 1.0.3-r1；继续使用较高
# 的 PKG_RELEASE（上一个版本为 1.0.2-r8），避免同版本时被官方包覆盖。可靠的
# feed 选择仍由使用方显式管理。
PKG_VERSION:=1.0.3
PKG_RELEASE:=9

PKG_SOURCE:=$(PKG_NAME)-$(PKG_VERSION).tar.gz
PKG_SOURCE_URL:=https://codeload.github.com/AdguardTeam/AdGuardHome/tar.gz/v$(PKG_VERSION)?
# [意图] 与官方包同版本源码；hash 已用编译机 dl/ 里的 tarball 实测 sha256 交叉验证一致
PKG_HASH:=2e93c47d6efb85d0be46bca4d7de4d42fcdaefba192d5d0ec462c07fb5b495bf
PKG_BUILD_DIR:=$(BUILD_DIR)/AdGuardHome-$(PKG_VERSION)

FRONTEND_DEST:=$(PKG_NAME)-frontend-$(PKG_VERSION).tar.gz
FRONTEND_URL:=https://github.com/AdguardTeam/AdGuardHome/releases/download/v$(PKG_VERSION)/
# [意图] 同上，1.0.3 release 的前端包 hash（实测 sha256 校验通过）
FRONTEND_HASH:=97c9afe7dca1cfd406d232b753ccc79f418dd7bfa47a057deb99da173381e4c4

PKG_LICENSE:=GPL-3.0-only
PKG_LICENSE_FILES:=LICENSE.txt
PKG_CPE_ID:=cpe:/a:adguard:adguardhome
PKG_MAINTAINER:=Dobroslaw Kijowski <dobo90@gmail.com>, George Sapkin <george@sapk.in>

PKG_BUILD_DEPENDS:=golang/host
PKG_BUILD_PARALLEL:=1
PKG_BUILD_FLAGS:=no-mips16

GO_PKG:=github.com/AdguardTeam/AdGuardHome
GO_PKG_BUILD_PKG:=$(GO_PKG)

GO_PKG_LDFLAGS_X:= \
	$(GO_PKG)/internal/version.channel=release \
	$(GO_PKG)/internal/version.version=v$(PKG_VERSION) \
	$(GO_PKG)/internal/version.committime=$(SOURCE_DATE_EPOCH) \
	$(GO_PKG)/internal/version.goarm=$(GO_ARM) \
	$(GO_PKG)/internal/version.gomips=$(GO_MIPS)

include $(INCLUDE_DIR)/package.mk
include $(TOPDIR)/feeds/packages/lang/golang/golang-package.mk

define Package/adguardhome
  SECTION:=net
  CATEGORY:=Network
  TITLE:=Network-wide ads and trackers blocking DNS server
  URL:=https://github.com/AdguardTeam/AdGuardHome
  DEPENDS:=$(GO_ARCH_DEPENDS) +ca-bundle +curl +wget-ssl
  USERID:=adguardhome=853:adguardhome=853
endef

define Package/adguardhome/conffiles
/etc/adguardhome/adguardhome.yaml
/etc/config/adguardhome
endef

define Package/adguardhome/preinst
#!/bin/sh
# [意图] 旧版 luci-app-adguardhome 把 /etc/AdGuardHome.yaml 作为普通文件安装；
# 升级时包管理器可能先删掉它，再轮到 adguardhome 的 postinst。
# 在 pre-upgrade 阶段先把旧配置与旧 UCI 复制到 /tmp，uci-defaults 会再迁移。
if [ -z "$${IPKG_INSTROOT}" ]; then
	mkdir -p /tmp/adguardhome-preupgrade 2>/dev/null
	for f in /etc/AdGuardHome.yaml /etc/adguardhome.yaml; do
		[ -f "$$f" ] && cp -p "$$f" "/tmp/adguardhome-preupgrade/$$(basename "$$f")" 2>/dev/null
	done
	for f in /etc/config/AdGuardHome /etc/config/adguardhome; do
		[ -f "$$f" ] && cp -p "$$f" "/tmp/adguardhome-preupgrade/$$(basename "$$f").uci" 2>/dev/null
	done
fi
exit 0
endef

define Package/adguardhome/description
  Free and open source, powerful network-wide ads and trackers blocking DNS server.
endef

define Download/adguardhome-frontend
	URL:=$(FRONTEND_URL)
	URL_FILE:=AdGuardHome_frontend.tar.gz
	FILE:=$(FRONTEND_DEST)
	HASH:=$(FRONTEND_HASH)
endef

define Build/Prepare
	$(call Build/Prepare/Default)

	gzip -dc $(DL_DIR)/$(FRONTEND_DEST) | $(HOST_TAR) -C $(PKG_BUILD_DIR)/ $(TAR_OPTIONS)
endef

define Package/adguardhome/install
	$(call GoPackage/Package/Install/Bin,$(1))
	$(INSTALL_DIR) $(1)/etc/capabilities
	$(INSTALL_CONF) ./files/adguardhome.json $(1)/etc/capabilities/adguardhome.json

	$(INSTALL_DIR) $(1)/etc/config
	$(INSTALL_CONF) ./files/adguardhome.conf $(1)/etc/config/adguardhome

	$(INSTALL_DIR) $(1)/etc/init.d
	$(INSTALL_BIN) ./files/adguardhome.init $(1)/etc/init.d/adguardhome

	$(INSTALL_DIR) $(1)/etc/sysctl.d
	$(INSTALL_CONF) ./files/adguardhome.sysctl $(1)/etc/sysctl.d/50-adguardhome.conf

	$(INSTALL_DIR) $(1)/etc/uci-defaults
	$(INSTALL_BIN) ./files/adguardhome.defaults $(1)/etc/uci-defaults/adguardhome

	# Helper scripts (moved from luci-app-adguardhome) / 辅助脚本（从 luci-app-adguardhome 移入）
	$(INSTALL_DIR) $(1)/usr/share/AdGuardHome
	$(INSTALL_BIN) ./files/waitnet.sh $(1)/usr/share/AdGuardHome/
	$(INSTALL_BIN) ./files/watchconfig.sh $(1)/usr/share/AdGuardHome/
	$(INSTALL_BIN) ./files/update_core.sh $(1)/usr/share/AdGuardHome/
	$(INSTALL_BIN) ./files/addhost.sh $(1)/usr/share/AdGuardHome/
	$(INSTALL_BIN) ./files/tailto.sh $(1)/usr/share/AdGuardHome/
	$(INSTALL_BIN) ./files/firewall.start $(1)/usr/share/AdGuardHome/
	$(INSTALL_BIN) ./files/getsyslog.sh $(1)/usr/share/AdGuardHome/
	$(INSTALL_DATA) ./files/links.txt $(1)/usr/share/AdGuardHome/
	$(INSTALL_DATA) ./files/AdGuardHome_template.yaml $(1)/usr/share/AdGuardHome/
endef

$(eval $(call Download,adguardhome-frontend))
$(eval $(call GoBinPackage,adguardhome))
$(eval $(call BuildPackage,adguardhome))
