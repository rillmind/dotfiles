#!/bin/sh
# Imprime o estado da rede numa linha: tipo|ssid|sinal|ip  (tipo = wifi | ethernet | disconnected)
# Com cabo e Wi-Fi ao mesmo tempo, vale a interface da rota padrão (a que a internet usa de fato).
export LANGUAGE=C LC_ALL=C

rota=$(ip -4 -o route get 1.1.1.1 2>/dev/null)
ip=$(echo "$rota" | awk '{for (i = 1; i <= NF; i++) if ($i == "src") { print $(i + 1); exit }}')
dev=$(echo "$rota" | awk '{for (i = 1; i <= NF; i++) if ($i == "dev") { print $(i + 1); exit }}')
tipo=$(nmcli -t -f DEVICE,TYPE dev 2>/dev/null | awk -F: -v d="$dev" '$1 == d { print $2; exit }')
# no modo -t o nmcli escapa ":" dentro do SSID como "\:"
wifi=$(nmcli -t -f IN-USE,SSID,SIGNAL dev wifi 2>/dev/null | sed 's/\\:/\x01/g' | awk -F: '$1 == "*" { print $2 "|" $3; exit }' | tr '\001' ':')

if [ "$tipo" = ethernet ] || { [ -z "$wifi" ] && nmcli -t -f TYPE,STATE dev 2>/dev/null | grep -q '^ethernet:connected'; }; then
    echo "ethernet|||$ip"
elif [ -n "$wifi" ]; then
    echo "wifi|$wifi|$ip"
else
    echo "disconnected|||"
fi
