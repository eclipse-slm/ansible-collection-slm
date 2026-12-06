#!/usr/bin/env bash
# Compares the pins of the images of eclipse-slm/slm-stack in roles/env/defaults/main.yml with the versions that
# slm-stack builds (the first FROM line of each Dockerfile there) and fails if they differ.
# With --update it changes every differing pin to the version of slm-stack instead, provided the image has already been
# published on ghcr.io; it fails only if a differing image is not published (yet).
#
#   tools/check-stack-versions.sh [--update] [ref of slm-stack, default main]
set -euo pipefail
cd "$(dirname "$0")/.."

update=false
if [[ "${1:-}" == "--update" ]]; then update=true; shift; fi
ref="${1:-main}"
defaults=roles/env/defaults/main.yml
registry="ghcr.io/eclipse-slm/slm-stack"
status=0

printf '%-12s %-14s %-14s %s\n' image collection slm-stack result
for image in $(grep -oE "${registry}/[a-z0-9-]+:" "$defaults" | sed -E "s#${registry}/(.*):#\1#" | sort -u); do
  pinned=$(grep -oE "${registry}/${image}:[^\"' ]+" "$defaults" | sed -E "s#.*:##" | sort -u)
  if [[ $(wc -l <<<"$pinned") -ne 1 ]]; then
    echo "${image}: the pins in ${defaults} differ from each other: $(tr '\n' ' ' <<<"$pinned")" >&2
    status=1
    continue
  fi
  from=$(curl -fsS "https://raw.githubusercontent.com/eclipse-slm/slm-stack/${ref}/${image}/Dockerfile" | grep -m1 -E '^FROM[[:space:]]' | awk '{print $2}')
  built="${from##*:}"
  if [[ "$pinned" == "$built" ]]; then
    result=ok
  elif [[ "$update" == "true" ]] && docker manifest inspect "${registry}/${image}:${built}" >/dev/null 2>&1; then
    sed -i "s#${registry}/${image}:${pinned}#${registry}/${image}:${built}#g" "$defaults"
    result=UPDATED
  elif [[ "$update" == "true" ]]; then
    result="NOT PUBLISHED (${registry}/${image}:${built})"
    status=1
  else
    result=DIFFERENT
    status=1
  fi
  printf '%-12s %-14s %-14s %s\n' "$image" "$pinned" "$built" "$result"
done

if [[ $status -ne 0 && "$update" == "true" ]]; then
  echo >&2
  echo "slm-stack builds a version that is not published on ghcr.io (yet): check the Build workflow of slm-stack." >&2
elif [[ $status -ne 0 ]]; then
  echo >&2
  echo "The collection deploys another version than slm-stack builds. Change the pin in ${defaults} (and test the" >&2
  echo "installation), or the FROM line in slm-stack." >&2
fi
exit $status
