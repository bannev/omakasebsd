# QEMU helpers. Sourced after lib.sh.

QEMU=qemu-system-x86_64

# Print the acceleration and CPU arguments for this host.
qemu_accel() {
	case "$(uname -s)/$(uname -m)" in
	Linux/x86_64)
		if [ -w /dev/kvm ]; then
			echo '-accel kvm -cpu host'
		else
			echo '-accel tcg -cpu max'
		fi
		;;
	Darwin/x86_64)	echo '-accel hvf -cpu host';;
	*)		echo '-accel tcg -cpu max';;
	esac
}

# Print the path of the UEFI firmware that comes with QEMU.
qemu_uefi_code() {
	echo "$(cd "$(dirname "$(command -v $QEMU)")/../share/qemu" && pwd)/edk2-x86_64-code.fd"
}

# Serve directory $1 on 127.0.0.1 port $2 over HTTP in the background and
# wait until file $3 in it can be fetched. Sets HTTPD_PID.
# A VM with user-mode networking reaches the server as 10.0.2.2.
httpd_start() {
	python3 -m http.server "$2" --bind 127.0.0.1 --directory "$1" \
	    >"$1.log" 2>&1 &
	HTTPD_PID=$!
	_i=0
	until curl -fs -o /dev/null "http://127.0.0.1:$2/$3"; do
		_i=$((_i + 1))
		if [ $_i -ge 50 ]; then
			kill $HTTPD_PID 2>/dev/null
			die "http server did not start, see $1.log"
		fi
		sleep 0.2
	done
}
