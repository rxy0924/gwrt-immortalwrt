#
# XG-040G-MD (AN7581) ONT 固化修复包：
#  1) lan1/EN8811H 2.5G SerDes 与 PON analog init 竞态 -> 开机自愈 + 链路看门狗
#  2) IPTV 断流治理固化：br-iptv 向运营商 DHCP 取源地址、IGMP snooping、
#     rtp2httpd 周期重加入、bridge 组播过滤规则
#  3) 依赖 luci-mod-dashboard（LuCI 网络拓扑仪表盘）
#
include $(TOPDIR)/rules.mk

PKG_NAME:=gwrt-an7581-fixes
PKG_VERSION:=1.0
PKG_RELEASE:=1
PKG_LICENSE:=GPL-2.0

include $(INCLUDE_DIR)/package.mk

define Package/gwrt-an7581-fixes
  SECTION:=base
  CATEGORY:=Base system
  TITLE:=XG-040G-MD ONT fixes (2.5G SerDes heal, IPTV bake, topology UI)
  DEPENDS:=+ip-full +rtp2httpd +luci-app-rtp2httpd +luci-mod-dashboard
  PKGARCH:=all
endef

define Package/gwrt-an7581-fixes/description
  Boot-time idempotent fixes for Nokia XG-040G-MD: re-init lan1 after PON
  SerDes analog init, watchdog for link-up-but-no-frames, IPTV DHCP source
  address + IGMP snooping + rtp2httpd rejoin + bridge multicast filter.
endef

define Build/Compile
endef

define Package/gwrt-an7581-fixes/install
	$(INSTALL_DIR) $(1)/etc/init.d $(1)/etc/rc.d $(1)/usr/libexec $(1)/etc
	$(INSTALL_BIN) ./files/gwrt-ont-ensure.init $(1)/etc/init.d/gwrt-ont-ensure
	$(INSTALL_BIN) ./files/gwrt-lan1-heal.init $(1)/etc/init.d/gwrt-lan1-heal
	$(INSTALL_BIN) ./files/gwrt-ont-ensure.sh $(1)/usr/libexec/gwrt-ont-ensure.sh
	$(INSTALL_BIN) ./files/gwrt-lan1-heal.sh $(1)/usr/libexec/gwrt-lan1-heal.sh
	$(INSTALL_DATA) ./files/iptv.nft $(1)/etc/iptv.nft
	$(LN) ../init.d/gwrt-ont-ensure $(1)/etc/rc.d/S15gwrt-ont-ensure
	$(LN) ../init.d/gwrt-lan1-heal $(1)/etc/rc.d/S99gwrt-lan1-heal
endef

$(eval $(call BuildPackage,gwrt-an7581-fixes))
