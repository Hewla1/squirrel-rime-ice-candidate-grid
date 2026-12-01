#!/usr/bin/env bash
# Build the candidate-grid prototype in a new directory. Never install it.
set -Eeuo pipefail

readonly BASE_COMMIT='5304e300cf5c57eb25b0541440aaf3c9921168b6'
readonly UPSTREAM_URL='https://github.com/rime/squirrel.git'
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
patch_file="${script_dir}/candidate-grid.patch"

if [[ "$(uname -s)" != Darwin ]]; then
  printf '%s\n' 'This script requires macOS and the full Xcode application.' >&2
  exit 1
fi

if [[ ! -s "${patch_file}" ]]; then
  printf '%s\n' 'Missing candidate-grid.patch. Keep it beside this script.' >&2
  exit 1
fi

for command_name in git xcodebuild xcode-select xcrun make curl tar openssl shasum; do
  if ! command -v "${command_name}" >/dev/null 2>&1; then
    printf 'Required command not found: %s\n' "${command_name}" >&2
    exit 1
  fi
done

# Prefer a standard full Xcode installation for this process when the system
# still points at Command Line Tools. Honor an explicitly supplied selection.
if [[ -z "${DEVELOPER_DIR:-}" ]]; then
  selected_developer_dir=$(xcode-select -p 2>/dev/null || true)
  case "${selected_developer_dir}" in
    ''|*/CommandLineTools)
      if [[ -x /Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild ]]; then
        export DEVELOPER_DIR='/Applications/Xcode.app/Contents/Developer'
      fi
      ;;
  esac
fi

if ! xcode_version=$(xcodebuild -version 2>&1); then
  printf '%s\n' "${xcode_version}" >&2
  printf '%s\n' 'A full Xcode installation must be installed and opened once to finish setup.' >&2
  printf '%s\n' 'For macOS 27.2.1, install Xcode 27.2, then retry with:' >&2
  printf '%s\n' 'env DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer" bash ./build-on-mac.sh' >&2
  exit 1
fi
xcode_first_line=${xcode_version%%$'\n'*}
xcode_version_pattern='^Xcode[[:space:]]+([0-9]+)(\.([0-9]+))?(\.[0-9]+)?([[:space:]].*)?$'
if [[ "${xcode_first_line}" =~ ${xcode_version_pattern} ]]; then
  xcode_major=$((10#${BASH_REMATCH[1]}))
  xcode_minor=${BASH_REMATCH[3]:-0}
  xcode_minor=$((10#${xcode_minor}))
else
  printf 'Cannot identify the selected Xcode version: %s\n' "${xcode_first_line}" >&2
  exit 1
fi
if ! (( (xcode_major == 26 && xcode_minor >= 5) || xcode_major == 27 )); then
  printf 'This build script accepts Xcode 26.x from 26.5 onward, or Xcode 27.x; selected: %s\n' "${xcode_first_line}" >&2
  printf '%s\n' 'For macOS 27.2.1, use Xcode 27.2. Other major versions need separate verification.' >&2
  exit 1
fi
if [[ "${xcode_first_line}" != 'Xcode 26.5' && "${xcode_first_line}" != 'Xcode 26.5.'* ]]; then
  printf '%s\n' 'The upstream baseline used Xcode 26.5. This toolchain is permitted for a local build attempt; compilation and runtime compatibility are not yet verified.'
fi

if ! xcrun --sdk macosx --find swiftc >/dev/null ||
   ! macos_sdk_version=$(xcrun --sdk macosx --show-sdk-version) ||
   ! macos_sdk_path=$(xcrun --sdk macosx --show-sdk-path); then
  printf '%s\n' 'The selected Xcode is missing a usable macOS SDK or Swift compiler. Open Xcode and finish its required component setup.' >&2
  exit 1
fi
if [[ ! -d "${macos_sdk_path}" ]]; then
  printf 'The selected macOS SDK directory does not exist: %s\n' "${macos_sdk_path}" >&2
  exit 1
fi
macos_sdk_major=${macos_sdk_version%%.*}
if [[ ! "${macos_sdk_major}" =~ ^[0-9]+$ ]] || (( 10#${macos_sdk_major} < 26 )); then
  printf 'This source requires the macOS 26 SDK or newer; selected SDK: %s\n' "${macos_sdk_version}" >&2
  exit 1
fi

work_dir=$(mktemp -d "${script_dir}/squirrel-build.XXXXXX")
source_dir="${work_dir}/squirrel"
build_log="${work_dir}/build.log"

trap 'printf "Build stopped. Files were retained in: %s\nLog: %s\n" "${work_dir}" "${build_log}" >&2' ERR

# Signing/publication credentials inherited from an unrelated shell session must
# not cause the upstream package target to submit this prototype to Apple.
unset DEV_ID
unset no_download
# Build the app for this Mac; the upstream prebuilt dependencies may remain universal.
grid_build_arch=$(uname -m)
if [[ "$(sysctl -n hw.optional.arm64 2>/dev/null || true)" == '1' ]]; then
  grid_build_arch='arm64'
fi
case "${grid_build_arch}" in
  arm64|x86_64) ;;
  *) printf 'Unsupported Mac architecture: %s\n' "${grid_build_arch}" >&2; exit 1 ;;
esac
export ARCHS="${grid_build_arch}"
unset BUILD_UNIVERSAL
export SQUIRREL_BUNDLED_RECIPES='
  lotem/rime-octagram-data
  lotem/rime-octagram-data@hant
'

printf 'Build directory: %s\n' "${work_dir}"
printf '%s\n' 'This will download sources/dependencies and produce a local app/package. It will not install or launch the input method.'

{
  printf 'Xcode: %s\nBase commit: %s\n' "${xcode_first_line}" "${BASE_COMMIT}"
  printf 'macOS SDK: %s\nApp architecture: %s\n' "${macos_sdk_version}" "${ARCHS}"
  shasum -a 256 "${patch_file}"

  git init "${source_dir}"
  git -C "${source_dir}" remote add origin "${UPSTREAM_URL}"
  git -C "${source_dir}" fetch --depth 1 origin "${BASE_COMMIT}"
  git -C "${source_dir}" checkout --detach FETCH_HEAD
  actual_commit=$(git -C "${source_dir}" rev-parse HEAD)
  [[ "${actual_commit}" == "${BASE_COMMIT}" ]]
  git -C "${source_dir}" submodule update --init --recursive

  git -C "${source_dir}" apply --check "${patch_file}"
  git -C "${source_dir}" apply "${patch_file}"
  git -C "${source_dir}" diff --check

  cd "${source_dir}"
  bash tests/run-grid-state-tests.sh
  # The upstream shortcut downloads pinned librime/Sparkle release artifacts;
  # it stages data only inside this checkout, not in ~/Library/Rime.
  bash ./action-install.sh
  make package

  test -d build/Build/Products/Release/Squirrel.app
  test -s package/Squirrel.pkg
  printf '\nBuilt app: %s\nBuilt package: %s\n' \
    "${source_dir}/build/Build/Products/Release/Squirrel.app" \
    "${source_dir}/package/Squirrel.pkg"
  printf '%s\n' 'The package has not been Developer ID signed or notarized by this script.'
  printf '%s\n' 'Review README.zh-CN.md before any manual installation. No installed app or Rime configuration has been changed.'
} 2>&1 | tee "${build_log}"

trap - ERR
