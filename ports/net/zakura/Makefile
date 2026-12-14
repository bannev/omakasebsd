# the bundled RocksDB is 64-bit only
ONLY_FOR_ARCHS =	${LP64_ARCHS}

COMMENT =		Zcash full node

V =			1.10.0
CRATE =			zakura
DISTNAME =		${CRATE}-${V}

DISTFILES =		${DISTNAME}${EXTRACT_SUFX}{${CRATE}/${V}/download}
SITES =			https://crates.io/api/v1/crates/

CATEGORIES =		net

HOMEPAGE =		https://github.com/zakura-core/zakura

# MIT or Apache 2.0
PERMIT_PACKAGE =	Yes

WANTLIB += ${MODCARGO_WANTLIB} ${COMPILER_LIBCXX} bz2 m z

MODULES =		devel/cargo

CONFIGURE_STYLE =	cargo
SEPARATE_BUILD =	Yes
DPB_PROPERTIES =	parallel

# the cargo module links bzip2-sys and libz-sys against the system's
# libraries; RocksDB, lz4, snappy and libsecp256k1 are built from the
# sources in their crates
LIB_DEPENDS =		archivers/bzip2
MAKE_ENV +=		DEP_BZIP2_INCLUDE=${LOCALBASE}/include

.include "crates.inc"

.include <bsd.port.mk>
