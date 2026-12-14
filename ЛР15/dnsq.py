"""Мінімальний аналог dig (Windows-утиліти не підтримують тип CAA):
python dnsq.py <ім'я> <тип> @<сервер> [+dnssec]  -> вивід у стилі dig.
Для запису у raw: python dnsq.py --batch"""
import sys, socket, time, random, pathlib, datetime
import dns.message, dns.flags, dns.rcode, dns.rdatatype, dns.rdataclass

HERE = pathlib.Path(__file__).resolve().parent


def dig(name, rtype, server, dnssec=False):
    q = dns.message.make_query(name, rtype, want_dnssec=dnssec, use_edns=0, payload=1232)
    q.id = random.randint(0, 0xFFFF)
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.settimeout(3); s.connect((server, 53))
    t0 = time.perf_counter(); s.send(q.to_wire()); data = s.recv(4096); dt = (time.perf_counter() - t0) * 1000
    sport = s.getsockname()[1]; s.close()
    r = dns.message.from_wire(data)
    fl = " ".join(f.lower() for f in dns.flags.to_text(r.flags).split())
    cnt = lambda sec: sum(len(x) for x in sec)
    L = [f"; <<>> dnsq.py (Python/dnspython) <<>> {name} {rtype} @{server}" + (" +dnssec" if dnssec else ""),
         ";; Got answer:",
         f";; ->>HEADER<<- opcode: QUERY, status: {dns.rcode.to_text(r.rcode())}, id: {r.id}",
         f";; flags: {fl}; QUERY: {len(r.question)}, ANSWER: {cnt(r.answer)}, AUTHORITY: {cnt(r.authority)}, ADDITIONAL: {cnt(r.additional) + 1}",
         "", ";; QUESTION SECTION:", f";{name}.\t\tIN\t{rtype}"]
    for title, sec in (("ANSWER", r.answer), ("AUTHORITY", r.authority)):
        if sec:
            L += ["", f";; {title} SECTION:"]
            for rr in sec:
                for x in rr:
                    t = str(x)
                    if len(t) > 70:
                        t = t[:67] + "..."
                    L.append(f"{str(rr.name):<14}{rr.ttl:<7}IN  {dns.rdatatype.to_text(rr.rdtype):<6}{t}")
    L += ["", f";; Query time: {dt:.0f} msec", f";; SERVER: {server}#53(UDP), source port {sport}",
          f";; WHEN: {datetime.datetime.now():%a %b %d %H:%M:%S %Y}", f";; MSG SIZE  rcvd: {len(data)}"]
    return "\n".join(L)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    if sys.argv[1:] == ["--batch"]:
        for d in ("ubuntu.com", "nasa.gov", "knu.ua"):
            for i, s in ((1, "208.67.222.222"), (2, "1.0.0.1")):
                out = dig(d, "CAA", s)
                (HERE / "raw" / f"dig_{d.split('.')[0]}_CAA_{i}.txt").write_text(
                    f"#CMD python dnsq.py {d} CAA @{s}\n#TIME {datetime.datetime.now():%Y-%m-%d %H:%M:%S}\n" + out + "\n", encoding="utf-8")
                print(out, "\n")
    else:
        name, rtype, srv = sys.argv[1], sys.argv[2], sys.argv[3].lstrip("@")
        print(dig(name, rtype, srv, "+dnssec" in sys.argv))
