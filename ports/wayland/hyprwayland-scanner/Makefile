COMMENT =	Hyprland implementation of wayland-scanner, for C++

GH_ACCOUNT =	hyprwm
GH_PROJECT =	hyprwayland-scanner
GH_TAGNAME =	v0.4.6

CATEGORIES =	wayland

HOMEPAGE =	https://hypr.land/

# BSD
PERMIT_PACKAGE =	Yes

WANTLIB += ${COMPILER_LIBCXX} c m pugixml

# C++23/26
COMPILER =	base-clang ports-clang

MODULES =	devel/cmake

LIB_DEPENDS =	textproc/pugixml

NO_TEST =	Yes

.include <bsd.port.mk>
