COMMENT =	fast JSON and reflection library for C++ (header only)

GH_ACCOUNT =	stephenberry
GH_PROJECT =	glaze
GH_TAGNAME =	v7.2.0

CATEGORIES =	devel

HOMEPAGE =	https://github.com/stephenberry/glaze

# MIT
PERMIT_PACKAGE =	Yes

# header only
PKG_ARCH =	*

COMPILER =	base-clang ports-clang

MODULES =	devel/cmake

CONFIGURE_ARGS =	-Dglaze_DEVELOPER_MODE=OFF \
			-Dglaze_ENABLE_SSL=OFF \
			-Dglaze_BUILD_EXAMPLES=OFF

NO_TEST =	Yes

.include <bsd.port.mk>
