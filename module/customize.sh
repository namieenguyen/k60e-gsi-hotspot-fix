#!/system/bin/sh
device=$(getprop ro.product.vendor.device)
[ "$device" = rembrandt ] || abort "This module is for Redmi K60E (rembrandt) only."
[ -x /system/bin/ip ] && [ -x /system/bin/iptables ] || abort "Missing Android ip or iptables."
ui_print "- Only requests to the ap0 IPv4 gateway on port 53 are forwarded."
ui_print "- Upstream: Cloudflare 1.1.1.1 (unencrypted UDP and TCP)."
ui_print "- Reboot after installing. Use Action to check status."
for script in service.sh action.sh uninstall.sh hotspot.sh; do
    set_perm "$MODPATH/$script" 0 0 0755
done
