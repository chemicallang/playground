#!/usr/bin/env bash
# Prune old Chemical runtime images on the playground host.
#
# Runs ON the host (piped over SSH by .github/workflows/prune-images.yml).
# Environment:
#   KEEP            space separated image references to keep
#                   (e.g. "v0.6.8-ubuntu v0.6.8-tcc-ubuntu v0.6.7-ubuntu")
#   DRY_RUN         "true" to only report, anything else removes
#   PRUNE_DANGLING  "true" to also prune dangling images
#
# Images used by a running container are never removed. Removal is by image
# ID, and an image is kept if ANY of its tags is in KEEP.

set -uo pipefail

DOCKER=(sudo -n docker)
KEEP="${KEEP:-}"
DRY_RUN="${DRY_RUN:-false}"
PRUNE_DANGLING="${PRUNE_DANGLING:-true}"

if [ -z "${KEEP// /}" ] && [ "$DRY_RUN" != "true" ]; then
    echo "refusing to prune: KEEP is empty (would remove every image)" >&2
    exit 1
fi

human_bytes() {
    awk -v b="${1:-0}" 'BEGIN{split("B KiB MiB GiB TiB",u," ");i=1;while(b>=1024&&i<5){b/=1024;i++};printf "%.1f %s",b,u[i]}'
}

echo "=============================================================="
echo " Docker image prune on $(hostname)"
echo " Keep : ${KEEP:-<none>}"
echo " Mode : $([ "$DRY_RUN" = "true" ] && echo 'DRY RUN' || echo 'REMOVE')"
echo "=============================================================="
echo
echo "--- Disk before ---"
df -h / | sed -n '1,2p'
used_before="$(df -B1 / | awk 'NR==2{print $3}')"
avail_before="$(df -B1 / | awk 'NR==2{print $4}')"
echo
echo "--- Docker usage before ---"
"${DOCKER[@]}" system df
echo
echo "--- Images before ---"
"${DOCKER[@]}" images --format '{{.Repository}}:{{.Tag}}  {{.ID}}  {{.Size}}' | sort
echo

# Image IDs referenced by running containers.
in_use="$("${DOCKER[@]}" ps -q | xargs -r "${DOCKER[@]}" inspect --format '{{.Image}}' 2>/dev/null | sort -u)"

keep_match() {
    local tag="$1" k
    for k in $KEEP; do
        [ "$tag" = "$k" ] && return 0
        # KEEP entries may be bare tags ("v0.6.8-ubuntu") or full refs.
        case "$tag" in *":$k") return 0 ;; esac
    done
    return 1
}

in_use_match() {
    local id="$1" u
    for u in $in_use; do [ "$id" = "$u" ] && return 0; done
    return 1
}

removable=()
removable_bytes=0
for id in $("${DOCKER[@]}" images --format '{{.ID}}' | sort -u); do
    tags="$("${DOCKER[@]}" inspect --format '{{range .RepoTags}}{{.}} {{end}}' "$id" 2>/dev/null)"
    if [ -z "${tags// /}" ]; then
        echo "skip (dangling)  $id"
        continue
    fi
    if in_use_match "$id"; then
        echo "keep (in use)    $id  $tags"
        continue
    fi
    keep_this=false
    for t in $tags; do keep_match "$t" && keep_this=true; done
    if [ "$keep_this" = "true" ]; then
        echo "keep (supported) $id  $tags"
        continue
    fi
    size="$("${DOCKER[@]}" inspect --format '{{.Size}}' "$id" 2>/dev/null || echo 0)"
    removable+=("$id")
    removable_bytes=$((removable_bytes + size))
    echo "remove           $id  $tags  $(human_bytes "$size")"
done

echo
echo "Planned: ${#removable[@]} image(s), $(human_bytes "$removable_bytes") of image data"

if [ "$DRY_RUN" = "true" ]; then
    echo "[dry-run] nothing removed"
else
    removed=0
    for id in "${removable[@]}"; do
        if "${DOCKER[@]}" rmi "$id" >/dev/null 2>&1; then
            removed=$((removed + 1))
            echo "removed $id"
        else
            echo "FAILED to remove $id (in use or has dependent image)"
        fi
    done
    if [ "$PRUNE_DANGLING" = "true" ]; then
        echo
        echo "--- Pruning dangling images ---"
        "${DOCKER[@]}" image prune -f
    fi
fi

echo
echo "--- Docker usage after ---"
"${DOCKER[@]}" system df
echo
echo "--- Disk after ---"
df -h / | sed -n '1,2p'
used_after="$(df -B1 / | awk 'NR==2{print $3}')"
avail_after="$(df -B1 / | awk 'NR==2{print $4}')"
freed=$((used_before - used_after))
[ "$freed" -lt 0 ] && freed=0

removed_count=0
[ "$DRY_RUN" = "true" ] || removed_count="${removed:-0}"

echo
echo "=== PRUNE SUMMARY (machine readable) ==="
echo "mode: $([ "$DRY_RUN" = "true" ] && echo dry-run || echo remove)"
echo "images_planned: ${#removable[@]}"
echo "images_removed: $removed_count"
echo "image_bytes_planned: $removable_bytes"
echo "image_bytes_planned_human: $(human_bytes "$removable_bytes")"
echo "disk_freed_bytes: $freed"
echo "disk_freed_human: $(human_bytes "$freed")"
echo "disk_used_before_bytes: $used_before"
echo "disk_used_after_bytes: $used_after"
echo "disk_available_before_bytes: $avail_before"
echo "disk_available_after_bytes: $avail_after"
echo "=== END SUMMARY ==="
