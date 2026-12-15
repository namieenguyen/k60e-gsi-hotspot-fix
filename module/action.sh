#!/system/bin/sh
MODDIR=${0%/*}
. "$MODDIR/hotspot.sh" || exit 1
echo "K60E Hotspot DNS | IPv4 | $IFACE"
if [ -f "$MODDIR/disable" ] || [ -f "$MODDIR/remove" ]; then
    echo "Disabled or pending removal."
    exit 0
fi
ip=$(gateway)
if [ -z "$ip" ]; then
    echo "Waiting for the hotspot to get an IPv4 address."
elif ready "$ip" 2>/dev/null; then
    echo "Active: $ip:53 -> $RESOLVER:53 (plain DNS)"
    echo "Counters show new connections, not every DNS query."
    nat -nvxL "$CHAIN"
else
    echo "Rules missing for $ip. Allow 30 seconds for repair."
    echo "Reboot if just installed. Check SukiSU logs if this persists."
    exit 1
fi
