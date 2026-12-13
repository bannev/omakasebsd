COMMENT =	utility library used across the Hyprland ecosystem

GH_ACCOUNT =	hyprwm
GH_PROJECT =	hyprutils
GH_TAGNAME =	v0.14.5

SHARED_LIBS +=	hyprutils 0.0 # 0.14.5

CATEGORIES =	wayland

HOMEPAGE =	https://hypr.land/

# BSD
PERMIT_PACKAGE =	Yes

WANTLIB += ${COMPILER_LIBCXX} m pixman-1

# C++23/26
COMPILER =	base-clang ports-clang

MODULES =	devel/cmake

CONFIGURE_ARGS =	-DBUILD_TESTING=OFF

NO_TEST =	Yes

.include <bsd.port.mk>
