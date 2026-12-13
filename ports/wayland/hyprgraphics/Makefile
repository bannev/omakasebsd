COMMENT =	graphics and image loading library of the Hyprland ecosystem

GH_ACCOUNT =	hyprwm
GH_PROJECT =	hyprgraphics
GH_TAGNAME =	v0.8.0

SHARED_LIBS +=	hyprgraphics 0.0 # 0.8.0

CATEGORIES =	wayland

HOMEPAGE =	https://hypr.land/

# BSD
PERMIT_PACKAGE =	Yes

WANTLIB += ${COMPILER_LIBCXX} cairo drm gdk_pixbuf-2.0 gif gio-2.0
WANTLIB += glib-2.0 gobject-2.0 harfbuzz heif hyprutils intl jpeg jxl
WANTLIB += jxl_cms jxl_threads m magic pango-1.0 pangocairo-1.0 pixman-1
WANTLIB += png rsvg-2 webp

# C++23/26
COMPILER =	base-clang ports-clang

MODULES =	devel/cmake

LIB_DEPENDS =	devel/libmagic \
		devel/pango \
		graphics/cairo \
		graphics/giflib \
		graphics/jpeg \
		graphics/libjxl \
		graphics/libwebp \
		graphics/png \
		multimedia/libheif \
		wayland/hyprutils \
		x11/gnome/librsvg

CONFIGURE_ARGS =	-DBUILD_TESTING=OFF

NO_TEST =	Yes

.include <bsd.port.mk>
