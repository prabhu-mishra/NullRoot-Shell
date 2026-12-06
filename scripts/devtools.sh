#!/usr/bin/env bash
# NullRoot-Shell developer tools: which are installed, and the command that installs one.
#   devtools.sh status          JSON {id: true|false}
#   devtools.sh cmd <id>        shell command for a terminal (sudo asks there)
set -u
declare -A CHECK=( [node]=node [pnpm]=pnpm [python]=uv [rust]=cargo [go]=go [java]=java [ruby]=ruby
                   [php]=php [docker]=docker [postgres]=psql [mariadb]=mariadb [valkey]=valkey-server )
cmd() {
    p="sudo pacman -S --needed"
    case "$1" in
        node) echo "$p nodejs npm" ;;
        pnpm) echo "$p pnpm" ;;
        python) echo "$p python python-pip uv" ;;
        rust) echo "$p rustup && rustup default stable" ;;
        go) echo "$p go gopls" ;;
        java) echo "$p jdk-openjdk" ;;
        ruby) echo "$p ruby" ;;
        php) echo "$p php composer" ;;
        docker) echo "$p docker docker-compose docker-buildx && sudo systemctl enable --now docker.socket && sudo usermod -aG docker \$USER && echo 'Log out and in once to use docker without sudo.'" ;;
        postgres) echo "$p postgresql && sudo -iu postgres initdb -D /var/lib/postgres/data && sudo systemctl enable --now postgresql" ;;
        mariadb) echo "$p mariadb && sudo mariadb-install-db --user=mysql --basedir=/usr --datadir=/var/lib/mysql && sudo systemctl enable --now mariadb" ;;
        valkey) echo "$p valkey && sudo systemctl enable --now valkey" ;;
        *) exit 1 ;;
    esac
}
case "${1:-}" in
    status)
        out=""; for k in "${!CHECK[@]}"; do v=false; command -v "${CHECK[$k]}" >/dev/null && v=true; out="$out\"$k\":$v,"; done
        echo "{${out%,}}" ;;
    cmd) cmd "${2:-}" ;;
    *) sed -n '2,4p' "$0" ;;
esac
