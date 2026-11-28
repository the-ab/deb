# XRDP Debian 13 backport

The Debian source files in this directory are the inputs for the `+nas3` package.
Extract them with `dpkg-source -x xrdp_0.10.1-3.1+deb13u2.dsc`.
Copy the three local patches to `debian/patches/` and append the following entries to `debian/patches/series` in this order.

- `nas-sesman-unix-socket.patch`
- `nas-mcs-peer-disconnect.patch`
- `nas-egfx-closed-transport.patch`

Copy `changelog` to `debian/changelog`. Build on Debian 13 with the source package build dependencies and `dpkg-buildpackage -b -us -uc`.
