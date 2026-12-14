COMMENT =	dynamic tiling Wayland compositor

GH_ACCOUNT =	hyprwm
GH_PROJECT =	Hyprland
GH_TAGNAME =	v0.57.2
PKGNAME =	hyprland-${GH_TAGNAME:S/v//}
REVISION =	0

CATEGORIES =	wayland

HOMEPAGE =	https://hypr.land/

# BSD
PERMIT_PACKAGE =	Yes

WANTLIB += ${COMPILER_LIBCXX} ${MODLUA_WANTLIB} EGL GL GLESv2 SPIRV
WANTLIB += Xcursor absl_base absl_base_cpu_detect absl_city
WANTLIB += absl_civil_time absl_cord absl_cord_internal
WANTLIB += absl_cordz_functions absl_cordz_handle absl_cordz_info
WANTLIB += absl_crc32c absl_crc_cord_state absl_crc_internal
WANTLIB += absl_debugging_internal absl_decode_rust_punycode
WANTLIB += absl_demangle_internal absl_demangle_rust absl_examine_stack
WANTLIB += absl_exponential_biased absl_flags_commandlineflag
WANTLIB += absl_flags_commandlineflag_internal absl_flags_config
WANTLIB += absl_flags_internal absl_flags_marshalling
WANTLIB += absl_flags_private_handle_accessor absl_flags_program_name
WANTLIB += absl_flags_reflection absl_graphcycles_internal absl_hardening
WANTLIB += absl_hash absl_hashtablez_sampler absl_int128
WANTLIB += absl_kernel_timeout_internal absl_leak_check absl_log_entry
WANTLIB += absl_log_globals absl_log_internal_check_op
WANTLIB += absl_log_internal_conditions absl_log_internal_fnmatch
WANTLIB += absl_log_internal_format absl_log_internal_globals
WANTLIB += absl_log_internal_log_sink_set absl_log_internal_message
WANTLIB += absl_log_internal_nullguard absl_log_internal_proto
WANTLIB += absl_log_internal_structured_proto absl_log_severity
WANTLIB += absl_log_sink absl_malloc_internal absl_raw_hash_set
WANTLIB += absl_raw_logging_internal absl_source_location
WANTLIB += absl_spinlock_wait absl_stacktrace absl_str_format_internal
WANTLIB += absl_strerror absl_strings absl_strings_internal
WANTLIB += absl_symbolize absl_synchronization absl_throw_delegate
WANTLIB += absl_time absl_time_zone absl_tracing_internal
WANTLIB += absl_utf8_for_code_point absl_vlog_config_internal aquamarine
WANTLIB += c cairo canberra drm eis epoll-shim ereadline execinfo gbm
WANTLIB += gio-2.0 glib-2.0 glslang glslang-default-resource-limits
WANTLIB += gobject-2.0 harfbuzz hyprcursor hyprgraphics hyprlang
WANTLIB += hyprutils hyprwire input intl lcms2 m muparser pango-1.0
WANTLIB += pangocairo-1.0 pixman-1 re2 udis86 uuid wayland-server xcb
WANTLIB += xcb-composite xcb-errors xcb-icccm xcb-render xcb-res
WANTLIB += xcb-xfixes xkbcommon
WANTLIB += lib/inotify/inotify

# C++26
COMPILER =	base-clang ports-clang

MODULES =	devel/cmake \
		lang/lua
MODLUA_VERSION =	5.5
MODLUA_SA =		Yes

BUILD_DEPENDS =	devel/glaze \
		graphics/spirv-tools \
		wayland/hyprland-protocols \
		wayland/hyprwayland-scanner \
		wayland/wayland-protocols

LIB_DEPENDS =	audio/libcanberra \
		devel/abseil-cpp \
		devel/epoll-shim \
		devel/libinotify \
		devel/pango \
		devel/readline \
		devel/udis86 \
		graphics/cairo \
		graphics/glslang \
		graphics/lcms2 \
		math/muparser \
		sysutils/e2fsprogs \
		textproc/re2 \
		wayland/aquamarine \
		wayland/hyprcursor \
		wayland/hyprgraphics \
		wayland/hyprlang \
		wayland/hyprutils \
		wayland/hyprwire \
		wayland/libei \
		wayland/libinput-openbsd \
		wayland/wayland \
		x11/xcb-util-errors \
		x11/xkbcommon

RUN_DEPENDS =	wayland/hyprland-guiutils \
		wayland/xwayland

CONFIGURE_ARGS =	-DNO_SYSTEMD=ON \
			-DNO_UWSM=ON \
			-DNO_HYPRPM=ON \
			-DBUILD_TESTING=OFF

NO_TEST =	Yes

.include <bsd.port.mk>
