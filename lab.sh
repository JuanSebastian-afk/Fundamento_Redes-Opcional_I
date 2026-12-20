#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
if [[ ${1:-} == build ]]; then
  docker build -t fundamentos-redes:1 .
  exit
fi
n=${1:-}
action=${2:-}
if [[ ! $n =~ ^(0[1-9]|10)$ ]] || [[ -z $action ]]; then
  echo "Uso: sudo bash lab.sh build"
  echo "     sudo bash lab.sh 01 {deploy|test|fix|inspect|destroy|graph}"
  echo "     Añade -fixed a deploy, inspect, graph o destroy para la versión corregida."
  exit 2
fi
topos=(p"$n"_*.clab.yml)
[[ ${#topos[@]} == 1 && -f ${topos[0]} ]] || { echo "No se encontró exactamente una topología"; exit 2; }
topo=${topos[0]}
if [[ "$action" == *-fixed ]]; then
  action=${action%-fixed}
  topo="corregidos/$topo"
fi
dx() { local node=$1; shift; docker exec "clab-p${n}-${node}" "$@"; }
try() { printf '\n--- %s: %s ---\n' "$1" "${*:2}"; dx "$@" || echo "(Sin respuesta / comando no exitoso)"; }
pingto() { try "$1" ping -c 2 -W 1 "$2"; }
showip() { try "$1" ip -br -4 addr show; }
changeip() {
  dx "$1" sh -c "ip -4 addr flush dev eth1 && ip -4 addr add '$2' dev eth1"
}
accessvlan() {
  local port=$1 old=$2 new=$3
  dx sw sh -c "bridge vlan del dev '$port' vid '$old' 2>/dev/null || true; bridge vlan add dev '$port' vid '$new' pvid untagged"
}
dhcp() {
  try "$1" udhcpc -n -q -t 3 -T 2 -i eth1 -s /usr/local/bin/lab-udhcpc
  showip "$1"
}
case "$action" in
  deploy) containerlab deploy -t "$topo" ;;
  destroy) containerlab destroy -t "$topo" --cleanup ;;
  inspect) containerlab inspect -t "$topo" ;;
  graph) containerlab graph -t "$topo" ;;
  test)
    case "$n" in
      01)
        showip pc1; showip pc2; showip pc3
        pingto pc1 192.168.10.20
        pingto pc2 192.168.20.30
        pingto pc1 192.168.10.30 ;;
      02|03)
        dhcp pcadmin; dhcp pclab
        try dhcp cat /tmp/dhcp.log ;;
      04)
        showip pc2; showip pc3
        pingto pc1 192.168.25.20
        pingto pc1 192.168.25.30
        try pc1 ip neigh show dev eth1 ;;
      05)
        pingto cliente 192.168.70.20
        try cliente curl -I --connect-timeout 2 --max-time 4 http://192.168.70.20
        try cliente curl -k --connect-timeout 2 --max-time 4 -o /dev/null -w 'HTTPS: %{http_code}\n' https://192.168.70.20 ;;
      06)
        try sw bridge vlan show
        pingto admin1 192.168.10.12
        pingto lab1 192.168.20.12
        pingto admin1 192.168.20.11
        try r sysctl net.ipv4.ip_forward ;;
      07|09)
        try sw bridge vlan show
        pingto pc1 192.168.10.20 ;;
      08)
        try sw bridge vlan show
        pingto pc1 192.168.50.12
        try pc1 ip neigh show dev eth1 ;;
      10)
        try ra ip -4 route show
        try rb ip -4 route show
        pingto pca 192.168.1.1
        pingto pca 192.168.2.10
        pingto pcb 192.168.1.10 ;;
    esac ;;
  fix)
    case "$n" in
      01) changeip pc2 192.168.10.20/24; changeip pc3 192.168.10.30/24 ;;
      02|03)
        # Activar relay solo si aún no se ha iniciado.
        dx r sh -c 'if [ ! -s /tmp/relay.pid ] || ! kill -0 "$(cat /tmp/relay.pid)" 2>/dev/null; then dnsmasq --port=0 --no-resolv --user=root --dhcp-relay=192.168.20.1,192.168.10.10,eth1.10 --log-dhcp --log-facility=/tmp/relay.log --pid-file=/tmp/relay.pid; fi' ;;
      04)
        changeip pc3 192.168.25.30/24
        dx pc1 ip neigh flush dev eth1 ;;
      05)
        # http.server se activa en puerto 80. HTTPS continúa independiente.
        dx servidor sh -c 'if [ ! -s /tmp/http.pid ] || ! kill -0 "$(cat /tmp/http.pid)" 2>/dev/null; then mkdir -p /tmp/web; printf "HTTP operativo - Fundamentos de Redes\n" >/tmp/web/index.html; nohup python3 -m http.server 80 --bind 192.168.70.20 --directory /tmp/web </dev/null >/tmp/http.log 2>&1 & echo $! >/tmp/http.pid; fi'
        sleep 1 ;;
      06)
        accessvlan eth4 10 20
        dx r sysctl -w net.ipv4.ip_forward=1 ;;
      07|09) accessvlan eth2 10 20; dx pc1 ip neigh flush dev eth1 ;;
      08) accessvlan eth2 20 10; dx pc1 ip neigh flush dev eth1 ;;
      10)
        dx ra ip route replace 192.168.2.0/24 via 10.0.0.2 dev eth2
        dx rb ip route replace 192.168.1.0/24 via 10.0.0.1 dev eth2 ;;
    esac
    echo "Corrección aplicada. Ejecuta: sudo bash lab.sh $n test" ;;
  *) echo "Acción desconocida: $action"; exit 2 ;;
esac
