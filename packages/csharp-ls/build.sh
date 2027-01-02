TERMUX_PKG_HOMEPAGE="https://github.com/razzmatazz/csharp-language-server"
TERMUX_PKG_DESCRIPTION="Roslyn-based LSP server for C#"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.30.0"
TERMUX_PKG_SRCURL="https://github.com/razzmatazz/csharp-language-server/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=4b3e5264bcb67bdf5cbb4b27d32f691592b61a8c7ca9e83275d054dc7c0bf68e
TERMUX_PKG_BUILD_DEPENDS="dotnet-targeting-pack-11.0"
TERMUX_PKG_DEPENDS="dotnet-host, dotnet-runtime-11.0"
TERMUX_DOTNET_VERSION=11.0
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_EXCLUDED_ARCHES="arm"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE="newest-tag"

termux_step_pre_configure() {
	termux_setup_dotnet

	# we wont be able to ship what upstream version
	# used at any given time anyway
	rm -f global.json
}

termux_step_make() {
	dotnet publish src/CSharpLanguageServer/CSharpLanguageServer.fsproj \
		--framework "net${TERMUX_DOTNET_VERSION}" \
		--no-self-contained \
		--runtime "${DOTNET_TARGET_NAME}" \
		--configuration Release \
		-p:PublishTrimmed=false \
		-p:AssemblyVersion="${TERMUX_PKG_VERSION}" \
		-p:FileVersion="${TERMUX_PKG_VERSION}" \
		-p:InformationalVersion="${TERMUX_PKG_VERSION}" \
		-p:Version="${TERMUX_PKG_VERSION}"

	dotnet build-server shutdown
	termux_dotnet_kill
}

termux_step_make_install() {
	rm -fr "${TERMUX_PREFIX}/lib/${TERMUX_PKG_NAME}"
	mkdir -p "${TERMUX_PREFIX}/lib/${TERMUX_PKG_NAME}"
	cp -fr "src/CSharpLanguageServer/bin/Release/net${TERMUX_DOTNET_VERSION}/${DOTNET_TARGET_NAME}/publish" \
		"${TERMUX_PREFIX}/lib/${TERMUX_PKG_NAME}"

	#cp -r "out/publish/git-credential-manager/release_${DOTNET_TARGET_NAME}"/* "${TERMUX_PREFIX}/lib/${TERMUX_PKG_NAME}"
	#cat >"${TERMUX_PREFIX}/bin/git-credential-manager" <<-HERE
	#	#!${TERMUX_PREFIX}/bin/sh
	#	exec dotnet "${TERMUX_PREFIX}/lib/${TERMUX_PKG_NAME}/git-credential-manager.dll" "\$@"
	#HERE
	#chmod u+x "${TERMUX_PREFIX}/bin/git-credential-manager"
}
