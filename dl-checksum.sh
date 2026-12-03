#!/usr/bin/env sh
set -e
MIRROR=https://github.com/rancher/rke/releases/download

DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT

dl()
{
    local ver=$1
    local lsums=$2
    local os=$3
    local arch=$4
    local dotexe=${5-}
    local platform="${os}-${arch}"

    # https://github.com/rancher/rke/releases/download/v1.6.0/rke_linux-amd64
    local file="rke_${platform}${dotexe}"
    local url="${MIRROR}/${ver}/${file}"
    local sum
    sum=$(awk -v f="$file" '{ n = $2; sub(/^[*]/, "", n); sub(/^.*\//, "", n); if (n == f) print $1 }' "$lsums")

    if ! printf '%s' "$sum" | grep -Eq '^[0-9a-f]{64}$';
    then
        echo "ERROR: no valid sha256 for ${file} in ${ver} sha256sum.txt" >&2
        exit 1
    fi

    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$sum"
}

dl_ver () {
    local ver=$1
    # https://github.com/rancher/rke/releases/download/v1.8.14/sha256sum.txt
    local url="${MIRROR}/${ver}/sha256sum.txt"
    local lsums="${DIR}/rke_${ver}_sha256sum.txt"

    curl -fsSL --proto '=https' --tlsv1.2 -o "$lsums" "$url"

    printf "  %s:\n" "$ver"
    dl "$ver" "$lsums" linux amd64
    dl "$ver" "$lsums" linux arm
    dl "$ver" "$lsums" linux arm64
    dl "$ver" "$lsums" darwin amd64
    dl "$ver" "$lsums" windows 386 .exe
    dl "$ver" "$lsums" windows amd64 .exe
}

for v in "${@:-v1.8.14}"
do
    dl_ver "$v"
done
