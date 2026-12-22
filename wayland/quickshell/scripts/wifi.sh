#!/usr/bin/env bash
# Wi-Fi through iwd (D-Bus for state, iwctl for actions).
#   wifi.sh status             one JSON line: state, ssid, ip, networks by signal
#   wifi.sh scan
#   wifi.sh connect NAME [PASS]
#   wifi.sh disconnect
#   wifi.sh forget NAME
#   wifi.sh portal             online | portal URL | offline
#   wifi.sh watch              one line per address change (ip monitor)

objs() { busctl --system -j call net.connman.iwd / org.freedesktop.DBus.ObjectManager GetManagedObjects; }

station() {
    objs | jq -r '.data[0] | to_entries[] | select(.value["net.connman.iwd.Station"]) | .key' | head -1
}

device() {
    local st
    st=$(station)
    [ -n "$st" ] || return 1
    busctl --system -j get-property net.connman.iwd "$st" net.connman.iwd.Device Name | jq -r .data
}

status() {
    local st all ordered dev ip
    st=$(station)
    if [ -z "$st" ]; then
        echo '{"state":"off","ssid":"","ip":"","networks":[]}'
        return
    fi
    all=$(objs)
    ordered=$(busctl --system -j call net.connman.iwd "$st" net.connman.iwd.Station GetOrderedNetworks)
    dev=$(busctl --system -j get-property net.connman.iwd "$st" net.connman.iwd.Device Name | jq -r .data)
    ip=$(ip -4 -o addr show dev "$dev" 2>/dev/null | awk '{print $4; exit}')
    jq -nc --argjson all "$all" --argjson ord "$ordered" --arg st "$st" --arg ip "$ip" '
        ($all.data[0]) as $o
        | ($o[$st]["net.connman.iwd.Station"]) as $s
        | [ $ord.data[0][] | . as [$p, $sig]
            | $o[$p]["net.connman.iwd.Network"] as $n
            | { name: $n.Name.data, type: $n.Type.data,
                connected: $n.Connected.data, known: ($n.KnownNetwork != null),
                bars: (if $sig > -6000 then 4 elif $sig > -6700 then 3 elif $sig > -7500 then 2 else 1 end) } ] as $nets
        | { state: $s.State.data, scanning: $s.Scanning.data, ip: $ip,
            ssid: ([ $nets[] | select(.connected) | .name ][0] // ""),
            networks: $nets }'
}

case "$1" in
status) status ;;
scan) iwctl station "$(device)" scan ;;
connect)
    if [ -n "$3" ]; then
        iwctl --passphrase "$3" station "$(device)" connect "$2"
    else
        iwctl station "$(device)" connect "$2"
    fi
    ;;
disconnect) iwctl station "$(device)" disconnect ;;
forget) iwctl known-networks "$2" forget ;;
portal)
    probe=http://ping.archlinux.org/nm-check.txt
    out=$(curl -s --max-time 6 -w '\n%{http_code} %{redirect_url}' "$probe") || { echo offline; exit 0; }
    body=$(printf '%s' "${out%$'\n'*}" | tr -d '\r\n')
    meta=${out##*$'\n'}
    code=${meta%% *}
    loc=${meta#* }
    if [ "$code" = 200 ] && [ "$body" = "NetworkManager is online" ]; then
        echo online
    elif [ -n "$loc" ]; then
        echo "portal $loc"
    else
        echo "portal $probe"
    fi
    ;;
watch) exec ip -o monitor address ;;
esac
