TERMUX_PKG_HOMEPAGE="https://github.com/sharkdp/hyperfine"
TERMUX_PKG_DESCRIPTION="A command-line benchmarking tool"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="2.0.0"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/sharkdp/hyperfine/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=f4b71df3c78e4cf752ca6fb6ebc4b025f7ea6a5ca5c48fea75f8a1fdb4c7d721
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	termux_setup_rust

	cargo update
}

termux_step_make() {
	cargo build \
		--jobs "$TERMUX_PKG_MAKE_PROCESSES" \
		--release \
		--target "$CARGO_TARGET_NAME"
}

termux_step_make_install() {
	install -Dm700 -t "$TERMUX_PREFIX/bin" \
		"target/$CARGO_TARGET_NAME/release/hyperfine"
}

termux_step_post_make_install() {
	# Manpages.
	install -Dm600 -t "${TERMUX_PREFIX}/share/man/man1" \
		doc/hyperfine.1

	# Shell completions.
	install -Dm600 -t "${TERMUX_PREFIX}/share/bash-completion/completions" \
		"target/${CARGO_TARGET_NAME}/release/build/hyperfine"/*/out/hyperfine.bash

	install -Dm600 -t "${TERMUX_PREFIX}/share/fish/vendor_completions.d" \
		"target/${CARGO_TARGET_NAME}/release/build/hyperfine"/*/out/hyperfine.fish

	install -Dm600 -t "${TERMUX_PREFIX}/share/zsh/site-functions" \
		"target/${CARGO_TARGET_NAME}/release/build/hyperfine"/*/out/_hyperfine
}
