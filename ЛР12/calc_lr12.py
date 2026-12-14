"""Перевірочний розрахунок ЛР12 (варіант 16) модулем ipaddress. Запуск: python calc_lr12.py"""
import ipaddress as ia


def cls(a):
    o = int(a.split(".")[0])
    return 8 if o < 128 else 16 if o < 192 else 24


print("1) 122.0.0.0 255.255.128.0")
n = ia.ip_network("122.0.0.0/8"); s = list(n.subnets(new_prefix=17))
print(f"   subnets {len(s)}  hosts {s[0].num_addresses - 2}")

print("2) 166.73.0.0 / 131072 subnets: need S =", (131072 - 1).bit_length(), "> 32-16-2 =", 32 - 16 - 2,
      "-> IMPOSSIBLE")
s = list(ia.ip_network("166.73.0.0/16").subnets(new_prefix=30))
print(f"   max: {len(s)} subnets /30, hosts 2, total {len(s) * 2}")

print("3) 217.92.25.0 / 43 hosts")
h = (43 + 1).bit_length(); p = 32 - h
s = list(ia.ip_network("217.92.25.0/24").subnets(new_prefix=p))
print(f"   /{p} {s[0].netmask} subnets {len(s)} hosts {2 ** h - 2} total {len(s) * (2 ** h - 2)}")

print("4) 178.0.0.0 CIDR 254.0.0.0, subnet 255.0.0.0")
c = ia.ip_network("178.0.0.0/254.0.0.0"); s = list(c.subnets(new_prefix=8))
print(f"   C=/{c.prefixlen} P=/8 subnets {[str(x) for x in s]} hosts {s[0].num_addresses - 2}"
      f" total {len(s) * (s[0].num_addresses - 2)}")

print("5) 170.40.0.0 / 5509 hosts")
h = (5509 + 1).bit_length(); p = 32 - h
for x in ia.ip_network("170.40.0.0/16").subnets(new_prefix=p):
    print(f"   {str(x):<16} {x.network_address + 1} - {x.broadcast_address - 1}  bc {x.broadcast_address}")

print("6) >=200 subnets, 1993 hosts (classful)")
S = (200 - 1).bit_length(); H = (1993 + 1).bit_length()
print(f"   S>={S} H={H}; N=8 -> S={32 - 8 - H} P={32 - H}; N=16 -> {16 + S + H}>32")
print("7) >=12 subnets, 573 hosts (classless)")
S = (12 - 1).bit_length(); H = (573 + 1).bit_length()
print(f"   S={S} H={H} C={32 - S - H} P={32 - H}")
print("8) aggregation")
nets = [ia.ip_network(x) for x in ("15.91.64.0/19", "15.91.160.0/19", "15.91.192.0/19", "15.91.224.0/19")]
agg = nets[0]
while not all(x.subnet_of(agg) for x in nets):
    agg = agg.supernet()
print("   ", agg)
print("9) 64.204.74.5 / .13 / .21")
for p in range(24, 31):
    A, B, C = (ia.ip_interface(f"64.204.74.{k}/{p}").network for k in (5, 13, 21))
    print(f"   /{p}: A~B {A == B}  A~C {A == C}")
