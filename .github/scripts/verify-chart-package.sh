#!/usr/bin/env bash
set -euo pipefail

# Assert that a packaged chart carries the release version in both metadata
# fields and defaults to the matching image tag. Packaging supplies the version
# through helm flags, so the source Chart.yaml is not evidence of the release.

package_file="${1:?usage: verify-chart-package.sh <chart-package.tgz> <version>}"
version="${2:?usage: verify-chart-package.sh <chart-package.tgz> <version>}"

if [ ! -f "${package_file}" ]; then
  echo "Chart package ${package_file} does not exist" >&2
  exit 1
fi

metadata="$(helm show chart "${package_file}")"
chart_version="$(printf '%s\n' "${metadata}" | awk '$1 == "version:" { print $2; exit }' | tr -d '"')"
chart_app_version="$(printf '%s\n' "${metadata}" | awk '$1 == "appVersion:" { print $2; exit }' | tr -d '"')"
repository="$(helm show values "${package_file}" | awk '$1 == "repository:" { print $2; exit }' | tr -d '"')"

if [ "${chart_version}" != "${version}" ] || [ "${chart_app_version}" != "${version}" ]; then
  echo "Packaged chart version (${chart_version}) and appVersion (${chart_app_version}) must both equal ${version}" >&2
  exit 1
fi

if [ -z "${repository}" ]; then
  echo "Could not read image.repository from ${package_file}" >&2
  exit 1
fi

if ! helm template readability-js-server "${package_file}" | grep -Fq "image: \"${repository}:${version}\""; then
  echo "Packaged chart does not default to ${repository}:${version}" >&2
  exit 1
fi

echo "Verified ${package_file}: version and appVersion are ${version}, default image is ${repository}:${version}"
