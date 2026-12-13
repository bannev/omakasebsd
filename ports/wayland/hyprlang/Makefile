COMMENT =	configuration language of the Hyprland ecosystem

GH_ACCOUNT =	hyprwm
GH_PROJECT =	hyprlang
GH_TAGNAME =	v0.6.8

SHARED_LIBS +=	hyprlang 0.0 # 0.6.8

CATEGORIES =	wayland

HOMEPAGE =	https://hypr.land/

# LGPLv3
PERMIT_PACKAGE =	Yes

WANTLIB += ${COMPILER_LIBCXX} hyprutils m

# C++23/26
COMPILER =	base-clang ports-clang

MODULES =	devel/cmake

LIB_DEPENDS =	wayland/hyprutils

CONFIGURE_ARGS =	-DBUILD_TESTING=OFF

NO_TEST =	Yes

.include <bsd.port.mk>
