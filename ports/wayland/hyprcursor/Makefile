COMMENT =	Hyprland cursor format, library and utilities

GH_ACCOUNT =	hyprwm
GH_PROJECT =	hyprcursor
GH_TAGNAME =	v0.1.14

SHARED_LIBS +=	hyprcursor 0.0 # 0.1.14

CATEGORIES =	wayland

HOMEPAGE =	https://hypr.land/

# BSD
PERMIT_PACKAGE =	Yes

WANTLIB += ${COMPILER_LIBCXX} c cairo gdk_pixbuf-2.0 gio-2.0 glib-2.0
WANTLIB += gobject-2.0 hyprlang intl m rsvg-2 tomlplusplus zip

# C++23/26
COMPILER =	base-clang ports-clang

MODULES =	devel/cmake

LIB_DEPENDS =	archivers/libzip \
		textproc/tomlplusplus \
		graphics/cairo \
		wayland/hyprlang \
		x11/gnome/librsvg

NO_TEST =	Yes

.include <bsd.port.mk>
