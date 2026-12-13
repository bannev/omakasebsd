/*
 * Checks the password of the user who runs it, read from standard input,
 * with BSD Authentication. Exit status 0 if it is right, 1 if not.
 *
 * Quickshell's Pam module calls this on OpenBSD, where there is no PAM.
 * It is a program of its own because auth_userokay(3) needs group auth,
 * which a helper this small can be given and Quickshell can not.
 */

#include <sys/types.h>

#include <login_cap.h>
#include <bsd_auth.h>
#include <err.h>
#include <pwd.h>
#include <string.h>
#include <unistd.h>

int
main(void)
{
	char pw[1024];
	size_t len = 0;
	ssize_t n;
	struct passwd *p;
	int ok;

	while (len < sizeof(pw) - 1 &&
	    (n = read(STDIN_FILENO, pw + len, sizeof(pw) - 1 - len)) > 0)
		len += n;
	pw[len] = '\0';

	if ((p = getpwuid(getuid())) == NULL) {
		explicit_bzero(pw, sizeof(pw));
		errx(2, "no passwd entry");
	}

	/* auth_userokay clears the password. */
	ok = auth_userokay(p->pw_name, NULL, NULL, pw);
	explicit_bzero(pw, sizeof(pw));
	return ok ? 0 : 1;
}
