#!/system/bin/sh
# Shared by the service, status action and uninstaller. No changes on source.
IFACE=ap0
CHAIN=K60E_HOTSPOT_DNS
RESOLVER=1.1.1.1

nat() {
    /system/bin/iptables -w 3 -t nat "$@"
}

addresses() {
    /system/bin/ip -4 addr show dev "$IFACE" 2>/dev/null
}

gateway() {
    # Use the interface flags, not operstate (an AP can show UNKNOWN).
    addresses | awk '
        NR == 1 {
            split($0, parts, /[<>]/)
            if (("," parts[2] ",") !~ /,UP,/) exit
        }
        $1 == "inet" && /scope global/ {
            split($2, addr, "/")
            if (addr[1] ~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/) print addr[1]
            exit
        }'
}

hook() {
    nat "$1" PREROUTING -i "$IFACE" -j "$CHAIN"
}

dns_rule() {
    nat "$1" "$CHAIN" -d "$2/32" -p "$3" --dport 53 \
        -j DNAT --to-destination "$RESOLVER:53"
}

ready() {
    [ -n "$1" ] && hook -C && dns_rule -C "$1" udp && dns_rule -C "$1" tcp
}

cleanup() {
    # Detach before emptying our private chain. Never flush any shared chain.
    while hook -C 2>/dev/null; do
        hook -D || return 1
    done
    if nat -S "$CHAIN" >/dev/null 2>&1; then
        nat -F "$CHAIN" && nat -X "$CHAIN" || return 1
    else
        # Distinguish a missing chain from a broken/locked firewall.
        nat -S PREROUTING >/dev/null || return 1
    fi
}

apply_rules() {
    [ -n "$1" ] || return 1
    cleanup || return 1
    nat -N "$CHAIN" || return 1
    # Attach last so a partial update cannot redirect just one protocol.
    if dns_rule -A "$1" udp && dns_rule -A "$1" tcp && hook -A; then
        return 0
    fi
    cleanup
    return 1
}
