"""Перевірочний розрахунок ЛР02 (варіант 16) модулем ipaddress. Запуск: python calc_lr02.py"""
import ipaddress as ia

HOSTS = [("A-1", "206.157.15.1/16"), ("B-1", "130.12.5.134/28")]
NETS = [("A", 125, "206.88.16.0"), ("B", 8191, "191.88.0.0")]

print("== Завдання 1 ==")
for name, s in HOSTS:
    i = ia.ip_interface(s)
    n = i.network
    host = ia.ip_address(int(i.ip) & int(n.hostmask))
    print(f"{name}: {s}  mask {n.netmask}  inv {n.hostmask}  net {n.network_address}  host {host}")
    print(f"     min {n.network_address + 1}  max {n.broadcast_address - 1}  bcast {n.broadcast_address}"
          f"  hosts {n.num_addresses - 2}")

print("\n== Завдання 2 ==")
for name, k, base in NETS:
    x = k + 2 - 1
    h = x.bit_length()
    n = ia.ip_network(f"{base}/{32 - h}")
    tot = n.num_addresses - 2
    print(f"{name}: K={k} X={x}={x:b}b H={h} -> {n} mask {n.netmask}")
    print(f"     min {n.network_address + 1}  max {n.broadcast_address - 1}  bcast {n.broadcast_address}"
          f"  hosts {tot}  use {k / tot * 100:.2f}%  free {(tot - k) / tot * 100:.2f}%")
