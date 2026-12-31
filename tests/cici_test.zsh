#!/bin/zsh
# Offline tests: no VPN, no root, no change to real routes or DNS.
#   zsh tests/cici_test.zsh

ROOT="${0:A:h:h}"
T="$(mktemp -d "${TMPDIR:-/tmp}/cici-test.XXXXXX")"
trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin" "$T/state"

cat > "$T/bin/stock" <<STOCK
#!/bin/sh
env | grep -E '^(CISCO|INTERNAL)' > "$T/stock-env"
STOCK
cat > "$T/bin/scutil" <<SCUTIL
#!/bin/sh
cat > "$T/scutil-in"
SCUTIL
chmod +x "$T/bin/"*

CICI_CONFIG="$T/cici.conf" CICI_STATE_DIR="$T/state" CICI_VPNC_SCRIPT="$T/bin/stock"
source "$ROOT/cici"

passed=0 failed=0
check() {  # <name> <expected> <actual>
    if [[ "$2" == "$3" ]]; then print -r -- "  ok   $1"; (( passed += 1 ))
    else print -r -- "  FAIL $1: expected [$2], got [$3]"; (( failed += 1 )); fi
}
config() { print -rl -- "address=vpn.example.com" "user=jane" "$@" > "$CICI_CONFIG"; load_config 2>/dev/null; }
run_wrapper() {  # <reason> [VAR=value ...]
    local reason="$1"; shift
    rm -f "$T/stock-env" "$T/scutil-in"
    env -i PATH="$T/bin:$PATH" reason="$reason" TUNDEV=utun9 INTERNAL_IP4_ADDRESS=10.9.0.2 \
        INTERNAL_IP4_DNS="10.9.0.53" CISCO_DEF_DOMAIN=example.com "$@" /bin/sh "$CICI_WRAPPER" 2>/dev/null
}
stock() { sed -n "s/^$1=//p" "$T/stock-env"; }

print "config"
config 'password="a\b$c`d=e"'
check "password is literal"      'a\b$c`d=e' "${cfg[password]}"
check "file made private"        600 "$(stat -f '%Lp' "$CICI_CONFIG")"
config 'routes=10.0.0.0/8 10.1.2.3'; check "valid routes accepted" 0 $?
config 'routes=0.0.0.0/0';           check "/0 rejected" 1 $?
config 'routes=300.1.1.1/8';         check "bad octet rejected" 1 $?
config "dns_domains=x';id;'";        check "shell characters in domains rejected" 1 $?

print "one-time code (RFC 6238 vectors)"
S=GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ
check "base32 secret"  287082   "$(print -r -- $S | totp_code 59)"
check "otpauth link"   94287082 "$(print -r -- "otpauth://totp/x?secret=$S&digits=8" | totp_code 59)"
check "invalid secret" ""       "$(print -r -- 'not!base32' | totp_code 59 2>/dev/null)"

print "credentials"
config 'password=p\n%s' 'totp_cmd=echo 123 456'
get_credentials
check "password then code" 'p\n%s'$'\n''123456' "$creds"
config 'password=pw' 'otp=no'; get_credentials
check "otp=no sends only the password" pw "$creds"

print "routes"
config 'routes=10.0.0.0/8 172.16.0.0/12 192.0.2.7'
write_wrapper routes; run_wrapper connect
check "three networks" 3               "$(stock CISCO_SPLIT_INC)"
check "/12 mask"       255.240.0.0     "$(stock CISCO_SPLIT_INC_1_MASK)"
check "host mask"      255.255.255.255 "$(stock CISCO_SPLIT_INC_2_MASK)"
config
write_wrapper gateway; run_wrapper connect CISCO_SPLIT_INC=2
check "gateway list kept" 2 "$(stock CISCO_SPLIT_INC)"
write_wrapper full; run_wrapper connect CISCO_SPLIT_INC=2
check "--full drops the gateway list" "" "$(stock CISCO_SPLIT_INC)"

print "dns"
config 'dns_domains=corp.example.com'
write_wrapper gateway; run_wrapper connect
check "hidden from the stock script" "" "$(stock INTERNAL_IP4_DNS)"
check "scoped to VPN domains" 1 "$(grep -c 'SupplementalMatchDomains \* example.com corp.example.com$' "$T/scutil-in")"
run_wrapper disconnect
check "removed on disconnect" 1 "$(grep -c 'remove State:/Network/Service/utun9/DNS' "$T/scutil-in")"
config 'dns=none'
write_wrapper gateway; run_wrapper connect
check "dns=none changes nothing" no "$([[ -e "$T/scutil-in" ]] && print yes || print no)"

print "\n$passed passed, $failed failed"
(( failed == 0 ))
