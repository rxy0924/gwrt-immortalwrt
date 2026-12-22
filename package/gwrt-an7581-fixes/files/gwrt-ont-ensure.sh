#!/bin/sh
# 幂等 ensure：只补缺失/错误值，不覆盖用户自定义的其它字段。
changed=0

ensure() { # section option value
	local cur
	cur="$(uci -q get "$1.$2")"
	if [ "$cur" != "$3" ]; then
		uci set "$1.$2=$3"
		changed=1
	fi
}

# --- IPTV 三层口：向运营商 DHCP 取地址，作为 IGMP join 源地址 ---
# 现网实测 br-iptv proto=none 时 join 源为 0.0.0.0，运营商侧周期性 query 后掉组，
# 表现为 10-20 分钟断流、换台（重新 join）即恢复。defaultroute/peerdns=0 防抢路由。
if uci -q get network.luci_iptv >/dev/null 2>&1; then
	ensure network.luci_iptv proto dhcp
	ensure network.luci_iptv defaultroute 0
	ensure network.luci_iptv peerdns 0
	ensure network.luci_iptv delegate 0
	ensure network.luci_iptv force_link 1
fi

# --- IPTV 桥开 IGMP snooping：组播只送有 join 的口，抑制泛洪与 MAC 学习冲突 ---
if uci -q get network.luci_iptv_bridge >/dev/null 2>&1; then
	ensure network.luci_iptv_bridge igmp_snooping 1
fi

# --- rtp2httpd：周期重加入对抗掉组；上行绑定 br-iptv ---
if uci -q get 'rtp2httpd.@instance[0]' >/dev/null 2>&1; then
	ensure 'rtp2httpd.@instance[0]' enabled 1
	ensure 'rtp2httpd.@instance[0]' mcast_rejoin_interval 120
	ensure 'rtp2httpd.@instance[0]' upstream_interface br-iptv
	ensure 'rtp2httpd.@instance[0]' upstream_interface_multicast br-iptv
fi

# --- 防火墙：iptv zone + bridge 过滤 include（缺失才补） ---
if ! uci -q get firewall.iptv >/dev/null 2>&1; then
	uci set firewall.iptv=zone
	uci set firewall.iptv.name='iptv'
	uci set firewall.iptv.network='luci_iptv'
	uci set firewall.iptv.input='ACCEPT'
	uci set firewall.iptv.output='ACCEPT'
	uci set firewall.iptv.forward='ACCEPT'
	uci set firewall.iptv.masq='0'
	changed=1
fi
if ! uci -q get firewall.luci_iptv >/dev/null 2>&1; then
	uci set firewall.luci_iptv=include
	uci set firewall.luci_iptv.type='nftables'
	uci set firewall.luci_iptv.path='/etc/iptv.nft'
	uci set firewall.luci_iptv.fw4_compatible='1'
	changed=1
fi

if [ "$changed" = 1 ]; then
	uci commit network
	uci commit rtp2httpd
	uci commit firewall
	logger -t gwrt-ont-ensure "applied IPTV/rtp2httpd/firewall bake fixes"
fi
exit 0
