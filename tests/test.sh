#!/bin/sh
# Run with sh tests/test.sh. All network commands are replaced before execution.
set -eu
cd "$(dirname "$0")/.."
for script in module/*.sh; do sh -n "$script"; done
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp module/*.sh module/module.prop "$tmp/"
cd "$tmp"
# Redirect the two absolute Android binaries and the interface presence probe.
sed -e 's|/system/bin/iptables |fake_nat |' -e 's|/system/bin/ip |fake_ip |' hotspot.sh > lib
mv lib hotspot.sh
sed 's|/sys/class/net/|./net/|' service.sh > runner
if grep -E '/system/bin/(ip|iptables) ' hotspot.sh; then exit 1; fi
mkdir -p net/ap0
cat > mocks <<'MOCK'
fail() { echo "FAIL: $*" >&2; exit 1; }
getprop() { echo rembrandt; }
fake_ip() {
    [ "$*" = '-4 addr show dev ap0' ] || return 1
    echo "31: ap0: <BROADCAST,MULTICAST,$flags> mtu 1500 state UNKNOWN"
    echo "    inet $addr/24 brd 10.220.244.255 scope global ap0"
}
fake_nat() {
    [ "$1 $2 $3 $4" = "-w 3 -t nat" ] || fail "wrong table"
    shift 4
    op=$1 name=$2
    shift 2
    case "$name" in PREROUTING|K60E_HOTSPOT_DNS) ;; *) fail "unexpected chain $name" ;; esac
    if [ "$name" = PREROUTING ]; then
        case "$op" in -C|-D|-A) [ "$*" = '-i ap0 -j K60E_HOTSPOT_DNS' ] || fail "unsafe hook" ;;
            -S) ;; *) fail "unsafe shared-chain change" ;; esac
    fi
    case "$op" in
        -N) [ ! -f "$name" ] || return 1; : > "$name" ;;
        -S) [ -f "$name" ] ;;
        -F) : > "$name" ;;
        -X) [ ! -s "$name" ] && rm "$name" ;;
        -C) grep -Fqx -- "$*" "$name" ;;
        -D) grep -Fvx -- "$*" "$name" > pending || :; mv pending "$name" ;;
        -A) case "$*" in *'-p tcp '*) [ "$deny_tcp" = no ] || return 1 ;; esac
            echo "$*" >> "$name" ;;
        -nvxL) cat "$name" ;;
        *) fail "unexpected operation $op" ;;
    esac
}
flags=UP,LOWER_UP
addr=10.220.244.239
deny_tcp=no
check_empty() {
    [ ! -f "$CHAIN" ] && [ "$(cat PREROUTING)" = "unrelated" ] || fail "cleanup"
}
check_active() {
    [ "$(cat PREROUTING)" = "unrelated
-i ap0 -j K60E_HOTSPOT_DNS" ] || fail "wrong or duplicate hook"
    [ "$(cat "$CHAIN")" = "-d $addr/32 -p udp --dport 53 -j DNAT --to-destination 1.1.1.1:53
-d $addr/32 -p tcp --dport 53 -j DNAT --to-destination 1.1.1.1:53" ] || fail "wrong rule scope"
}
MOCK
. ./mocks
. ./hotspot.sh
echo unrelated > PREROUTING
[ "$(gateway)" = "$addr" ] || fail "IP parsing"
flags=LOWER_UP
[ -z "$(gateway)" ] || fail "down interface"
flags=UP
deny_tcp=yes
if apply_rules "$addr"; then fail "partial update accepted"; fi
check_empty
deny_tcp=no
apply_rules "$addr"
apply_rules "$addr"
check_active
echo "PASS: address parsing, partial failure rollback, repeated setup and rule scope"
# Exercise the actual manager entry points with a controllable clock.
printf '\n. ./mocks\n' >> hotspot.sh
sh ./action.sh | grep -q 'Active: 10.220.244.239:53' || fail "status"
sh ./uninstall.sh
check_empty
echo "PASS: status and uninstall"
cat >> hotspot.sh <<'SIM'
tick=0
sleep() {
    tick=$((tick + 1))
    case "$tick" in
        1) check_active; addr=192.168.43.1 ;;
        2) check_active; : > disable ;;
        3) check_empty; rm disable ;;
        4) check_active; rmdir net/ap0 ;;
        5) check_empty; mkdir net/ap0 ;;
        6) check_active; echo unrelated > PREROUTING; rm "$CHAIN" ;;
        16) check_active; : > remove ;;
        17) fail "service ignored removal" ;;
    esac
}
SIM
sh ./runner
check_empty
echo "PASS: gateway change, disable, re-enable, hotspot restart, NAT repair and removal"
