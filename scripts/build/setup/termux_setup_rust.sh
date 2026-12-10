# shellcheck shell=bash disable=SC1091 disable=SC2086 disable=SC2155
termux_setup_rust() {
	if [[ "${TERMUX_ON_DEVICE_BUILD}" == "true" ]]; then
		if [[ -z "$(command -v rustc)" ]]; then
			cat <<- EOL
			Package 'rust' is not installed.
			You can install it with

			pkg install rust

			pacman -S rust
			EOL
			exit 1
		fi
		local RUSTC_VERSION="$(rustc --version | awk '{ print $2 }')"
		if [[ -n "${TERMUX_RUST_VERSION-}" && "${TERMUX_RUST_VERSION-}" != "${RUSTC_VERSION}" ]]; then
			cat <<- EOL >&2
			WARN: On device build with old rust version is not possible!
			TERMUX_RUST_VERSION = ${TERMUX_RUST_VERSION}
			RUSTC_VERSION       = ${RUSTC_VERSION}
			EOL
		fi
		if ! cargo auditable --version &>/dev/null; then
			cat <<- EOL
			Package 'cargo-auditable' is not installed.
			You can install it with

			pkg install cargo-auditable

			pacman -S cargo-auditable
			EOL
			exit 1
		fi
		write_cargo_wrapper "${TERMUX_PREFIX}/bin/sh" "${TERMUX_PREFIX}/bin/cargo"
		return
	fi

	if [[ -z "${TERMUX_RUST_VERSION-}" ]]; then
		TERMUX_RUST_VERSION="$(. "${TERMUX_SCRIPTDIR}"/packages/rust/build.sh; echo "${TERMUX_PKG_VERSION}")"
	fi
	if [[ "${TERMUX_RUST_VERSION}" == *"~beta"* ]]; then
		TERMUX_RUST_VERSION="beta"
	fi

	curl https://sh.rustup.rs -sSfo "${TERMUX_PKG_TMPDIR}"/rustup.sh
	sh "${TERMUX_PKG_TMPDIR}"/rustup.sh -y --default-toolchain "${TERMUX_RUST_VERSION}"

	export PATH="${HOME}/.cargo/bin:${PATH}"

	if [[ -n "${CARGO_TARGET_NAME-}" ]]; then
		# Specific version toolchain
		rustup target add "${CARGO_TARGET_NAME}" --toolchain "${TERMUX_RUST_VERSION}"
		# Default / Stable / rust-toolchain.toml toolchain
		rustup target add "${CARGO_TARGET_NAME}"
	fi

	if ! cargo auditable --version &>/dev/null; then
		cargo install cargo-auditable
	fi
	write_cargo_wrapper "/bin/sh" "${HOME}/.cargo/bin/cargo"
}

# internal functions to termux_setup_rust
# https://github.com/rust-secure-code/cargo-auditable/blob/master/REPLACING_CARGO.md
write_cargo_wrapper() {
	local SH="$1"
	local REAL_CARGO="$2"

	cat << EOL > "${TERMUX_PKG_TMPDIR}/cargo"
#!${SH}
REAL_CARGO="${REAL_CARGO}"
AUDIT="${TERMUX_CARGO_AUDITABLE}"
case "\$AUDIT:\$1" in
true:+*)
	toolchain="\$1"
	shift
	exec "\$REAL_CARGO" "\$toolchain" auditable "\$@"
	;;
true:*)
	exec "\$REAL_CARGO" auditable "\$@"
	;;
false:+*)
	toolchain="\$1"
	shift
	exec "\$REAL_CARGO" "\$toolchain" "\$@"
	;;
false:*)
	exec "\$REAL_CARGO" "\$@"
	;;
*)
	echo "ERROR: Invalid args: \$@"
	echo "REAL_CARGO=\$REAL_CARGO"
	echo "AUDIT=\$AUDIT"
	exit 1
	;;
esac
EOL
	chmod +x "${TERMUX_PKG_TMPDIR}/cargo"
	export PATH="${TERMUX_PKG_TMPDIR}:${PATH}"
}
