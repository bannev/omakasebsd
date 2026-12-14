COMMENT =	dialogs and launcher that Hyprland starts

GH_ACCOUNT =	hyprwm
GH_PROJECT =	hyprland-guiutils
GH_TAGNAME =	v0.2.2

CATEGORIES =	wayland

HOMEPAGE =	https://hypr.land/

# BSD
PERMIT_PACKAGE =	Yes

WANTLIB += ${COMPILER_LIBCXX} GLESv2 aquamarine c cairo drm glib-2.0
WANTLIB += gobject-2.0 harfbuzz hyprgraphics hyprlang hyprtoolkit
WANTLIB += hyprutils intl m pango-1.0 pangocairo-1.0 pixman-1 pthread
WANTLIB += xkbcommon

# C++23
COMPILER =	base-clang ports-clang

MODULES =	devel/cmake

LIB_DEPENDS =	wayland/hyprlang \
		wayland/hyprtoolkit \
		wayland/hyprutils \
		x11/xkbcommon

# xdg-open, for the links on the welcome, update and donation screens
RUN_DEPENDS =	devel/xdg-utils

NO_TEST =	Yes

.include <bsd.port.mk>
