COMMENT =	IPC wire protocol library of the Hyprland ecosystem

GH_ACCOUNT =	hyprwm
GH_PROJECT =	hyprwire
GH_TAGNAME =	v0.3.1

SHARED_LIBS +=	hyprwire 0.0 # 0.3.1

CATEGORIES =	wayland

HOMEPAGE =	https://hypr.land/

# BSD
PERMIT_PACKAGE =	Yes

WANTLIB += ${COMPILER_LIBCXX} c epoll-shim ffi hyprutils m pugixml

# C++23/26
COMPILER =	base-clang ports-clang

MODULES =	devel/cmake

LIB_DEPENDS =	devel/epoll-shim \
		devel/libffi \
		textproc/pugixml \
		wayland/hyprutils

CONFIGURE_ARGS =	-DBUILD_TESTING=OFF

NO_TEST =	Yes

.include <bsd.port.mk>
