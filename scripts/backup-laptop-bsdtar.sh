#!/bin/bash
exclude_file="$(dirname "$(readlink -f "$0")")/backup-laptop-bsdtar-excludes.txt"

# shellcheck disable=SC2043
for i in /mnt/archive; do
  if [[ -d $i/backup/$HOSTNAME/bsdtar ]]; then
    echo "#### $(date +%T) bsdtar ${i} starting ######################################"
    logfile="/tmp/.bsdtar-$(basename $i).log"
    backupfile="$i/backup/$HOSTNAME/bsdtar/current.tar.zst"
    sudo touch "$backupfile"
    sudo mv "$backupfile" "$i/backup/$HOSTNAME/bsdtar/last.tar.zst"
    sudo bsdtar \
      --exclude-from="$exclude_file" \
      --options zstd:threads=0 \
      --acls --xattrs -cpaf "$backupfile" / | tee -a "$logfile"
    echo "#### $(date +%T) bsdtar ${i} verifying ######################################"
    if sudo bsdtar -tf "$backupfile" >/dev/null; then
      echo "#### $(date +%T) bsdtar ${i} verified ######################################"
    else
      echo "#### $(date +%T) bsdtar ${i} verification FAILED ######################################"
    fi
  else
    echo "#### $(date +%T) bsdtar ${i} is unavailabe ######################################"
  fi
done
