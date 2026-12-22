#!/bin/sh
# XG-040G-MD 2.5G 口（lan1 = airoha MAC + EN8811H, 2500base-x）竞态自愈。
# 根因：开机约 30-40s 时 airoha-pcs 执行 "PON line configured ... full SerDes
# analog init"，会破坏已建链的以太网 SerDes 通道 -> 任何速率 link up 但零帧。
# 实证修复：ip link set lan1 down; sleep 2; up（PHY/SerDes 重新初始化）。
# 策略：开机 45s（PON init 之后）无条件自愈一次；随后看门狗巡检，
#       carrier=1 但 RX 连续 3 个周期零增长且 br-lan 有流量 -> 再次自愈。
IF=lan1
BR=br-lan

heal() {
	ip link set "$IF" down
	sleep 2
	ip link set "$IF" up
	logger -t lan1-heal "re-init $IF (SerDes race self-heal)"
}

sleep 45
heal

prev_rx=-1
prev_brx=-1
stall=0
while :; do
	sleep 60
	car="$(cat /sys/class/net/$IF/carrier 2>/dev/null || echo 0)"
	rx="$(cat /sys/class/net/$IF/statistics/rx_packets 2>/dev/null || echo 0)"
	brx="$(cat /sys/class/net/$BR/statistics/rx_packets 2>/dev/null || echo 0)"
	if [ "$car" = 1 ] && [ "$prev_rx" -ge 0 ]; then
		if [ "$rx" = "$prev_rx" ] && [ "$brx" != "$prev_brx" ]; then
			stall=$((stall + 1))
		else
			stall=0
		fi
		if [ "$stall" -ge 3 ]; then
			heal
			stall=0
			prev_rx=-1
			prev_brx=-1
			continue
		fi
	fi
	prev_rx="$rx"
	prev_brx="$brx"
done
