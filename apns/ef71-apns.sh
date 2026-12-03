#!/bin/bash
#
# ef71-apns.sh <apns-conf.xml of vendor/apn> <out>
#
# Attach the Korean VoLTE carriers to their IMS APN, and let their internet
# APN use IPv4v6 at home and roaming.

set -e

in="$1"
out="$2"

ipv4v6() {
	echo "/$1/{s/ protocol=\"[^\"]*\"//g; s/ roaming_protocol=\"[^\"]*\"//g; s| />| protocol=\"IPV4V6\" roaming_protocol=\"IPV4V6\" />|}"
}

KT='mcc="450" mnc="08" carrier="KT'
SKT='mcc="450" mnc="05" carrier="SKT'
LGU='mcc="450" mnc="06" carrier="LG uplus'

sed -e "/$KT IA\"/s/ apn=\"[^\"]*\"/ apn=\"ims\"/" \
    -e "/$SKT IA\"/s/ apn=\"[^\"]*\"/ apn=\"ims\"/" \
    -e "/$LGU IA\"/s/ apn=\"[^\"]*\"/ apn=\"ims\"/" \
    -e "$(ipv4v6 "$KT\" apn=\"lte.ktfwing.com\"")" \
    -e "$(ipv4v6 "$SKT LTE INTERNET\" apn=\"lte.sktelecom.com\"")" \
    -e "$(ipv4v6 "$LGU\" apn=\"internet.lguplus.co.kr\"")" \
    "$in" > "$out"

grep -q "$KT IA\" apn=\"ims\"" "$out"
grep -q "$SKT IA\" apn=\"ims\"" "$out"
grep -q "$LGU IA\" apn=\"ims\"" "$out"
grep -q "$KT\" apn=\"lte.ktfwing.com\".*protocol=\"IPV4V6\" roaming_protocol=\"IPV4V6\"" "$out"
grep -q "$SKT LTE INTERNET\" apn=\"lte.sktelecom.com\".*protocol=\"IPV4V6\" roaming_protocol=\"IPV4V6\"" "$out"
grep -q "$LGU\" apn=\"internet.lguplus.co.kr\".*protocol=\"IPV4V6\" roaming_protocol=\"IPV4V6\"" "$out"
