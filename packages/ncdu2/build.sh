TERMUX_PKG_HOMEPAGE=https://dev.yorhel.nl/ncdu
TERMUX_PKG_DESCRIPTION="Disk usage analyzer"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_LICENSE_FILE="LICENSES/MIT.txt"
TERMUX_PKG_MAINTAINER="Joshua Kahn <tom@termux.dev>"
TERMUX_PKG_VERSION="2.13.0"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/BratishkaErik/ncdu/releases/download/v${TERMUX_PKG_VERSION}/ncdu-${TERMUX_PKG_VERSION}-src.tar.gz"
TERMUX_PKG_SHA256=425cd86b1100ebd85c852f9f8a37aaa29a2bd81685ed0c7ff1ca6a7e95a95d7e
TERMUX_PKG_BREAKS="ncdu"
TERMUX_PKG_CONFLICTS="ncdu"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_VERSION_REGEXP='^v\K2\.\d+(\.\d+)?$'
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_NO_ELF_CLEANER=true
TERMUX_PKG_API_LEVEL=26

termux_step_post_get_source() {
	local f
	f=$(sed -nE "s|.*SPDX-FileCopyrightText.*: (.*)|\1|p" ChangeLog)
	sed \
		-e "s|<year> <copyright holders>|${f}|" \
		-i LICENSES/MIT.txt

	cp "${TERMUX_PKG_BUILDER_DIR}/stat_shim.c" src/stat_shim.c
}

termux_step_pre_configure() {
	termux_setup_zig
	termux_setup_zig_android

	# TODO broken zig cc for arm
	if [[ "${TERMUX_ARCH}" == "arm" ]]; then
		export ZIG_TARGET_NAME="arm-linux-musleabihf"
		unset CFLAGS CXXFLAGS CPPFLAGS LDFLAGS ZIG_LIBC
		return
	fi

	local ndk="${NDK}"
	local usr="${ndk}/toolchains/llvm/prebuilt/linux-x86_64/sysroot/usr"
	local crt="${usr}/lib/${TERMUX_HOST_PLATFORM}/${TERMUX_PKG_API_LEVEL}"

	local p="${TERMUX_PKG_BUILDER_DIR}/build.zig.diff"
	echo "Applying patch: $(basename "${p}")"
	sed \
		-e "s|@API_LEVEL@|${TERMUX_PKG_API_LEVEL}|g" \
		-e "s|@CFLAGS@|-I${usr}/include ${CFLAGS/march=armv7-a/mcpu=cortex-a8}|g" \
		-e "s|@CPPFLAGS@|${CPPFLAGS}|g" \
		-e "s|@LDFLAGS@|-L${crt} ${LDFLAGS}|g" \
		-e "s|@PREFIX@|${usr}|g" \
		-e "s|@TRIPLE@|${TERMUX_HOST_PLATFORM}|g" \
		"${p}" |
		patch --silent -p1

	unset CFLAGS CXXFLAGS CPPFLAGS LDFLAGS
}

termux_step_make() {
	export ZIG_GLOBAL_CACHE_DIR="${TERMUX_PKG_CACHEDIR}/zig-global-cache"

	if ! zig build \
			--release=fast \
			-Dstrip \
			-Dcpu=baseline \
			-Dtarget="${ZIG_TARGET_NAME}"; then
		find . -name "config.log" | sort | xargs -i sh -c "echo {}; cat {}" || :

		termux_error_exit "see above"
	fi

	unset ZIG_LIBC
}

termux_step_make_install() {
	install -Dm755 -t "${TERMUX_PREFIX}/bin" zig-out/bin/ncdu
	install -Dm644 -t "${TERMUX_PREFIX}/share/man/man1" ncdu.1
}
