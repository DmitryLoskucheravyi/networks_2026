"""Перевірочний розрахунок ЛР01 (варіант 16) модулем ipaddress.
Запуск: python calc_lr01.py"""
import ipaddress as ia

MACS = ["000C41A145E2", "01000CCCCCCC", "FFFFFFFFFFFF"]
IPS = ["10.174.1.55", "130.12.5.134", "192.255.1.1"]
NETS = {"A": 31, "B": 987}


def cls_prefix(ip):
    o = int(ip.split(".")[0])
    return ("A", 8) if o < 128 else ("B", 16) if o < 192 else ("C", 24) if o < 224 else ("D/E", None)


print("== MAC ==")
for m in MACS:
    b0 = int(m[:2], 16)
    ig, ul = b0 & 1, (b0 >> 1) & 1
    kind = "broadcast" if m == "F" * 12 else ("multicast" if ig else "unicast")
    print(f"{m}  octet1={b0:08b}  I/G={ig} U/L={ul}  -> {kind}")

print("\n== IPv4 (classful) ==")
for a in IPS:
    c, p = cls_prefix(a)
    n = ia.ip_network(f"{a}/{p}", strict=False)
    host = ia.ip_address(int(ia.ip_address(a)) & int(n.hostmask))
    print(f"{a:<14} class {c} /{p} mask {n.netmask} inv {n.hostmask}")
    print(f"   net {n.network_address}  host {host}  min {n.network_address + 1}"
          f"  max {n.broadcast_address - 1}")
    print(f"   bcast {n.broadcast_address}  hosts {n.num_addresses - 2}"
          f"  private={ia.ip_address(a).is_private}")

print("\n== Networks A/B ==")
for name, k in NETS.items():
    x = k + 2 - 1
    for c, p in (("C", 24), ("B", 16), ("A", 8)):
        if x <= 2 ** (32 - p) - 1:
            break
    tot = 2 ** (32 - p) - 2
    print(f"{name}: K={k} X={x} -> class {c} /{p}  hosts {tot}  used {k}  free {tot - k}")
    print(f"   use {k / tot * 100:.2f}%  free {100 - k / tot * 100:.2f}%")
