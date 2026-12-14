# ЛР04 — отримання РЕАЛЬНИХ виводів Linux у Docker (варіант 16, G = 88).
# Запуск: powershell -ExecutionPolicy Bypass -File docker_lab.ps1
# Результати пишуться у raw\*.txt (їх можна вставити у build.py замість реконструйованих).
# Примітка: у Docker інтерфейс називається eth0 (не enp0s3), а шлюз 206.88.16.14 — це міст Docker на хості.
$ErrorActionPreference = "Continue"
$raw = Join-Path $PSScriptRoot "raw"; New-Item -ItemType Directory -Force $raw | Out-Null
docker network create --driver bridge --subnet 206.88.16.0/28 --gateway 206.88.16.14 lan-88-16
$hosts = @(
  @{n="WS-88-16-1"; img="mageia:9";      ip="206.88.16.1"; inst="dnf -y install iproute2 iputils net-tools hostname"},
  @{n="WS-88-16-2"; img="debian:12";     ip="206.88.16.2"; inst="apt-get update -qq && apt-get install -y -qq iproute2 iputils-ping net-tools"},
  @{n="WS-88-16-3"; img="rockylinux:9";  ip="206.88.16.3"; inst="dnf -y install iproute iputils net-tools hostname"}
)
foreach ($h in $hosts) {
  docker run -d --name $h.n --hostname $h.n --network lan-88-16 --ip $h.ip --cap-add NET_ADMIN `
    --dns 206.88.16.14 --dns 156.154.70.1 --dns 156.154.71.1 $h.img sleep infinity
  docker exec $h.n sh -c $h.inst | Out-Null
}
foreach ($h in $hosts) {
  $f = Join-Path $raw ("{0}.txt" -f $h.n)
  $cmd = "cat /etc/os-release | head -2; echo; hostname; echo; ip addr show eth0; echo; ip route show; echo; " +
         "cat /etc/resolv.conf; echo; ip -br addr; echo; ifconfig eth0; route -n; " +
         "for ip in 206.88.16.1 206.88.16.2 206.88.16.3 206.88.16.14; do ping -c 4 `$ip; done; ip neigh show"
  docker exec $h.n sh -c $cmd *> $f
  # демонстрація помилки префікса /29 (завдання 3–4)
  docker exec $h.n sh -c "ip addr del $($h.ip)/28 dev eth0; ip addr add $($h.ip)/29 dev eth0; ip route add default via 206.88.16.14; ping -c 2 206.88.16.13; ip addr del $($h.ip)/29 dev eth0; ip addr add $($h.ip)/28 brd + dev eth0; ip route add default via 206.88.16.14; ip route" *>> $f
}
# прибирання
foreach ($h in $hosts) { docker rm -f $h.n | Out-Null }
docker network rm lan-88-16
Write-Host "Готово. Виводи: $raw"
