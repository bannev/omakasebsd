COMMENT =	rendering backend library of Hyprland

GH_ACCOUNT =	hyprwm
GH_PROJECT =	aquamarine
GH_TAGNAME =	v0.16.0

SHARED_LIBS +=	aquamarine 0.0 # 0.16.0

CATEGORIES =	wayland

HOMEPAGE =	https://hypr.land/

# BSD
PERMIT_PACKAGE =	Yes

WANTLIB += ${COMPILER_LIBCXX} EGL GLESv2 display-info drm epoll-shim gbm
WANTLIB += hyprutils input m pixman-1 seat udev wayland-client

# C++23/26
COMPILER =	base-clang ports-clang

MODULES =	devel/cmake

BUILD_DEPENDS =	wayland/hyprwayland-scanner \
		wayland/wayland-protocols \
		misc/hwdata

LIB_DEPENDS =	devel/epoll-shim \
		sysutils/libdisplay-info \
		sysutils/libudev-openbsd \
		sysutils/seatd \
		wayland/hyprutils \
		wayland/libinput-openbsd \
		wayland/wayland

CONFIGURE_ARGS =	-DBUILD_TESTING=OFF

NO_TEST =	Yes

.include <bsd.port.mk>
