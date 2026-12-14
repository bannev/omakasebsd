COMMENT =	Wayland GUI toolkit of the Hyprland ecosystem

GH_ACCOUNT =	hyprwm
GH_PROJECT =	hyprtoolkit
GH_TAGNAME =	v0.8.0

SHARED_LIBS +=	hyprtoolkit 0.0 # 0.8.0

CATEGORIES =	wayland

HOMEPAGE =	https://hypr.land/

# BSD
PERMIT_PACKAGE =	Yes

WANTLIB += ${COMPILER_LIBCXX} EGL GL GLESv2 absl_base
WANTLIB += absl_base_cpu_detect absl_city absl_civil_time absl_cord
WANTLIB += absl_cord_internal absl_cordz_functions absl_cordz_handle
WANTLIB += absl_cordz_info absl_crc32c absl_crc_cord_state
WANTLIB += absl_crc_internal absl_debugging_internal
WANTLIB += absl_decode_rust_punycode absl_demangle_internal
WANTLIB += absl_demangle_rust absl_exponential_biased
WANTLIB += absl_graphcycles_internal absl_hardening absl_hash
WANTLIB += absl_hashtablez_sampler absl_int128
WANTLIB += absl_kernel_timeout_internal absl_log_severity
WANTLIB += absl_malloc_internal absl_raw_hash_set
WANTLIB += absl_raw_logging_internal absl_source_location
WANTLIB += absl_spinlock_wait absl_stacktrace absl_str_format_internal
WANTLIB += absl_strings absl_strings_internal absl_symbolize
WANTLIB += absl_synchronization absl_throw_delegate absl_time
WANTLIB += absl_time_zone absl_tracing_internal absl_utf8_for_code_point
WANTLIB += aquamarine cairo drm epoll-shim execinfo gbm glib-2.0
WANTLIB += gobject-2.0 harfbuzz hyprgraphics hyprlang hyprutils
WANTLIB += iniparser intl m pango-1.0 pangocairo-1.0 pixman-1
WANTLIB += wayland-client xkbcommon
WANTLIB += lib/inotify/inotify

# C++23/26
COMPILER =	base-clang ports-clang

MODULES =	devel/cmake

BUILD_DEPENDS =	wayland/hyprwayland-scanner \
		wayland/wayland-protocols

LIB_DEPENDS =	devel/abseil-cpp \
		devel/epoll-shim \
		devel/harfbuzz \
		devel/iniparser \
		devel/libinotify \
		devel/pango \
		graphics/cairo \
		wayland/aquamarine \
		wayland/hyprgraphics \
		wayland/hyprlang \
		wayland/hyprutils \
		wayland/wayland \
		x11/xkbcommon

CONFIGURE_ARGS =	-DBUILD_TESTING=OFF

NO_TEST =	Yes

.include <bsd.port.mk>
