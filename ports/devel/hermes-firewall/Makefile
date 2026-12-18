COMMENT =		prompt-injection firewall plugin for Hermes Agent

# main on 2026-11-22; upstream has no tags, the plugin calls itself 0.6.2
GH_ACCOUNT =		jooray
GH_PROJECT =		hermes-firewall
GH_COMMIT =		9c28e6b4cafb0dd3daa90dd2992104608c9513ec
DISTNAME =		hermes-firewall-0.6.2
PKGNAME =		hermes-firewall-0.6.2
REVISION =		0

CATEGORIES =		devel security

HOMEPAGE =		https://github.com/jooray/hermes-firewall

# MIT
PERMIT_PACKAGE =	Yes

MODULES =		lang/python

# The plugin is Python source that Hermes imports from its plugins
# directory. Nothing to build.
NO_BUILD =		Yes
MODPY_BUILDDEP =	Yes
PKG_ARCH =		*

# The plugin needs only the standard library, Pillow and httpx, which
# Hermes depends on too. OCR of images uses the tesseract command if it
# is installed (graphics/tesseract); without it images are scanned for
# their metadata only and logged as not fully scanned.
RUN_DEPENDS =		hermes-agent->=1.0.3p0:devel/hermes-agent \
			graphics/py-Pillow \
			www/py-httpx

TEST_DEPENDS =		${RUN_DEPENDS} \
			devel/py-test

# Hermes reads the plugins under its own tree for every user, as bundled
# plugins, which each user enables in plugins.enabled of their config
# (pkg/README).
HERMES_PLUGIN =		${PREFIX}/libexec/hermes-agent/plugins/prompt-firewall

do-install:
	${INSTALL_DATA_DIR} ${HERMES_PLUGIN}/core
	${INSTALL_DATA} ${WRKSRC}/hermes-plugin/prompt-firewall/*.py \
		${WRKSRC}/hermes-plugin/prompt-firewall/plugin.yaml \
		${HERMES_PLUGIN}/
	${INSTALL_DATA} ${WRKSRC}/hermes-plugin/prompt-firewall/core/*.py \
		${WRKSRC}/hermes-plugin/prompt-firewall/core/*.json \
		${HERMES_PLUGIN}/core/
	${MODPY_COMPILEALL} -q ${HERMES_PLUGIN}
	${INSTALL_DATA_DIR} ${PREFIX}/share/doc/hermes-firewall
	${INSTALL_DATA} ${WRKSRC}/README.md ${WRKSRC}/INSTALL.md \
		${PREFIX}/share/doc/hermes-firewall/

# The plugin's own tests, against a fake scoring service on 127.0.0.1.
do-test:
	cd ${WRKSRC} && ${SETENV} ${ALL_TEST_ENV} HOME=${WRKDIR} \
		${MODPY_BIN} -m pytest -q -p no:cacheprovider \
		hermes-plugin/test_plugin.py

.include <bsd.port.mk>
