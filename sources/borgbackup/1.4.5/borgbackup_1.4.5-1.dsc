-----BEGIN PGP SIGNED MESSAGE-----
Hash: SHA512

Format: 3.0 (quilt)
Source: borgbackup
Binary: borgbackup, borgbackup-doc
Architecture: any all
Version: 1.4.5-1
Maintainer: Debian Borg Collective <team+borg@tracker.debian.org>
Uploaders: Danny Edel <debian@danny-edel.de>, Gianfranco Costamagna <locutusofborg@debian.org>, Lee Garrett <debian@rocketjump.eu>,
Homepage: https://borgbackup.github.io/borgbackup/
Standards-Version: 4.7.4
Vcs-Browser: https://salsa.debian.org/debian/borgbackup
Vcs-Git: https://salsa.debian.org/debian/borgbackup.git
Testsuite: autopkgtest, autopkgtest-pkg-python
Testsuite-Triggers: @recommends@, coreutils, e2fsprogs, fakeroot, fuse3, python3-pyfuse3, python3-pytest, python3-pytest-benchmark, python3-pytest-cov, python3-pytest-xdist, xattr
Build-Depends: cython3, debhelper-compat (= 13), dh-sequence-python3, dh-sequence-sphinxdoc <!nodoc>, pybuild-plugin-pyproject, fakeroot <!nocheck>, libacl1-dev, libb2-dev, libjs-bootstrap, liblz4-dev, libxxhash-dev, libssl-dev, libzstd-dev, python3-dev, python3-packaging, python3-guzzle-sphinx-theme <!nodoc>, python3-sphinxcontrib.jquery <!nodoc>, python3-dateutil <!nocheck>, python3-msgpack <!nocheck>, python3-pkgconfig, python3-pyfuse3 [!hurd-any] <!nocheck>, python3-pytest <!nocheck>, python3-pytest-benchmark <!nocheck>, python3-pytest-cov <!nocheck>, python3-setuptools, python3-setuptools-scm, python3-sphinx <!nodoc>
Package-List:
 borgbackup deb admin unknown arch=any
 borgbackup-doc deb doc unknown arch=all
Checksums-Sha1:
 d0250bfd5812f13a85f222ca7a09e62c543527bc 4034652 borgbackup_1.4.5.orig.tar.gz
 734f33b431cfe078f8b57d41634412e550c640c7 898 borgbackup_1.4.5.orig.tar.gz.asc
 84c7f75b0b8ab085150f323249868196c049da94 23696 borgbackup_1.4.5-1.debian.tar.xz
Checksums-Sha256:
 4f9a5fe584c504b15485841236750dea16aa7cd2ddbc4a594e9d2ce5c49c4508 4034652 borgbackup_1.4.5.orig.tar.gz
 75cf208271938054bdef8c6620656c35bee598e59c69a466d5b4c6a00d074f20 898 borgbackup_1.4.5.orig.tar.gz.asc
 1b5f91871c77930db3f1bb6ed23372e861371380db3acda868097eba4d3b72ec 23696 borgbackup_1.4.5-1.debian.tar.xz
Files:
 7982eddafa0e8fc2efec2c2238f5af66 4034652 borgbackup_1.4.5.orig.tar.gz
 b2916ea748efd51cd5bc62bbbd08687d 898 borgbackup_1.4.5.orig.tar.gz.asc
 ae66e169e22c025b9afef877256b49db 23696 borgbackup_1.4.5-1.debian.tar.xz

-----BEGIN PGP SIGNATURE-----

iQJNBAEBCgA3FiEEkpeKbhleSSGCX3/w808JdE6fXdkFAmprC5AZHGxvY3V0dXNv
ZmJvcmdAZGViaWFuLm9yZwAKCRDzTwl0Tp9d2d9AD/9+b9DfeHukEfpOExqcn3Jg
ckIbWN33Lydusxe3khLfNOYjyv0ogieQ1Ar5ZVCzMwCYVwB7xxkjpe7Jc11clgAC
2vmPBzYUBwlfJlcAzjQRnBF17TOkLA4qUFSq98Rv1pGVz08HKPpUHyjoySUt7aQk
5s+JLSmVC2G2NxIWpwI2gtFlPpLIc9LAOIugzBL5V2cgjkzyTkTRQzJX0CJUdThh
fzoAmscHBul3tWF2nQavba/OlDVCc3gtvwfjqFFt6iAUVgBDJO+x76lnrw4OoNjp
232Yc3/r/9cEUG0ZbN0DZX/ON6edQ5ipCXOOfQYouzKexEk5p4jRjyY0aIz7URvh
m4ojq95lp+Hgi0syomE280/FiTMypsxzJCrjw5BFipHubukkmQyk/BCXRZqjU6i1
zk+FIYxuNDFsiNvbN65UGMCV03iAF+2ibg7ReS5HvOmrIhBjw3+3U41kxg+xQaih
3DffkcZN1vTC4Sc20RlFX+RI+d69KH95IT3357OzSn5GfW3agZnT/XZ+ICOlsQt0
1AxhRjg3RTWekRs2TTR/yuzFZk33LUulbSJ2466YU4Y/NKjHIXGGqwFQH9+HJvqk
RBd++nPaP8YHDwj5Jn0pYz01/8KluC4PSj2zgkBfa3fNfUyfJjE/Gn3RUPVtcFjO
5Y7QgW/a6tQbTGszBQmljg==
=udE2
-----END PGP SIGNATURE-----
